# K35 · Clear the berth and the minimap

The [K32 review](../../K32/README.md) found a paused construction proposal over the crawler during transfer. With the proposal still pending, the player can now read the full bin, see the receipt and send the empty worker away. The orange Sundial marker and its pointer also clear the chart header when the camera turns.

| Match | C2 · 7a36d1766706 | C2 with the two HUD changes |
|---|---|---|
| Loaded at berth, 40 m | [Grid across the bin](../../K32/frames/04-berth.png) | [Transfer in progress](04-berth.png) |
| Same berth after payment | [Held label on the worker](../../K32/frames/04-receipt.png) | [Intake +100, share +100](04-receipt.png) |
| Reverse volley, 52 m | [Marker through Tab](../../K32/frames/fire-10-52.png) | [Separated](fire-10-52.png) |
| Reverse storm, 34 m | [Header overlap](../../K32/frames/fire-11-34.png) | [Separated](fire-11-34.png) |

**Scope.** On original Kharos IV a paused build proposal yields its field grid and label while its projected bounds overlap reserved hulls, bars or HUD space. It stays in Plans and on the minimap. Active review, redirect, approval requests, running countdowns and direct placement keep their own presentation. Sundial uses the same rectangle for its plate and click target. Its arrow tip sits six HUD units above the chart key in these desktop views.

**Recheck.** Godot 4.8 Compatibility on Apple M1 Max, seed 173, Kinetix, 192, Normal, two independent rivals. The isolated native copy used the C2 simulation with the HUD changes identified in [the checks and event trace](Checks.txt). At 1280 × 800 and 1×, focus (140, −21), yaw 0.37, step 3776 begins unloading and step 3872 credits 100 once. The empty berth plan remains available in the Plans control. The earlier excavation and full-return frames matched C2 byte for byte. The 1200 × 750 combat replay held ten shots at step three, with the selected tank and opposing rover at 934.8 and 324 HP. The first berth capture reported four retained objects and two resources at teardown. A clean-profile verbose repeat exited cleanly and reproduced both berth frames byte for byte.

Run `python3 .umpire/game.py test KharosHUD Plans Opening KharosPassage` for the four passing isolated checks. Repeat `res://tests/KharosHUDTest.tscn -- --capture` with a fresh HOME, a render device and the target resolution. The new assertion covers the objective arrow and header. It passed at 1200 × 750 and in [320 × 800](Marker-320x800.png), [390 × 844](Marker-390x844.png) and [844 × 390](Marker-844x390.png) native windows with Motion Off.

For matched berth plates, place [the stills driver](Plan.gd.txt), [scene](../../../baseline/K01/recipe/Plan.tscn.txt) and [frame index](../../../baseline/K01/stills/frame-index.json) in a disposable project root as Plan.gd, Plan.tscn and Marks.json. Set HOME and PLATES to separate fresh absolute directories and MODE to haul. Launch Godot there with `--resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --disable-vsync res://Plan.tscn`. For volleys use the [K32 fixture](../../K32/Capture.gd.txt) at 1200 × 750 with no user arguments. These targeted visual checks do not certify the combined export, live phone use, player comprehension or frame pacing.
