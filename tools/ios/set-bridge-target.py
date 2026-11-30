"""Align Godot's generated framework metadata with the configured linker target before signing."""

import os
import plistlib
import sys
from pathlib import Path

plugins = Path(sys.argv[1])
for flag, bundle in (
    ("IOS_ICLOUD", "numblop_cloud/NumblopCloud.framework"),
    ("IOS_GAME_CENTER", "numblop_gamekit/NumblopGameKit.framework"),
):
    if os.environ.get(flag) == "true":
        path = plugins / bundle / "Info.plist"
        data = plistlib.loads(path.read_bytes())
        data["MinimumOSVersion"] = os.environ["IOS_MIN_VERSION"]
        path.write_bytes(plistlib.dumps(data))
