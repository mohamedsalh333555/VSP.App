#!/usr/bin/env python3
"""Check Android manifest identity and globally unique provider authorities."""
import re
import sys
from pathlib import Path

package = sys.argv[1]
manifest = Path(sys.argv[2]).read_text()
assert re.fullmatch(r"app\.vsp\.sports\.designreview(?:\.r\d+\.a\d+)?", package), package
assert "android:sharedUserId" not in manifest, "Shared Android user ID would undermine isolation"
authorities = re.findall(r'android:authorities(?:\([^)]*\))?="([^"]+)"', manifest)
assert authorities, "Unable to verify merged manifest provider authorities"
for value in authorities:
    for authority in value.split(";"):
        assert authority == package or authority.startswith(package + "."), (
            "Provider authority is not package-scoped: " + authority
        )
print("Verified isolated package and provider authorities:", package, authorities)
