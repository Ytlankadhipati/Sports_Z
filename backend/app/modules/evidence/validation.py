"""Pure M5 upload policy and expiring capability signatures."""
import hashlib
import hmac
import os
import time

MAX_BYTES = 50 * 1024 * 1024
TYPES = {'image/jpeg': ('.jpg', '.jpeg'), 'image/png': ('.png',),
         'image/webp': ('.webp',), 'video/mp4': ('.mp4',), 'application/pdf': ('.pdf',)}


def validate_metadata(kind, filename, mime, size):
    if kind not in ('media', 'documents') or not 0 < size <= MAX_BYTES:
        raise ValueError('Invalid upload kind or size')
    allowed = {'image/jpeg', 'image/png', 'application/pdf'} if kind == 'documents' else set(TYPES) - {'application/pdf'}
    if mime not in allowed or not filename.lower().endswith(TYPES[mime]):
        raise ValueError('Unsupported file type or extension')
    if any(c in filename for c in ('/', '\\', '\x00', '\r', '\n')) or filename in ('.', '..'):
        raise ValueError('Invalid filename')


def validate_bytes(mime, data):
    checks = {'image/jpeg': lambda: data.startswith(b'\xff\xd8\xff'),
              'image/png': lambda: data.startswith(b'\x89PNG\r\n\x1a\n'),
              'image/webp': lambda: data[:4] == b'RIFF' and data[8:12] == b'WEBP',
              'video/mp4': lambda: data[4:8] == b'ftyp',
              'application/pdf': lambda: data.startswith(b'%PDF-') and b'%%EOF' in data[-2048:]}
    if not checks.get(mime, lambda: False)():
        raise ValueError('File bytes do not match declared type')


def _signature(secret, action, kind, pid, uid, expiry):
    return hmac.new(secret.encode(), f'{action}\n{kind}\n{pid}\n{uid}\n{expiry}'.encode(), hashlib.sha256).hexdigest()


def sign(secret, action, kind, pid, uid, ttl, now=None):
    expiry = int(time.time() if now is None else now) + ttl
    return expiry, _signature(secret, action, kind, pid, uid, expiry)


def valid(secret, action, kind, pid, uid, expiry, signature, now=None):
    current = int(time.time() if now is None else now)
    return current < expiry <= current + (900 if action == 'upload' else 300) and hmac.compare_digest(_signature(secret, action, kind, pid, uid, expiry), signature)
