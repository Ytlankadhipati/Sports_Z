"""M5 owner-only evidence lifecycle. No file is available before confirmation."""
import os
import subprocess
from uuid import uuid4
from pymongo import ReturnDocument
from app.modules.sports_record import repository as r
from app.modules.sports_record.service import DomainError, public, ensure_not_under_review
from . import storage
from .validation import validate_metadata, sign, valid


def secret():
    s = os.getenv('M5_SIGNING_SECRET') or os.getenv('JWT_SECRET_KEY')
    if not s or len(s) < 32: raise DomainError(503, 'STORAGE_CONFIG', 'Configure M5_SIGNING_SECRET (at least 32 characters)')
    return s


def collection(kind):
    if kind not in ('media', 'documents'): raise DomainError(404, 'NOT_FOUND', 'Asset not found')
    return r.media if kind == 'media' else r.documents


def own(uid, kind, pid):
    row = collection(kind).find_one({'user_id': uid, 'public_id': pid})
    if not row: raise DomainError(404, 'NOT_FOUND', 'Asset not found')
    return row


def link(action, kind, pid, uid):
    ttl = 900 if action == 'upload' else 300
    exp, sig = sign(secret(), action, kind, pid, uid, ttl)
    route = f'/v1/storage/{kind}/{pid}' if action == 'upload' else f'/v1/{kind}/{pid}/file'
    return f'{route}?expires={exp}&signature={sig}', ttl


def create(uid, kind, body):
    try: validate_metadata(kind, body.filename, body.content_type, body.size_bytes)
    except ValueError as e: raise DomainError(422, 'INVALID_FILE', str(e))
    pid = str(uuid4()); url, ttl = link('upload', kind, pid, uid)
    collection(kind).insert_one(dict(body.model_dump(), public_id=pid, user_id=uid, status='awaiting_upload', created_at=r.utcnow(), updated_at=r.utcnow()))
    return {'upload_id': pid, 'upload_url': url, 'method': 'PUT', 'headers': {'Content-Type': body.content_type}, 'expires_in': ttl}


def check_signature(action, kind, row, expires, signature):
    if not valid(secret(), action, kind, row['public_id'], row['user_id'], expires, signature):
        raise DomainError(403, 'INVALID_SIGNATURE', 'URL is invalid or expired')


def upload(uid, kind, pid, mime, data, expires, signature):
    row = own(uid, kind, pid); check_signature('upload', kind, row, expires, signature)
    if row['status'] != 'awaiting_upload': raise DomainError(409, 'INVALID_STATE', 'Upload already received')
    if len(data) != row['size_bytes'] or mime != row['content_type']:
        raise DomainError(422, 'INVALID_FILE', 'File size or Content-Type mismatch')
    from .validation import validate_bytes
    try: validate_bytes(mime, data)
    except ValueError as e: raise DomainError(422, 'INVALID_FILE', str(e))
    key = str(uuid4())
    storage.put(key, data, mime)
    result = collection(kind).update_one({'_id': row['_id'], 'status':'awaiting_upload'}, {'$set': {'storage_key':key, 'status':'received', 'updated_at':r.utcnow()}})
    if not result.modified_count:
        storage.delete(key); raise DomainError(409, 'INVALID_STATE', 'Upload already received')
    return {'uploaded':True}


def confirm(uid, kind, pid):
    row = own(uid, kind, pid)
    if row['status'] == 'ready': return public(row)
    if row['status'] != 'received': raise DomainError(409, 'NOT_READY', 'Upload actual bytes before confirmation')
    try:
        data = storage.read(row['storage_key'])
        if len(data) != row['size_bytes']: raise ValueError('Stored size mismatch')
        scan = storage.scan_and_validate(data, row['content_type'])
    except (ValueError, OSError) as e:
        collection(kind).update_one({'_id':row['_id'], 'status':'received'}, {'$set':{'status':'rejected','updated_at':r.utcnow()}})
        raise DomainError(422, 'INVALID_FILE', str(e))
    except (RuntimeError, subprocess.TimeoutExpired) as e: raise DomainError(503, 'SCANNER_UNAVAILABLE', str(e))
    updated = collection(kind).find_one_and_update({'_id':row['_id'], 'status':'received'}, {'$set':{'status':'ready','scan_status':scan,'updated_at':r.utcnow()}}, return_document=ReturnDocument.AFTER)
    if not updated: raise DomainError(409,'INVALID_STATE','Asset changed during confirmation')
    return public(updated)


def list_assets(uid, kind):
    return [public(x) for x in collection(kind).find({'user_id':uid}).sort('created_at',-1).limit(200)]


def patch(uid, kind, pid, body):
    row = own(uid,kind,pid)
    if kind == 'documents':
        ensure_not_under_review(uid,'document',pid)
        if row.get('verification_status')=='verified': raise DomainError(409,'VERIFIED_IMMUTABLE','Verified document cannot be edited')
    changes = body.model_dump(exclude_unset=True)
    if not changes: raise DomainError(422,'EMPTY_PATCH','Provide metadata')
    changes['updated_at'] = r.utcnow()
    return public(collection(kind).find_one_and_update({'_id':row['_id']}, {'$set':changes}, return_document=ReturnDocument.AFTER))


def remove(uid,kind,pid):
    row = own(uid,kind,pid)
    if kind == 'documents': ensure_not_under_review(uid,'document',pid)
    if row.get('verification_status') == 'verified': raise DomainError(409,'VERIFIED_IMMUTABLE','Verified document cannot be deleted')
    if kind == 'documents' and r.verification_requests.find_one({'user_id':uid, 'document_ids':pid, 'status':{'$in':['pending','in_review','needs_info','verified']}}):
        raise DomainError(409,'IN_USE','Document is attached to a verification request')
    collection(kind).delete_one({'_id':row['_id']})
    storage.delete(row.get('storage_key'))


def download_link(uid,kind,pid):
    row = own(uid,kind,pid)
    if row['status'] != 'ready': raise DomainError(409,'NOT_READY','Asset is not confirmed')
    url, ttl = link('read',kind,pid,uid)
    return {'url':url,'expires_in':ttl}
