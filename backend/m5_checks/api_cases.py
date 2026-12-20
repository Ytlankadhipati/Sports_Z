"""Run in a separate pytest invocation from existing project tests (demo isolates imports)."""
import pytest
pytest.importorskip('mongomock')
from fastapi.testclient import TestClient
from m5_demo import app

H={'X-Demo-User':'athlete'}; OTHER={'X-Demo-User':'other'}; ADMIN={'X-Demo-User':'admin'}
client=TestClient(app)

def test_full_evidence_verification_flow():
    content=b'%PDF-1.4\n%%EOF'
    created=client.post('/v1/documents/upload-url',headers=H,json={'filename':'demo.pdf','content_type':'application/pdf','size_bytes':len(content)})
    assert created.status_code==201,created.text
    intent=created.json()['data'];pid=intent['upload_id']
    assert client.post(f'/v1/documents/{pid}/confirm',headers=H).status_code==409
    assert client.get(f'/v1/documents/{pid}',headers=OTHER).status_code==404
    assert client.put(intent['upload_url'],headers={**OTHER,'Content-Type':'application/pdf'},content=content).status_code==404
    assert client.put(intent['upload_url'],headers={**H,'Content-Type':'application/pdf'},content=content).status_code==200
    confirmed=client.post(f'/v1/documents/{pid}/confirm',headers=H)
    assert confirmed.status_code==200,confirmed.text
    assert confirmed.json()['data']['status']=='ready'
    signed=client.get(f'/v1/documents/{pid}/url',headers=H).json()['data']['url']
    assert client.get(signed).content==content
    assert client.get(signed+'bad').status_code==403
    body={'domain':'document','target_id':pid}
    req=client.post('/v1/verification',headers=H,json=body);assert req.status_code==201,req.text
    vid=req.json()['data']['public_id']
    assert client.post('/v1/verification',headers=H,json=body).status_code==409
    assert client.post(f'/v1/admin/verification/{vid}/decide',headers=H,json={'decision':'verified','reason':'test'}).status_code==403
    assert client.post(f'/v1/admin/verification/{vid}/decide',headers=ADMIN,json={'decision':'needs_info','reason':'More evidence'}).status_code==200
    assert client.post(f'/v1/me/verification/{vid}/resubmit',headers=H,json={'note':'Updated'}).status_code==200
    assert client.post(f'/v1/admin/verification/{vid}/decide',headers=ADMIN,json={'decision':'verified','reason':'Test reviewed'}).status_code==200
    assert client.get(f'/v1/documents/{pid}',headers=H).json()['data']['verification_status']=='verified'
    assert client.delete(f'/v1/documents/{pid}',headers=H).status_code==409

def test_metric_validation_and_direction():
    body={'sport_id':'athletics','metric_key':'100m_time','unit':'s','recorded_at':'2026-12-20T10:00:00Z'}
    for value in [13.0,12.0]:
        resp=client.post('/v1/performance',headers=H,json={**body,'value':value});assert resp.status_code==201,resp.text
    pid=resp.json()['data']['public_id']
    assert client.patch(f'/v1/performance/{pid}',headers=H,json={'value':-1}).status_code==422
    assert client.get('/v1/me/metric-bests',headers=H).json()['data'][0]['value']==12.0
    assert client.get('/v1/me/performance',headers=OTHER).json()['data']==[]
