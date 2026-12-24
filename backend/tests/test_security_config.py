import importlib
import pytest

import app.core.security as security


def test_missing_jwt_secret_key_fails_fast(monkeypatch):
    monkeypatch.delenv("JWT_SECRET_KEY", raising=False)
    monkeypatch.setattr("dotenv.load_dotenv", lambda *a, **kw: False)
    with pytest.raises(RuntimeError, match="JWT_SECRET_KEY is not configured"):
        importlib.reload(security)
    # Restore module state with real env
    monkeypatch.undo()
    importlib.reload(security)
