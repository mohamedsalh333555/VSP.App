#!/usr/bin/env python3
"""Read-only release gate for the six reviewed VSP shields.

Run from any directory: python3 scripts/verify_reviewed_shields.py
Exits nonzero if an old, missing, modified, or misaligned shield remains.
This is an asset-integrity check, not a substitute for Flutter or visual QA.
"""
import hashlib
import pathlib
import re
import struct
import sys

from import_reviewed_shields import APPROVED


def main():
    root = pathlib.Path(__file__).resolve().parent.parent
    renderer = root / "lib/shared/widgets/shields/vsp_shield_badge.dart"
    asset_dir = root / "assets/images/shields"
    source = renderer.read_text(encoding="utf-8")
    failures = []
    for tier, (expected_hash, bounds) in APPROVED.items():
        path = asset_dir / f"shield_{tier}.png"
        problems = []
        if not path.is_file():
            problems.append("missing PNG")
        else:
            data = path.read_bytes()
            if hashlib.sha256(data).hexdigest() != expected_hash:
                problems.append("SHA-256 differs from reviewed artwork")
            if (len(data) < 26 or data[:8] != b"\x89PNG\r\n\x1a\n"
                    or struct.unpack(">II", data[16:24]) != (512, 512)
                    or data[25] != 6):
                problems.append("expected 512x512 RGBA PNG")
        pattern = rf"TeamShieldTier\.{tier}\s*=>\s*const Rect\.fromLTRB\(([^)]*)\)"
        matches = re.findall(pattern, source)
        expected = tuple(map(float, bounds))
        try:
            actual = tuple(float(part.strip()) for part in matches[0].split(",")) if len(matches) == 1 else ()
        except ValueError:
            actual = ()
        if actual != expected:
            problems.append("renderer bounds do not match reviewed artwork")
        if problems:
            failures.append(tier)
            print(f"FAIL {tier}: {'; '.join(problems)}")
        else:
            print(f"PASS {tier}: approved PNG and renderer bounds")
    print(f"{len(APPROVED) - len(failures)}/{len(APPROVED)} approved shields verified")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
