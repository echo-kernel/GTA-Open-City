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

# The original game builds the entire procedural city synchronously inside
# the first scene's _ready(). On Android this can leave the native Godot splash
# visible for a long time before the first frame. Yield between world phases
# and display a real in-game loading screen so the app visibly starts.
world_script = root / "scripts" / "world.gd"
game_script = root / "scripts" / "game.gd"
world_text = world_script.read_text(encoding="utf-8")
game_text = game_script.read_text(encoding="utf-8")

if "signal generation_progress(message: String)" not in world_text:
    world_text = world_text.replace(
        "extends Node3D\n",
        "extends Node3D\n\nsignal generation_progress(message: String)\n",
        1,
    )

phases = [
    ("_add_ground()", "Building terrain and coastline..."),
    ("_build_city()", "Building city streets and buildings..."),
    ("_place_lamps()", "Placing street lighting..."),
    ("_build_airport()", "Building airport and helipad..."),
    ("_build_beach()", "Building beaches and ocean..."),
    ("_build_presidential_residence()", "Building residential districts..."),
    ("_build_docks()", "Building waterfront..."),
    ("_build_space_facility()", "Building military and flight facilities..."),
    ("_build_moon()", "Preparing distant world areas..."),
    ("_build_space_vista()", "Preparing sky and atmosphere..."),
    ("_build_island()", "Building island district..."),
    ("_build_trading_floor()", "Preparing interiors..."),
    ("track.build()", "Building race circuit..."),
    ("_add_suburbs()", "Finishing suburbs..."),
    ("_add_outer_landscape()", "Finishing landscape..."),
    ("architecture.finish()", "Finishing building details..."),
    ("_build_window_multimesh()", "Optimizing building windows..."),
    ("_build_facade_frame_multimesh()", "Finishing city details..."),
]
for call, message in phases:
    old = "\t" + call + "\n"
    new = f'\tgeneration_progress.emit("{message}")\n\tawait RenderingServer.frame_post_draw\n' + old
    if old in world_text and f'generation_progress.emit("{message}")' not in world_text:
        world_text = world_text.replace(old, new, 1)
    elif old not in world_text:
        raise SystemExit(f"Expected world generation phase not found: {call}")

world_script.write_text(world_text, encoding="utf-8")

if "STARTING GAME WORLD" not in game_text:
    ready = "func _ready() -> void:\n\tDisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)\n"
    loading = """func _ready() -> void:
\tif not OS.has_feature("mobile"):
\t\tDisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
\tvar loading_layer := CanvasLayer.new()
\tloading_layer.layer = 100
\tvar loading_bg := ColorRect.new()
\tloading_bg.color = Color(0.025, 0.035, 0.05, 1.0)
\tloading_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tloading_layer.add_child(loading_bg)
\tvar loading_label := Label.new()
\tloading_label.text = "STARTING GAME WORLD"
\tloading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
\tloading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
\tloading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tloading_label.add_theme_font_size_override("font_size", 28)
\tloading_layer.add_child(loading_label)
\tadd_child(loading_layer)
\tawait RenderingServer.frame_post_draw
"""
    if ready not in game_text:
        raise SystemExit("Expected game _ready() header not found")
    game_text = game_text.replace(ready, loading, 1)
    old_call = "\tworld.generate()\n"
    new_call = """\tworld.generation_progress.connect(func(message: String) -> void:
\t\tloading_label.text = message
\t)
\tawait world.generate()
\tloading_layer.queue_free()
"""
    if old_call not in game_text:
        raise SystemExit("Expected world.generate() call not found")
    game_text = game_text.replace(old_call, new_call, 1)
    game_script.write_text(game_text, encoding="utf-8")

print("Prepared pinned Open Theft Auto for Android landscape and phased startup loading.")
