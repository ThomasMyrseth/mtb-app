import gzip
import json
import os
import pytest

os.environ["FLASK_ENV"] = "dev"

from services.rideDataStorage import save_ride_data, load_ride_data, delete_ride_data

SAMPLE = [{"latitude": 47.1, "longitude": 8.5, "altitude": 900.0, "lap": 1}]

def test_round_trip(tmp_path, monkeypatch):
    import services.rideDataStorage as m
    monkeypatch.setattr(m, "_TMP_DIR", str(tmp_path))
    monkeypatch.setattr(m, "_IS_DEV", True)

    ref = save_ride_data("test-ride-1", SAMPLE)
    assert ref.startswith("file://")
    loaded = load_ride_data(ref)
    assert loaded == SAMPLE
    delete_ride_data(ref)
    assert not os.path.exists(ref[7:])

def test_load_missing_returns_none():
    result = load_ride_data("file:///tmp/nonexistent_ride_xyz123.json.gz")
    assert result is None
