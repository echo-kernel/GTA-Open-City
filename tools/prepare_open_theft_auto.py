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

# Avoid a text-based loading sequence. Keep the native splash as brief as
# possible, and yield while the expensive facade batching runs so Android
# does not appear frozen at the final "Finishing..." stage.
world_script = root / "scripts" / "world.gd"
architecture_script = root / "scripts" / "architecture.gd"
world_text = world_script.read_text(encoding="utf-8")
architecture_text = architecture_script.read_text(encoding="utf-8")

# The architecture batch conversion used to build every MultiMesh in one
# uninterrupted loop. Split that work over frames to prevent a long UI stall.
old_finish = """func finish() -> void:
\tfor key in batches:
\t\tvar batch: Dictionary = batches[key]
\t\tvar mesh := BoxMesh.new()
\t\tmesh.size = Vector3.ONE
\t\tmesh.material = batch.material
\t\tvar mm := MultiMesh.new()
\t\tmm.transform_format = MultiMesh.TRANSFORM_3D
\t\tmm.instance_count = batch.transforms.size()
\t\tmm.mesh = mesh
\t\tfor i in mm.instance_count: mm.set_instance_transform(i, batch.transforms[i])
\t\tvar instance := MultiMeshInstance3D.new()
\t\tinstance.multimesh = mm
\t\tadd_child(instance)
\tbatches.clear()
"""
new_finish = """func finish() -> void:
\tvar processed := 0
\tfor key in batches:
\t\tvar batch: Dictionary = batches[key]
\t\tvar mesh := BoxMesh.new()
\t\tmesh.size = Vector3.ONE
\t\tmesh.material = batch.material
\t\tvar mm := MultiMesh.new()
\t\tmm.transform_format = MultiMesh.TRANSFORM_3D
\t\tmm.instance_count = batch.transforms.size()
\t\tmm.mesh = mesh
\t\tfor i in mm.instance_count: mm.set_instance_transform(i, batch.transforms[i])
\t\tvar instance := MultiMeshInstance3D.new()
\t\tinstance.multimesh = mm
\t\tadd_child(instance)
\t\tprocessed += 1
\t\tif processed % 12 == 0:
\t\t\tawait get_tree().process_frame
\tbatches.clear()
"""
if old_finish in architecture_text:
    architecture_text = architecture_text.replace(old_finish,new_finish,1)
elif "if processed % 12 == 0:" not in architecture_text:
    raise SystemExit("Expected Architecture.finish() implementation not found")
architecture_script.write_text(architecture_text,encoding="utf-8")

# World generation yields after each large construction phase, without
# painting a fake progress screen over the game.
if "signal generation_progress(message: String)" in world_text:
    world_text = world_text.replace("\nsignal generation_progress(message: String)\n","\n",1)
world_text = world_text.replace("\tarchitecture.finish()\n","\tawait architecture.finish()\n",1)
world_script.write_text(world_text,encoding="utf-8")

# Remove the prior custom loading overlay and its progress-label connection.
game_script = root / "scripts" / "game.gd"
game_text = game_script.read_text(encoding="utf-8")
overlay_start = game_text.find("\tvar loading_layer := CanvasLayer.new()\n")
if overlay_start >= 0:
    overlay_end = game_text.find("\t_setup_environment()\n",overlay_start)
    if overlay_end < 0:
        raise SystemExit("Could not locate end of loading overlay in _ready().")
    game_text = game_text[:overlay_start] + game_text[overlay_end:]
old_generation = """\tworld.generation_progress.connect(func(message: String) -> void:
\t\tloading_label.text = message
\t)
\tawait world.generate()
\tloading_layer.queue_free()
"""
if old_generation in game_text:
    game_text = game_text.replace(old_generation,"\tawait world.generate()\n",1)
elif "\tawait world.generate()\n" not in game_text:
    raise SystemExit("Expected world generation call not found.")
# Never force desktop exclusive fullscreen on Android.
game_text = game_text.replace(
    "\tDisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)\n",
    "\tif not OS.has_feature(\"mobile\"):\n\t\tDisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)\n",
    1,
)
game_script.write_text(game_text,encoding="utf-8")

print("Prepared Open Theft Auto with no custom loading overlay and frame-yielding facade batching.")
print("Prepared pinned Open Theft Auto for Android landscape and phased startup loading.")
