"""Run isolated API cases without replacing imports in the team's test process."""
import importlib.util
from pathlib import Path
import subprocess
import sys
import pytest


def test_m5_api_in_separate_process():
    if importlib.util.find_spec('mongomock') is None:
        pytest.skip('Install requirements-m5-demo.txt to run API integration tests')
    backend=Path(__file__).resolve().parents[1]
    result=subprocess.run([sys.executable,'-m','pytest','-q','m5_checks/api_cases.py'],cwd=backend,capture_output=True,text=True)
    assert result.returncode==0,result.stdout+'\n'+result.stderr
