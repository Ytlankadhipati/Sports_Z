from fastapi import APIRouter, Depends, Request, HTTPException
from app.core.dependencies import get_current_athlete, get_current_user
from app.modules.sports_record.router import call, wrap
from app.modules.sports_record.schemas import VerificationCreate, VerificationDecision, VerificationResubmit
from app.modules.sports_record import repository as r
from . import service as s

router=APIRouter(prefix='/v1',tags=['verification'])

@router.post('/verification',status_code=201)
def submit(body:VerificationCreate,request:Request,user=Depends(get_current_athlete)):
    return wrap(call(s.create,user['user_id'],body),request)

@router.get('/me/verification')
def listing(request:Request,user=Depends(get_current_athlete)):
    return wrap(s.listing(user['user_id']),request)

@router.get('/me/verification/{pid}')
def detail(pid:str,request:Request,user=Depends(get_current_athlete)):
    return wrap(s.expose(call(s.owned,user['user_id'],pid)),request)

@router.post('/me/verification/{pid}/resubmit')
def resubmit(pid:str,request:Request,body:VerificationResubmit=VerificationResubmit(),user=Depends(get_current_athlete)):
    return wrap(call(s.resubmit,user['user_id'],pid,body),request)

def admin(user=Depends(get_current_user)):
    if user.get('role')!='admin': raise HTTPException(403,{'code':'FORBIDDEN','message':'Admin role required'})
    return user

@router.get('/admin/verification')
def admin_list(request:Request,status:str='pending',user=Depends(admin)):
    return wrap([s.expose(x) for x in r.verification_requests.find({'status':status}).sort('created_at',1).limit(100)],request)

@router.post('/admin/verification/{pid}/decide')
def decide(pid:str,body:VerificationDecision,request:Request,user=Depends(admin)):
    return wrap(call(s.decide,pid,user['user_id'],body),request)
