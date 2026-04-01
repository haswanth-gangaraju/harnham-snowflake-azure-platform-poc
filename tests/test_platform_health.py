"""Tests for PlatformHealthChecker and check_data_freshness."""

import sys
from pathlib import Path
import pytest
sys.path.insert(0, str(Path(__file__).parent.parent))
from pipeline.platform_health import PlatformHealthChecker, check_data_freshness

VALID_CONFIG = {
    "snowflake_account": "xy12345.west-europe.azure",
    "warehouse_name": "PLATFORM_WH_DEV",
    "databases": ["RAW_DB", "ANALYTICS_DB", "REPORTING_DB"],
    "max_data_age_hours": 25,
    "environment": "dev",
}


def test_check_all_passes_with_valid_config():
    checker = PlatformHealthChecker(VALID_CONFIG)
    results = checker.check_all()
    assert results["warehouse_config_valid"] is True
    assert results["database_config_valid"] is True
    assert results["environment_valid"] is True


def test_warehouse_check_fails_when_missing():
    cfg = {**VALID_CONFIG, "warehouse_name": ""}
    checker = PlatformHealthChecker(cfg)
    results = checker.check_all()
    assert results["warehouse_config_valid"] is False


def test_database_check_fails_when_empty():
    cfg = {**VALID_CONFIG, "databases": []}
    checker = PlatformHealthChecker(cfg)
    results = checker.check_all()
    assert results["database_config_valid"] is False


def test_environment_check_fails_for_invalid_env():
    cfg = {**VALID_CONFIG, "environment": "local"}
    checker = PlatformHealthChecker(cfg)
    results = checker.check_all()
    assert results["environment_valid"] is False


def test_environment_staging_passes():
    cfg = {**VALID_CONFIG, "environment": "staging"}
    checker = PlatformHealthChecker(cfg)
    results = checker.check_all()
    assert results["environment_valid"] is True


def test_generate_report_contains_pass():
    checker = PlatformHealthChecker(VALID_CONFIG)
    report = checker.generate_report()
    assert "PASS" in report
    assert "Platform Health Report" in report


def test_generate_report_contains_fail_on_bad_config():
    cfg = {**VALID_CONFIG, "warehouse_name": "", "environment": "unknown"}
    checker = PlatformHealthChecker(cfg)
    report = checker.generate_report()
    assert "FAIL" in report


def test_freshness_passes_with_valid_timestamps():
    records = [
        {"fund_id": "F001", "load_ts": "2024-01-15T10:00:00Z"},
        {"fund_id": "F002", "load_ts": "2024-01-16T09:00:00Z"},
    ]
    passed, msg = check_data_freshness(records, "load_ts")
    assert passed is True and "PASS" in msg


def test_freshness_fails_on_empty_records():
    passed, msg = check_data_freshness([], "load_ts")
    assert passed is False


def test_freshness_fails_when_column_missing():
    records = [{"fund_id": "F001"}, {"fund_id": "F002"}]
    passed, msg = check_data_freshness(records, "load_ts")
    assert passed is False and "no non-null" in msg
