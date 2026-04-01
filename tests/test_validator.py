"""Tests for PlatformValidator and reconcile."""

import sys
from pathlib import Path
import pytest
sys.path.insert(0, str(Path(__file__).parent.parent))
from pipeline.validator import PlatformValidator, reconcile

SCHEMA = {
    "required_columns": ["fund_id", "instrument_id", "trade_date", "notional"],
    "numeric_columns": ["notional", "quantity"],
    "max_null_rate": 0.05,
    "allowed_values": {"asset_class": ["EQUITY", "BOND", "FX", "COMMODITY"]},
    "min_records": 1,
}

VALID = [
    {"fund_id": "F001", "instrument_id": "GB0001", "trade_date": "2024-01-15", "notional": "1000000", "quantity": "500", "asset_class": "EQUITY"},
    {"fund_id": "F002", "instrument_id": "US0002", "trade_date": "2024-01-16", "notional": "500000", "quantity": "200", "asset_class": "BOND"},
]

def test_valid_records_pass():
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate(VALID, "raw_to_analytics")
    assert passed is True and errors == []

def test_missing_column_fails():
    bad = [{"instrument_id": "GB001", "trade_date": "2024-01-15", "notional": "1000"}]
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate(bad, "test_gate")
    assert passed is False and any("fund_id" in e for e in errors)

def test_high_null_rate_fails():
    records = [
        {"fund_id": None, "instrument_id": "GB001", "trade_date": "2024-01-15", "notional": "1000"},
        {"fund_id": None, "instrument_id": "GB002", "trade_date": "2024-01-16", "notional": "2000"},
        {"fund_id": "F001", "instrument_id": "GB003", "trade_date": "2024-01-17", "notional": "3000"},
        {"fund_id": "F002", "instrument_id": "GB004", "trade_date": "2024-01-18", "notional": "4000"},
    ]
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate(records, "null_test")
    assert passed is False and any("fund_id" in e and "Null rate" in e for e in errors)

def test_disallowed_asset_class_fails():
    bad = [{"fund_id": "F001", "instrument_id": "GB001", "trade_date": "2024-01-15", "notional": "1000", "asset_class": "CRYPTO"}]
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate(bad, "allowed_val_test")
    assert passed is False and any("asset_class" in e for e in errors)

def test_non_numeric_notional_fails():
    bad = [{"fund_id": "F001", "instrument_id": "GB001", "trade_date": "2024-01-15", "notional": "not_a_number"}]
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate(bad, "numeric_test")
    assert passed is False and any("notional" in e for e in errors)

def test_empty_records_fail():
    v = PlatformValidator(SCHEMA)
    passed, errors = v.validate([], "empty_test")
    assert passed is False

def test_reconcile_passes():
    passed, msg = reconcile(1000, 1000, "fund_trades")
    assert passed is True

def test_reconcile_within_tolerance():
    passed, msg = reconcile(1000, 999, "fund_trades", tolerance=0.002)
    assert passed is True

def test_reconcile_fails_large_discrepancy():
    passed, msg = reconcile(1000, 850, "fund_trades")
    assert passed is False and "FAIL" in msg

def test_reconcile_zero_source():
    passed, msg = reconcile(0, 0, "empty_source")
    assert passed is False
