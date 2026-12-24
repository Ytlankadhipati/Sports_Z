from fastapi import APIRouter, Depends, HTTPException, Request, Response
from starlette.concurrency import run_in_threadpool
from urllib.parse import quote
import re
from app.core.dependencies import get_current_athlete
from app.modules.sports_record.schemas import UploadRequest, AssetPatch
from app.modules.sports_record.router import call, wrap
from app.modules.sports_record.service import public
from . import service as s, storage

router = APIRouter(prefix='/v1', tags=['evidence'])

def mount(kind):
    @router.post(f'/{kind}/upload-url', status_code=201)
    def create(body: UploadRequest, request: Request, user=Depends(get_current_athlete)):
        return wrap(call(s.create,user['user_id'],kind,body),request)

    @router.post(f'/{kind}/{{pid}}/confirm')
    def confirm(pid: str, request: Request, user=Depends(get_current_athlete)):
        return wrap(call(s.confirm,user['user_id'],kind,pid),request)

    @router.get(f'/me/{kind}')
    def listing(request: Request, user=Depends(get_current_athlete)):
        return wrap(s.list_assets(user['user_id'],kind),request)

    @router.get(f'/{kind}/{{pid}}')
    def detail(pid: str, request: Request, user=Depends(get_current_athlete)):
        return wrap(public(call(s.own,user['user_id'],kind,pid)),request)

    @router.patch(f'/{kind}/{{pid}}')
    def edit(pid: str, body: AssetPatch, request: Request, user=Depends(get_current_athlete)):
        return wrap(call(s.patch,user['user_id'],kind,pid,body),request)

    @router.delete(f'/{kind}/{{pid}}', status_code=204)
    def remove(pid: str, user=Depends(get_current_athlete)):
        call(s.remove,user['user_id'],kind,pid)
        return Response(status_code=204)

    @router.get(f'/{kind}/{{pid}}/' + ('playback-url' if kind=='media' else 'url'))
    def signed_url(pid: str, request: Request, user=Depends(get_current_athlete)):
        return wrap(call(s.download_link,user['user_id'],kind,pid),request)

    @router.get(f'/{kind}/{{pid}}/file')
    def file(pid: str, expires: int, signature: str, request: Request):
        # Short-lived bearer capability; only the authenticated owner can mint it.
        row = s.collection(kind).find_one({'public_id':pid,'status':'ready'})
        if not row: raise HTTPException(404,'Asset not found')
        call(s.check_signature,'read',kind,row,expires,signature)
        try: data = storage.read(row['storage_key'])
        except FileNotFoundError: raise HTTPException(404,'Asset not found')
        disposition = 'attachment' if kind=='documents' else 'inline'
        headers={'Content-Disposition':f"{disposition}; filename*=UTF-8''{quote(row['filename'],safe='')}", 'Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer','Accept-Ranges':'bytes'}
        range_header=request.headers.get('range')
        if range_header:
            match=re.fullmatch(r'bytes=(\d*)-(\d*)',range_header)
            total=len(data)
            if not match or not any(match.groups()): return Response(status_code=416,headers={'Content-Range':f'bytes */{total}'})
            first,last=match.groups()
            if first: start=int(first); end=min(int(last),total-1) if last else total-1
            else: start=max(0,total-int(last)); end=total-1
            if start>=total or end<start: return Response(status_code=416,headers={'Content-Range':f'bytes */{total}'})
            headers['Content-Range']=f'bytes {start}-{end}/{total}'
            return Response(data[start:end+1],status_code=206,media_type=row['content_type'],headers=headers)
        return Response(data,media_type=row['content_type'],headers=headers)

mount('media')
mount('documents')

@router.put('/storage/{kind}/{pid}')
async def upload(kind: str, pid: str, expires: int, signature: str, request: Request, user=Depends(get_current_athlete)):
    row = await run_in_threadpool(call,s.own,user['user_id'],kind,pid)
    call(s.check_signature,'upload',kind,row,expires,signature)
    if row['status'] != 'awaiting_upload': raise HTTPException(409,'Upload already received')
    data = bytearray()
    async for chunk in request.stream():
        if len(data)+len(chunk) > row['size_bytes']: raise HTTPException(413,'Upload exceeds declared size')
        data.extend(chunk)
    result = await run_in_threadpool(call,s.upload,user['user_id'],kind,pid,request.headers.get('content-type','').split(';')[0],bytes(data),expires,signature)
    return wrap(result,request)
