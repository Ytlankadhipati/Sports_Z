import pytest
from app.modules.evidence.validation import validate_metadata, validate_bytes, sign, valid
from app.modules.verification.state import can_transition
from app.modules.sports_record.schemas import PerformanceCreate, AssetPatch
from pydantic import ValidationError

@pytest.mark.parametrize('kind,name,mime,size',[('media','x.pdf','application/pdf',1),('documents','x.mp4','video/mp4',1),('media','../x.png','image/png',1),('media','x.png','image/png',0),('media','x.jpg','image/png',1),('media','x.png','image/png',52428801)])
def test_metadata_rejects(kind,name,mime,size):
    with pytest.raises(ValueError):validate_metadata(kind,name,mime,size)

def test_valid_metadata_and_magic():
    validate_metadata('documents','proof.pdf','application/pdf',50)
    validate_bytes('application/pdf',b'%PDF-1.4\n%%EOF')
    with pytest.raises(ValueError):validate_bytes('image/png',b'not an image')
    with pytest.raises(ValueError):validate_bytes('application/pdf',b'%PDF-1.4 without trailer')

def test_signed_capability():
    secret='secret'*8
    expiry,sig=sign(secret,'read','media','id','owner',300,now=1000)
    assert valid(secret,'read','media','id','owner',expiry,sig,now=1001)
    assert not valid(secret,'read','media','id','other',expiry,sig,now=1001)
    assert not valid(secret,'upload','media','id','owner',expiry,sig,now=1001)
    assert not valid(secret,'read','documents','id','owner',expiry,sig,now=1001)
    assert not valid(secret,'read','media','id','owner',expiry,sig,now=1300)
    assert not valid(secret,'read','media','id','owner',expiry+1,sig,now=1001)

def test_transitions():
    assert can_transition('pending','needs_info')
    assert can_transition('needs_info','pending')
    assert can_transition('in_review','verified')
    assert can_transition('verified','revoked')
    assert not can_transition('verified','pending')
    assert not can_transition('pending','revoked')
    assert not can_transition('rejected','verified')

def test_server_owned_fields_and_nonfinite():
    with pytest.raises(ValidationError):AssetPatch(verification_status='verified')
    with pytest.raises(ValidationError):PerformanceCreate(sport_id='athletics',metric_key='100m_time',value=float('nan'),unit='s',recorded_at='2026-12-20T10:00:00Z')
