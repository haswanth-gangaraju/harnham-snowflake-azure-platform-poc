"""
Platform data validator — quality assurance gates for pipeline layers.
Validates records before loading to Snowflake analytics and reporting schemas.
"""

import logging
from typing import Dict, List, Optional, Tuple

logger = logging.getLogger(__name__)


class PlatformValidator:
    """Quality gate validator for data platform pipelines."""

    def __init__(self, schema_config: Dict):
        self.required_cols = schema_config.get("required_columns", [])
        self.numeric_cols = schema_config.get("numeric_columns", [])
        self.max_null_rate = schema_config.get("max_null_rate", 0.05)
        self.allowed_values = schema_config.get("allowed_values", {})
        self.min_records = schema_config.get("min_records", 1)

    def validate(self, records: List[Dict], gate_name: str = "unnamed") -> Tuple[bool, List[str]]:
        if not records:
            return False, [f"Gate '{gate_name}': No records — minimum {self.min_records} required"]
        if len(records) < self.min_records:
            return False, [f"Gate '{gate_name}': {len(records)} records < minimum {self.min_records}"]

        errors = []
        errors.extend(self._check_columns(records))
        errors.extend(self._check_nulls(records))
        errors.extend(self._check_allowed_values(records))
        errors.extend(self._check_numerics(records))

        passed = len(errors) == 0
        status = "PASSED" if passed else "FAILED"
        logger.info(f"Gate '{gate_name}': {status} ({len(records)} records, {len(errors)} errors)")
        return passed, errors

    def _check_columns(self, records):
        actual = set(records[0].keys())
        return [f"Missing required column: '{c}'" for c in self.required_cols if c not in actual]

    def _check_nulls(self, records):
        n = len(records); errors = []
        for col in self.required_cols:
            nulls = sum(1 for r in records if r.get(col) is None or r.get(col) == "")
            rate = nulls / n
            if rate > self.max_null_rate:
                errors.append(f"Null rate '{col}': {rate:.1%} > {self.max_null_rate:.1%} threshold")
        return errors

    def _check_allowed_values(self, records):
        errors = []
        for col, allowed in self.allowed_values.items():
            bad = {r.get(col) for r in records if r.get(col) is not None and r.get(col) not in allowed}
            if bad:
                errors.append(f"Column '{col}' has disallowed values: {bad}")
        return errors

    def _check_numerics(self, records):
        errors = []
        for col in self.numeric_cols:
            fails = sum(
                1 for r in records
                if r.get(col) is not None and r.get(col) != ""
                and not _is_numeric(r.get(col))
            )
            if fails > 0:
                errors.append(f"Column '{col}': {fails} non-numeric values")
        return errors


def _is_numeric(value) -> bool:
    try:
        float(value)
        return True
    except (ValueError, TypeError):
        return False


def reconcile(source_count: int, target_count: int, label: str, tolerance: float = 0.001) -> Tuple[bool, str]:
    if source_count == 0:
        return False, f"FAIL '{label}': source_count=0"
    diff = abs(source_count - target_count) / source_count
    if diff > tolerance:
        return False, f"FAIL '{label}': source={source_count} target={target_count} ({diff:.2%} > {tolerance:.2%})"
    return True, f"PASS '{label}': source={source_count} target={target_count} ({diff:.4%} deviation)"
