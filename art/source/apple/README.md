# Original apple foliage, 2026-11-30

One sheet generated with the built-in ImageGen tool, using only this project's
`assets/meadow/tree_a.png` as foliage style reference. No downloaded art and no
third-party generation service. `clusters-magenta.png` is the unmodified source;
`before.png` preserves the user's previous uncommitted standalone apple.

Prompt: see `prompt.txt`. The sheet has single/double/triple fruit clusters in
left sun and shade, plus a ground apple. The extraction script removes magenta
before premultiplied-alpha Lanczos reduction, despills the blue-purple key and
adds transparent margins. Game assets live at `assets/decor/apple/`.

Rebuild from the project root:

    python tools/build_apple_assets.py
    python tools/build_shadow_assets.py

Runtime selects cluster count by item ID and light/shade by opaque crown colour.
It samples flipped/scaled host coordinates, never mirrors the apple's light,
uses ±8 degrees / 0.92–1.05 variation, and sorts just after the host's root.
No map fields or collision definitions changed.

Validation:

    C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tests/verify.gd
    C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . -s tests/verify_fruit.gd
    C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1920x1080 -s tests/capture_fruit_style.gd
    python tools/compare_fruit_capture.py

The capture is a reproducible temporary World scene, not a saved replacement
map. It reconstructs the supplied art trial's layout at 1x, with all apples,
foliage, shadows and player rendered through the real game code. Since the
original art-trial scene was not present in the repository, its ground bands
are recreated, so their contours differ from the supplied screenshot. The
production terrain shader, map files, buildings and sea are untouched.

`trial/` reuses the user's existing `house_cabin.png` and `trial_items.png` art
for the capture's unchanged cabin/sea-prop context. These are reference crops,
not additional generated sheets, and are not referenced by production code.
The extraction helper `tools/build_fruit_trial_reference.py` rebuilds them
from the provided stage directory if needed.

Visual limitation: at 1x the short stems are intentionally subdued; in deep
shade, three apples form a dense accent. At 300%, a little painted softness
remains, but the magenta fringe and procedural geometric leaves are gone.
