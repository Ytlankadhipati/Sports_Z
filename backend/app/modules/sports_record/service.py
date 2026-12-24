"""M5 domain services. Source/verification fields are server-owned."""
from datetime import datetime, timezone
from uuid import uuid4
import math
from . import repository as r
from pymongo.errors import DuplicateKeyError

class DomainError(Exception):
 def __init__(self,status,code,message): self.status=status; self.code=code; self.message=message

def public(doc):
 if not doc:return None
 x=dict(doc); x.pop("_id",None); x.pop("storage_key",None); return x
def _get(col,pid,uid=None):
 q={"public_id":pid}
 if uid is not None:q["user_id"]=uid
 return col.find_one(q)
def ensure_not_under_review(uid,domain,pid):
 if r.verification_requests.find_one({"user_id":uid,"domain":domain,"target_id":pid,"status":{"$in":["pending","in_review","needs_info"]}}):
  raise DomainError(409,"UNDER_REVIEW","Record cannot be changed during verification")
def list_performance(uid,metric=None):
 q={"user_id":uid}
 if metric:q["metric_key"]=metric
 return [public(x) for x in r.performance_entries.find(q).sort("recorded_at",-1).limit(200)]
def validate_metric(data):
 """Validate metric against M1 sport config when a metric definition exists."""
 if not math.isfinite(data.value): raise DomainError(422,"INVALID_VALUE","Metric must be finite")
 from app.core.database import sports_collection
 sport=sports_collection.find_one({"$or":[{"sport_id":data.sport_id},{"id":data.sport_id},{"_id":data.sport_id}]})
 if not sport: raise DomainError(422,"UNKNOWN_SPORT","Sport is not present in the M1 sports catalog")
 config=sport.get("config") or {}
 metrics=config.get("metrics") or config.get("performance_metrics") or []
 definition=next((m for m in metrics if m.get("key")==data.metric_key or m.get("metric_key")==data.metric_key),None)
 if metrics and definition is None: raise DomainError(422,"UNKNOWN_METRIC","Metric is not configured for this sport")
 if definition:
  expected=definition.get("unit")
  if expected and expected != data.unit: raise DomainError(422,"INVALID_UNIT",f"Expected unit: {expected}")
  minimum=definition.get("min_value"); maximum=definition.get("max_value")
  if minimum is not None and data.value < minimum: raise DomainError(422,"VALUE_OUT_OF_RANGE","Metric value is below configured minimum")
  if maximum is not None and data.value > maximum: raise DomainError(422,"VALUE_OUT_OF_RANGE","Metric value is above configured maximum")
 return definition or {}
def create_performance(uid,data):
 validate_metric(data)
 d=data.model_dump(); d.update(public_id=str(uuid4()),user_id=uid,source="athlete",endorsement={"status":"none"},verification_status="unverified",created_at=r.utcnow(),updated_at=r.utcnow())
 r.performance_entries.insert_one(d); rebuild_metric_best(uid,d["sport_id"],d["metric_key"]); return public(d)
def patch_performance(uid,pid,data):
 old=_get(r.performance_entries,pid,uid)
 if not old: raise DomainError(404,"NOT_FOUND","Performance record not found")
 ensure_not_under_review(uid,"performance",pid)
 if old.get("verification_status")=="verified": raise DomainError(409,"VERIFIED_IMMUTABLE","Verified records cannot be edited")
 changes=data.model_dump(exclude_unset=True)
 if not changes: raise DomainError(422,"EMPTY_PATCH","Provide at least one field")
 from .schemas import PerformanceCreate
 merged={k:changes.get(k,old.get(k)) for k in PerformanceCreate.model_fields}
 if any(merged[k] is None for k in ("value","unit","recorded_at")): raise DomainError(422,"INVALID_VALUE","Required metric fields cannot be null")
 validate_metric(PerformanceCreate(**merged))
 changes.update(endorsement={"status":"none"},verification_status="unverified",updated_at=r.utcnow())
 r.performance_entries.update_one({"_id":old["_id"]},{"$set":changes})
 updated=r.performance_entries.find_one({"_id":old["_id"]}); rebuild_metric_best(uid,old["sport_id"],old["metric_key"]); return public(updated)
def delete_performance(uid,pid):
 old=_get(r.performance_entries,pid,uid)
 if not old: raise DomainError(404,"NOT_FOUND","Performance record not found")
 ensure_not_under_review(uid,"performance",pid)
 if old.get("verification_status")=="verified": raise DomainError(409,"VERIFIED_IMMUTABLE","Verified records cannot be deleted")
 r.performance_entries.delete_one({"_id":old["_id"]}); rebuild_metric_best(uid,old["sport_id"],old["metric_key"]); return True
def rebuild_metric_best(uid,sport,metric):
 rows=list(r.performance_entries.find({"user_id":uid,"sport_id":sport,"metric_key":metric}))
 if not rows: r.metric_bests.delete_one({"user_id":uid,"sport_id":sport,"metric_key":metric}); return
 # Default direction is higher-is-better; sport config can later override via M1 config contract.
 from app.core.database import sports_collection
 config=(sports_collection.find_one({"sport_id":sport}) or {}).get("config",{})
 definition=next((m for m in (config.get("metrics") or config.get("performance_metrics") or []) if (m.get("key") or m.get("metric_key"))==metric),{})
 choose=min if definition.get("direction") in ("lower","lower_is_better","min") else max
 best=choose(rows,key=lambda x:float(x["value"]))
 verified=[x for x in rows if x.get("verification_status")=="verified"]
 best_verified=choose(verified,key=lambda x:float(x["value"])) if verified else None
 r.metric_bests.update_one({"user_id":uid,"sport_id":sport,"metric_key":metric},{"$set":{"value":best["value"],"unit":best["unit"],"best_verified_value":best_verified["value"] if best_verified else None,"best_verified_entry_id":best_verified["public_id"] if best_verified else None,"updated_at":r.utcnow()}},upsert=True)
def read_metric_bests(uid,sport_id=None):
 q={"user_id":uid}
 if sport_id:q["sport_id"]=sport_id
 return [public(x) for x in r.metric_bests.find(q)]
def create_from_event(uid,sport_id,results,event_id):
 """Idempotent event-result ingestion. results: [{metric_key,value,unit,recorded_at?}]."""
 created=[]
 for item in results:
  key=f"event:{event_id}:{uid}:{item['metric_key']}"
  exists=r.performance_entries.find_one({"idempotency_key":key})
  if exists: created.append(public(exists)); continue
  d={"public_id":str(uuid4()),"idempotency_key":key,"user_id":uid,"sport_id":sport_id,"metric_key":item["metric_key"],"value":float(item["value"]),"unit":item["unit"],"recorded_at":item.get("recorded_at") or r.utcnow(),"source":"event","source_event_id":event_id,"verification_status":"unverified","endorsement":{"status":"none"},"created_at":r.utcnow(),"updated_at":r.utcnow()}
  try:r.performance_entries.insert_one(d)
  except DuplicateKeyError:
   d=r.performance_entries.find_one({"idempotency_key":key})
  rebuild_metric_best(uid,sport_id,item["metric_key"]); created.append(public(d))
 return created
def list_achievements(uid):return [public(x) for x in r.achievements.find({"user_id":uid}).sort("created_at",-1).limit(200)]
def create_achievement(uid,data):
 d=data.model_dump(); d.update(public_id=str(uuid4()),user_id=uid,verification_status="unverified",created_at=r.utcnow(),updated_at=r.utcnow()); r.achievements.insert_one(d); return public(d)
def update_achievement(uid,pid,data):
 old=_get(r.achievements,pid,uid)
 if not old:raise DomainError(404,"NOT_FOUND","Achievement not found")
 ensure_not_under_review(uid,"achievement",pid)
 if old.get("verification_status")=="verified":raise DomainError(409,"VERIFIED_IMMUTABLE","Verified achievements cannot be edited")
 changes=data.model_dump(exclude_unset=True)
 if not changes or ("title" in changes and changes["title"] is None):raise DomainError(422,"INVALID_PATCH","Provide a valid achievement change")
 changes.update(verification_status="unverified",updated_at=r.utcnow()); r.achievements.update_one({"_id":old["_id"]},{"$set":changes}); return public(r.achievements.find_one({"_id":old["_id"]}))
def delete_achievement(uid,pid):
 old=_get(r.achievements,pid,uid)
 if not old:raise DomainError(404,"NOT_FOUND","Achievement not found")
 ensure_not_under_review(uid,"achievement",pid)
 if old.get("verification_status")=="verified":raise DomainError(409,"VERIFIED_IMMUTABLE","Verified achievements cannot be deleted")
 r.achievements.delete_one({"_id":old["_id"]}); return True
