"""Private storage. Local is for development; optional private MinIO bucket."""
import io
import os
from pathlib import Path
import shutil
import socket
import struct
import subprocess
import tempfile


def _root():
    p = Path(os.getenv('M5_LOCAL_STORAGE_DIR', './var/m5_uploads')).resolve()
    p.mkdir(parents=True, exist_ok=True)
    return p


def _minio():
    from minio import Minio
    return Minio(os.environ['M5_MINIO_ENDPOINT'], access_key=os.environ['M5_MINIO_ACCESS_KEY'],
                 secret_key=os.environ['M5_MINIO_SECRET_KEY'], secure=os.getenv('M5_MINIO_TLS', 'true').lower() == 'true')


def _bucket():
    return os.getenv('M5_MINIO_BUCKET', 'sportsz-private')


def put(key, data, mime):
    if os.getenv('M5_MINIO_ENDPOINT'):
        c = _minio()
        if not c.bucket_exists(_bucket()):
            try: c.make_bucket(_bucket())
            except Exception:
                if not c.bucket_exists(_bucket()): raise
        c.put_object(_bucket(), key, io.BytesIO(data), len(data), content_type=mime)
    else:
        p = _root() / key
        with p.open('xb') as f: f.write(data)


def read(key):
    if os.getenv('M5_MINIO_ENDPOINT'):
        response = _minio().get_object(_bucket(), key)
        try: return response.read()
        finally: response.close(); response.release_conn()
    return (_root() / key).read_bytes()


def delete(key):
    if not key: return
    if os.getenv('M5_MINIO_ENDPOINT'): _minio().remove_object(_bucket(), key)
    else: (_root() / key).unlink(missing_ok=True)


def scan_and_validate(data, mime):
    """Fail closed unless explicit local demo mode. Validate images/video as well."""
    from .validation import validate_bytes
    validate_bytes(mime, data)
    if mime.startswith('image/'):
        from PIL import Image
        with Image.open(io.BytesIO(data)) as image:
            if image.width * image.height > 40_000_000: raise ValueError('Image too large')
            image.verify()
    demo = os.getenv('M5_DEMO_UNSCANNED') == '1' and os.getenv('M5_DEMO_PROCESS') == '1'
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder) / 'upload'
        file.write_bytes(data)
        scanner = shutil.which('clamdscan') or shutil.which('clamscan')
        if not demo and os.getenv('M5_CLAMD_HOST'):
            try:
                with socket.create_connection((os.environ['M5_CLAMD_HOST'],int(os.getenv('M5_CLAMD_PORT','3310'))),timeout=90) as sock:
                    sock.sendall(b'zINSTREAM\0')
                    for i in range(0,len(data),65536):
                        chunk=data[i:i+65536];sock.sendall(struct.pack('!I',len(chunk))+chunk)
                    sock.sendall(b'\0\0\0\0')
                    response=b''
                    while not response.endswith(b'\0') and len(response)<4096:
                        part=sock.recv(1024)
                        if not part:break
                        response+=part
                if b' FOUND' in response:raise ValueError('Malware detected')
                if b' OK' not in response:raise RuntimeError('ClamAV scan failed')
            except OSError as e:raise RuntimeError('ClamAV unavailable') from e
        elif not demo:
            if not scanner: raise RuntimeError('ClamAV is unavailable; upload cannot be released')
            result = subprocess.run([scanner, '--no-summary', str(file)], capture_output=True, timeout=90)
            if result.returncode == 1: raise ValueError('Malware detected')
            if result.returncode != 0: raise RuntimeError('ClamAV scan failed')
        if mime == 'video/mp4':
            probe = shutil.which('ffprobe')
            if not probe: raise RuntimeError('ffprobe is required for MP4 validation')
            result = subprocess.run([probe, '-v', 'error', '-select_streams', 'v:0', '-show_entries', 'stream=codec_name', '-of', 'csv=p=0', str(file)], capture_output=True, timeout=30)
            if result.returncode or not result.stdout.strip(): raise ValueError('Invalid video stream')
    return 'demo_unscanned' if demo else 'clean'
