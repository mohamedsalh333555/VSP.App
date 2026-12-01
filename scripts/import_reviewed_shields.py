#!/usr/bin/env python3
"""Import the reviewed VSP shield pack into an isolated checkout, then run Flutter tests.

Usage: python3 scripts/import_reviewed_shields.py /path/to/VSP-shields-v1-assets.zip
No remote writes, installs, database mutations, or automatic commits.
"""
import hashlib
import pathlib
import re
import struct
import sys
import zipfile

# Exact reviewed asset payload hashes and alpha bounds (512 x 512).
APPROVED = {
    "gold": ("ac70517981aaff7c03aa377868d866e42f17e99ebcbc84d97ff1168f29b0b861", (60, 32, 452, 480)),
    "platinum": ("e915159aaa1fb7cee1b39265524a1959e85de820f9a2853016bd0651b41ec840", (59, 32, 452, 480)),
    "diamond": ("efda135881970afacdf5c842be9bd0e330107fcc4b02a03f731f3b6b8f51a9af", (63, 32, 449, 480)),
    "elite": ("02a78146a79fee7709475fbb7c28d50997203e31e463a83b3ea0b35025b4b1a0", (64, 32, 448, 480)),
    "legendary": ("db6644aca7c87feb608231c04754de36e106fc4c528d923cf0c70220c451d60b", (62, 32, 450, 480)),
    "immortal": ("72a20484fce61ab13c22758812a50dd754aae3a58415edade060b90a20e7a8f0", (56, 32, 455, 480)),
}

def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    root = pathlib.Path(__file__).resolve().parent.parent
    renderer = root / "lib/shared/widgets/shields/vsp_shield_badge.dart"
    asset_dir = root / "assets/images/shields"
    source = renderer.read_text(encoding="utf-8")
    staged = {}
    with zipfile.ZipFile(sys.argv[1]) as pack:
        for tier, (expected_hash, bounds) in APPROVED.items():
            name = f"shield_{tier}.png"
            data = pack.read(name)
            if hashlib.sha256(data).hexdigest() != expected_hash:
                raise SystemExit(f"Unexpected asset: {name}")
            if (data[:8] != b"\x89PNG\r\n\x1a\n" or
                    struct.unpack(">II", data[16:24]) != (512, 512) or
                    data[25] != 6):
                raise SystemExit(f"Not a 512x512 RGBA PNG: {name}")
            pattern = rf"(TeamShieldTier\.{tier} => const Rect\.fromLTRB\()[^)]*(\))"
            source, count = re.subn(pattern, lambda match: match[1] + ", ".join(map(str, bounds)) + match[2], source)
            if count != 1:
                raise SystemExit(f"Missing or ambiguous geometry for {tier}")
            staged[asset_dir / name] = data
    # All six inputs and all six geometry updates have been validated before writing.
    for target, data in staged.items():
        target.write_bytes(data)
    renderer.write_text(source, encoding="utf-8")
    print("Six reviewed assets imported. Run shield_asset_contract_test.dart and shield_rendering_states_test.dart; inspect actual screenshots before merge.")

if __name__ == "__main__":
    main()
