#!/usr/bin/env python3
"""Count finding-shaped evidence records in an Efterlev provenance store.

Reads .efterlev/store.db directly via sqlite3 without importing the
Efterlev package, so this script works without needing Efterlev on
PYTHONPATH. Emits a single integer to stdout; on any error, emits 0.

Usage:
    python3 count-findings.py <path-to-store.db>

The "finding" surrogate at scan-action v1.0.0 is an evidence record
whose JSON payload contains a "gap" field. This matches the finding
classifier in Efterlev's own scripts/ci_pr_summary.py. When Efterlev
exposes a proper `efterlev ci-summary` CLI subcommand, this script
becomes redundant and scan-action should migrate to it.
"""

from __future__ import annotations

import sqlite3
import sys


def count_findings(db_path: str) -> int:
    try:
        conn = sqlite3.connect(db_path)
        cur = conn.execute(
            "SELECT COUNT(*) FROM records "
            "WHERE record_type = 'evidence' "
            "AND payload LIKE '%\"gap\"%'"
        )
        (count,) = cur.fetchone()
        return int(count)
    except sqlite3.Error:
        return 0


def main() -> int:
    if len(sys.argv) != 2:
        print(0)
        return 0
    print(count_findings(sys.argv[1]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
