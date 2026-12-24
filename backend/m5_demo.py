"""Isolated local demo only. Never mount this app in production.
Run: python -m uvicorn m5_demo:app --host 127.0.0.1 --port 8000
In-memory DB and synthetic identities; restarts reset records.
"""
import os
import sys
import tempfile
import types
from uuid import uuid4
import mongomock
from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware

os.environ['M5_DEMO_UNSCANNED']='1'
os.environ['M5_DEMO_PROCESS']='1'
os.environ['M5_SIGNING_SECRET']=uuid4().hex+uuid4().hex
_storage=tempfile.TemporaryDirectory(prefix='sportsz-m5-demo-')
os.environ['M5_LOCAL_STORAGE_DIR']=_storage.name
os.environ.pop('M5_MINIO_ENDPOINT',None)
# Only this dedicated process has synthetic DB and auth. main.py never imports it.
database=types.ModuleType('app.core.database')
database.db=mongomock.MongoClient()['sportsz_m5_demo']
database.sports_collection=database.db['sports']
database.sports_ids_collection=database.db['sports_ids']
sys.modules['app.core.database']=database
for sport,metrics in [('athletics',[{'key':'100m_time','unit':'s','min_value':5,'max_value':120,'direction':'lower'}]),('football',[{'key':'goals','unit':'count','min_value':0,'max_value':1000}]),('cricket',[{'key':'runs','unit':'count','min_value':0,'max_value':10000}])]:
    database.sports_collection.insert_one({'sport_id':sport,'config':{'metrics':metrics}})
deps=types.ModuleType('app.core.dependencies')
def get_current_user(x_demo_user:str|None=Header(default=None)):
    if x_demo_user not in ('athlete','other','admin'): raise HTTPException(401,'Select a local demo identity')
    return {'user_id':'demo-'+x_demo_user,'role':'admin' if x_demo_user=='admin' else 'athlete'}
from fastapi import Depends
def get_current_athlete(user=Depends(get_current_user)):
    if user['role']!='athlete': raise HTTPException(403,'Athlete role required')
    return user
deps.get_current_user=get_current_user;deps.get_current_athlete=get_current_athlete
sys.modules['app.core.dependencies']=deps
from app.core.errors import register_error_handlers
from app.modules.sports_record import router as records, repository
from app.modules.evidence import router as evidence
from app.modules.verification import router as verification
repository.ensure_indexes()
app=FastAPI(title='SportsZ M5 LOCAL DEMO — synthetic data only')
app.add_middleware(CORSMiddleware,allow_origin_regex=r'http://(localhost|127\.0\.0\.1)(:\d+)?',allow_methods=['*'],allow_headers=['*'])
register_error_handlers(app)
@app.middleware('http')
async def request_id(request:Request,call_next):
    request.state.request_id=str(uuid4());return await call_next(request)
for mod in (records,evidence,verification): app.include_router(mod.router)
@app.get('/')
def root(): return {'message':'SportsZ M5 local demo running','warning':'Synthetic users, in-memory DB, malware scanning disabled; no real personal data.'}
