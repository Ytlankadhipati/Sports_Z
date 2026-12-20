from uuid import uuid4
from pymongo import ReturnDocument
from pymongo.errors import DuplicateKeyError
from app.modules.sports_record import repository as r, service as records
from app.modules.sports_record.service import DomainError, public
from .state import OPEN, can_transition


def owned(uid,pid):
    row = r.verification_requests.find_one({'user_id':uid,'public_id':pid})
    if not row: raise DomainError(404,'NOT_FOUND','Verification request not found')
    return row


def target(uid,domain,pid):
    cols = {'performance':r.performance_entries,'achievement':r.achievements,'document':r.documents}
    if domain not in cols:
        if pid not in (None,uid): raise DomainError(422,'INVALID_TARGET','Profile target is derived from authenticated owner')
        return uid
    if not pid: raise DomainError(422,'INVALID_TARGET','Select an existing record')
    row = cols[domain].find_one({'user_id':uid,'public_id':pid})
    if not row or (domain=='document' and row.get('status')!='ready'):
        raise DomainError(404,'NOT_FOUND','Target not found')
    if row.get('verification_status')=='verified': raise DomainError(409,'ALREADY_VERIFIED','Target already verified')
    return pid


def documents(uid,ids):
    for pid in set(ids):
        if not r.documents.find_one({'user_id':uid,'public_id':pid,'status':'ready'}):
            raise DomainError(404,'NOT_FOUND','Confirmed document not found')
    return list(dict.fromkeys(ids))


def key(uid,domain,pid): return f'{uid}:{domain}:{pid}'


def create(uid,body):
    pid = target(uid,body.domain,body.target_id)
    docs = documents(uid,body.document_ids)
    if not docs and body.domain != 'document': raise DomainError(422,'EVIDENCE_REQUIRED','Attach at least one confirmed document')
    now = r.utcnow(); open_key=key(uid,body.domain,pid)
    if r.verification_requests.find_one({'user_id':uid,'domain':body.domain,'target_id':pid,'status':{'$in':list(OPEN)}}):
        raise DomainError(409,'OPEN_REQUEST_EXISTS','An open request already exists for this target')
    row=dict(body.model_dump(),target_id=pid,document_ids=docs,public_id=str(uuid4()),user_id=uid,status='pending',open_key=open_key,history=[{'status':'pending','at':now}],created_at=now,updated_at=now)
    try: r.verification_requests.insert_one(row)
    except DuplicateKeyError: raise DomainError(409,'OPEN_REQUEST_EXISTS','An open request already exists for this target')
    return expose(row)


def expose(row):
    result=public(row); result.pop('open_key',None); return result


def listing(uid): return [expose(x) for x in r.verification_requests.find({'user_id':uid}).sort('created_at',-1).limit(100)]


def transition(row,new,extra=None,history=None):
    if not can_transition(row['status'],new): raise DomainError(409,'INVALID_STATE',f"Cannot move from {row['status']} to {new}")
    now=r.utcnow(); changes=dict(extra or {},status=new,updated_at=now)
    update={'$set':changes,'$push':{'history':dict(history or {},status=new,at=now)}}
    if new in OPEN: changes['open_key']=key(row['user_id'],row['domain'],row['target_id'])
    else: update['$unset']={'open_key':''}
    try: updated=r.verification_requests.find_one_and_update({'_id':row['_id'],'status':row['status']},update,return_document=ReturnDocument.AFTER)
    except DuplicateKeyError: raise DomainError(409,'OPEN_REQUEST_EXISTS','Another request is already open')
    if not updated: raise DomainError(409,'INVALID_STATE','Request changed; refresh and try again')
    return updated


def resubmit(uid,pid,body):
    row=owned(uid,pid)
    target(uid,row['domain'],row['target_id'])
    docs=documents(uid,body.document_ids if body.document_ids is not None else row.get('document_ids',[]))
    if not docs and row['domain']!='document': raise DomainError(422,'EVIDENCE_REQUIRED','Attach confirmed documents')
    return expose(transition(row,'pending',{'document_ids':docs,'note':body.note,'decision_reason':None}, {'note':body.note}))


def decide(pid,reviewer,body):
    row=r.verification_requests.find_one({'public_id':pid})
    if not row: raise DomainError(404,'NOT_FOUND','Verification request not found')
    if row['user_id']==reviewer: raise DomainError(403,'FORBIDDEN','Self-review is not allowed')
    if body.decision in ('verified','in_review'):
        target(row['user_id'],row['domain'],row['target_id']); documents(row['user_id'],row.get('document_ids',[]))
    # Profile decisions are recorded only; M1 must apply them via its own service.
    cols={'performance':r.performance_entries,'achievement':r.achievements,'document':r.documents}
    updated=transition(row,body.decision,{'decision_reason':body.reason,'reviewer_id':reviewer}, {'reason':body.reason,'reviewer_id':reviewer})
    col=cols.get(row['domain'])
    if col is not None and body.decision in ('verified','revoked'):
        item=col.find_one_and_update({'user_id':row['user_id'],'public_id':row['target_id']},{'$set':{'verification_status':body.decision,'updated_at':r.utcnow()}},return_document=ReturnDocument.AFTER)
        if item and row['domain']=='performance': records.rebuild_metric_best(row['user_id'],item['sport_id'],item['metric_key'])
    return expose(updated)
