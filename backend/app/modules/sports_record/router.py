from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response
from app.core.dependencies import get_current_athlete, get_current_user
from . import service as s, repository as r
from .schemas import *

router=APIRouter(prefix='/v1',tags=['sports-record','evidence'])

def fail(exc): return HTTPException(status_code=exc.status,detail={'code':exc.code,'message':exc.message,'details':[]})
def wrap(data,request): return {'data':data,'meta':{'next_cursor':None,'request_id':getattr(request.state, "request_id", None)}}
def call(fn,*args,**kwargs):
 try:return fn(*args,**kwargs)
 except s.DomainError as e:raise fail(e)

@router.get('/me/performance')
def my_performance(request:Request,metric_key:str|None=None,user=Depends(get_current_athlete)):
 return wrap(s.list_performance(user['user_id'],metric_key),request)
@router.post('/performance',status_code=201)
def add_performance(body:PerformanceCreate,request:Request,user=Depends(get_current_athlete)):
 return wrap(call(s.create_performance,user['user_id'],body),request)
@router.get('/performance/{public_id}')
def performance_detail(public_id:str,request:Request,user=Depends(get_current_athlete)):
 item=s.public(s._get(r.performance_entries,public_id,user['user_id']))
 if not item: raise HTTPException(404,detail={'code':'NOT_FOUND','message':'Performance record not found','details':[]})
 return wrap(item,request)
@router.patch('/performance/{public_id}')
def edit_performance(public_id:str,body:PerformancePatch,request:Request,user=Depends(get_current_athlete)):
 return wrap(call(s.patch_performance,user['user_id'],public_id,body),request)
@router.delete('/performance/{public_id}',status_code=204)
def remove_performance(public_id:str,user=Depends(get_current_athlete)):
 call(s.delete_performance,user['user_id'],public_id); return Response(status_code=204)
@router.get('/athletes/{sportsz_id}/stats')
def public_stats(sportsz_id:str,request:Request,user=Depends(get_current_athlete)):
 # Public profile identifier is resolved through M1's sports_ids collection; never query another owner's records by arbitrary user id.
 from app.core.database import sports_ids_collection
 identity=sports_ids_collection.find_one({'sportsz_id':sportsz_id})
 if not identity or identity['user_id'] != user['user_id']: raise HTTPException(404,detail={'code':'NOT_FOUND','message':'Athlete not found','details':[]})
 rows=r.performance_entries.find({'user_id':identity['user_id'],'verification_status':'verified'}).sort('recorded_at',-1).limit(100)
 return wrap([{k:v for k,v in x.items() if k not in ('_id','user_id','notes','evidence_media_id')} for x in rows],request)
@router.get('/me/metric-bests')
def metric_best(request:Request,sport_id:str|None=None,user=Depends(get_current_athlete)):
 return wrap(s.read_metric_bests(user['user_id'],sport_id),request)

@router.get('/me/achievements')
def my_achievements(request:Request,user=Depends(get_current_athlete)): return wrap(s.list_achievements(user['user_id']),request)
@router.post('/achievements',status_code=201)
def add_achievement(body:AchievementCreate,request:Request,user=Depends(get_current_athlete)): return wrap(call(s.create_achievement,user['user_id'],body),request)
@router.get('/achievements/{public_id}')
def achievement_detail(public_id:str,request:Request,user=Depends(get_current_athlete)):
 item=s.public(s._get(r.achievements,public_id,user['user_id']))
 if not item:raise HTTPException(404,detail={'code':'NOT_FOUND','message':'Achievement not found','details':[]})
 return wrap(item,request)
@router.patch('/achievements/{public_id}')
def edit_achievement(public_id:str,body:AchievementPatch,request:Request,user=Depends(get_current_athlete)):return wrap(call(s.update_achievement,user['user_id'],public_id,body),request)
@router.delete('/achievements/{public_id}',status_code=204)
def remove_achievement(public_id:str,user=Depends(get_current_athlete)):call(s.delete_achievement,user['user_id'],public_id);return Response(status_code=204)

