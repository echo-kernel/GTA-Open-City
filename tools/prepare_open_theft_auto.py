#!/usr/bin/env python3
"""Apply repository-owned mobile identity/settings to the pinned Open Theft Auto submodule."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "open_theft_auto")
project = root / "project.godot"
presets = root / "export_presets.cfg"
if not project.is_file() or not presets.is_file():
    raise SystemExit("Open Theft Auto submodule is missing or not initialized.")

text = project.read_text(encoding="utf-8")
text = re.sub(r'(?m)^config/name=.*$', 'config/name="GTA Open City"', text, count=1)
if "[display]" not in text:
    raise SystemExit("Expected [display] section not found in project.godot.")
if not re.search(r'(?m)^window/handheld/orientation=', text):
    text = text.replace("[display]\n", "[display]\nwindow/handheld/orientation=0\n", 1)
project.write_text(text, encoding="utf-8")

text = presets.read_text(encoding="utf-8")
text = text.replace('export_path="build/openTheftAuto.apk"', 'export_path="build/GTA-Open-City.apk"')
text = text.replace('package/unique_name="com.mehulkapadia.opentheftauto"', 'package/unique_name="com.echokernel.gtaopencity"')
text = text.replace('package/name="Open Theft Auto"', 'package/name="GTA Open City"')
presets.write_text(text, encoding="utf-8")
print("Prepared pinned Open Theft Auto project for GTA Open City Android landscape build.")
