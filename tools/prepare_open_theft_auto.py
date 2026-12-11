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

# Start the scene as soon as its player/camera are ready, then generate
# the city over subsequent frames with no progress overlay. This prevents
# the native splash from covering the entire procedural build.
world_script = root / "scripts" / "world.gd"
architecture_script = root / "scripts" / "architecture.gd"
game_script = root / "scripts" / "game.gd"
world_text = world_script.read_text(encoding="utf-8")
architecture_text = architecture_script.read_text(encoding="utf-8")
game_text = game_script.read_text(encoding="utf-8")

if "signal generation_finished" not in world_text:
    world_text = world_text.replace(
        "extends Node3D\n",
        "extends Node3D\n\nsignal generation_finished\nvar generation_complete := false\n",
        1,
    )

# The 13x13 downtown grid is itself a sizeable synchronous loop. Yield
# every two block rows so the first visible scene remains responsive while
# the city is populated around the camera.
city_marker = """\t\t\t\t\t_add_villa(cx, cz)

\tfor i in 44:
"""
city_replacement = """\t\t\t\t\t_add_villa(cx, cz)
\t\tif bx % 2 == 1:
\t\t\tawait get_tree().process_frame

\tfor i in 44:
"""
if city_marker in world_text:
    world_text = world_text.replace(city_marker,city_replacement,1)
elif "if bx % 2 == 1:" not in world_text:
    raise SystemExit("Could not find the end of the downtown block-generation loop")
world_text = world_text.replace("\t_build_city()\n","\tawait _build_city()\n",1)

# Yield after the major world sections. The first yield is after the ground,
# allowing game.gd to finish creating its player and camera and render a real
# scene instead of leaving the Godot splash over the whole build.
phase_calls = [
    "_add_ground()",
    "_build_city()",
    "_place_lamps()",
    "_build_airport()",
    "_build_beach()",
    "_build_presidential_residence()",
    "_build_docks()",
    "_build_space_facility()",
    "_build_moon()",
    "_build_space_vista()",
    "_build_island()",
    "_build_trading_floor()",
    "track.build()",
    "_add_suburbs()",
    "_add_outer_landscape()",
]
for call in phase_calls:
    old = "\t" + call + "\n"
    new = old + "\tawait get_tree().process_frame\n"
    if old in world_text and new not in world_text:
        world_text = world_text.replace(old,new,1)

# Make the final facade batching yield periodically. This was the point where
# the previous build appeared stuck at "Finishing...".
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
\t\tif processed % 8 == 0:
\t\t\tawait get_tree().process_frame
\tbatches.clear()
"""
if old_finish in architecture_text:
    architecture_text = architecture_text.replace(old_finish,new_finish,1)
elif "if processed % 8 == 0:" not in architecture_text:
    raise SystemExit("Architecture.finish() source did not match expected implementation")

world_text = world_text.replace("\tarchitecture.finish()\n","\tawait architecture.finish()\n",1)
world_text = world_text.replace(
    "\t_refresh_forbes_banners()\n",
    "\t_refresh_forbes_banners()\n\tgeneration_complete = true\n\tgeneration_finished.emit()\n",
    1,
)
world_script.write_text(world_text,encoding="utf-8")
architecture_script.write_text(architecture_text,encoding="utf-8")

# Kick off generation without blocking the rest of _ready(). Once the player,
# camera, HUD and controls exist, _ready waits on a completion signal. There
# is no custom text loading screen; the real scene can render during the build.
if "world.generate()\n" not in game_text:
    raise SystemExit("Could not find original world.generate() call")
# Hide the title menu during construction; automatically enter gameplay as
# soon as the city is ready, so no premature tap can start an incomplete world.
hud_add = "\tadd_child(hud)\n"
if hud_add in game_text and "\thud.visible = false\n" not in game_text:
    game_text = game_text.replace(hud_add, hud_add + "\thud.visible = false\n", 1)
if "await world.generation_finished" not in game_text:
    tail = "\tInput.mouse_mode = Input.MOUSE_MODE_VISIBLE\n"
    if tail not in game_text:
        raise SystemExit("Could not find end of game _ready()")
    game_text = game_text.replace(
        tail,
        tail + "\tif not world.generation_complete:\n\t\tawait world.generation_finished\n\thud.visible = true\n\t_on_start()\n",
        1,
    )
game_script.write_text(game_text,encoding="utf-8")

print("Prepared direct scene startup with frame-yielded city generation and batched facade finishing.")
print("Prepared pinned Open Theft Auto for Android landscape and phased startup loading.")
