#!/usr/bin/env python3
# Copyright (c) 2026 Eslam Ahmed Fahmy. MIT Licence, see LICENSE.
"""Entry point for the candidate-match skill.

    python3 skill.py demo
    python3 skill.py match --candidates ./candidates --job job.txt --json
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from jobmatch.cli import main  # noqa: E402

if __name__ == "__main__":
    sys.exit(main())
