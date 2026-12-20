# K28 · Keep the target under the cursor

[Watch the orbit and five pinch gestures](Orbit.mp4) · [Measured wheel drift](Zoom.csv) · [Camera test](../../../../tests/KharosLensTest.gd)

**Point at the worker’s route, then roll the mouse wheel.** On original Kharos IV the ground point now stays under the cursor. In the native 1440 × 960 controls the same scroll displaced it 18.03 pixels before and less than 0.001 pixel after. The 17 m case moved 9.01 pixels before because the camera stops at 16 m.

The wheel and pinch use the same terrain intersection. An intentional mouse zoom over the field releases follow. A keyboard or button zoom keeps its centre. Existing world limits still constrain the camera at the map edge. The command wheel keeps its input and pan gate.

## Read the storm

Wind moves the banks along the same projected direction as vehicle wakes. Ground dust sits at 0.55 m and the paler upper band at 8 m. The two bands move at different rates as the camera turns, leaving more contrast through the order line and cargo bar. The far edge catches a warmer veil. As the view widens, alternate streaks fade before the remaining lattice thins. These layers use camera and wind coordinates without sampling hidden terrain. The existing mesa silhouette still covers only occluded parts of a selected friendly hull.

The forecast and active weather remain distinct. The approach starts 1.8 s ahead of the storm, with ordinary travel and extraction. At onset the existing alert reports travel −30% and extraction −25%. Pausing stops movement. Motion Off fixes the storm texture while preserving forecast, timing and rules. No camera shake or automatic orbit was added to play. The recording steers the camera explicitly.

## Matched native controls

Seed 173, rear route, 100 ore on the returning crawler, Move pending. These ten pairs use 5.5 seconds of active sandstorm, Motion Off and a staged danger message for a consistent HUD. The attacker is not part of this visual control. See [K18](../K18/README.md) for actual fire.

| Camera size | 0.37 radians | Reverse |
|---|---|---|
| 17 m | [Before](Before-0-17.webp) · [After](After-0-17.webp) | [Before](Before-1-17.webp) · [After](After-1-17.webp) |
| 34 m | [Before](Before-0-34.webp) · [After](After-0-34.webp) | [Before](Before-1-34.webp) · [After](After-1-34.webp) |
| 52 m | [Before](Before-0-52.webp) · [After](After-0-52.webp) | [Before](Before-1-52.webp) · [After](After-1-52.webp) |
| 86 m | [Before](Before-0-86.webp) · [After](After-0-86.webp) | [Before](Before-1-86.webp) · [After](After-1-86.webp) |
| 144 m | [Before](Before-0-144.webp) · [After](After-0-144.webp) | [Before](Before-1-144.webp) · [After](After-1-144.webp) |

## Checks

- KharosLens ran both routes on 173 and 951060807. Across 40 mouse and pinch pairs the largest screen errors were 0.00053 and 0.00046 logical pixels. Across 2,880 slow-orbit picks, the largest ground error was 0.00013 m. Navigation, charted area, live seam visibility, selection, pending Move and pinned placement survived. Both finger-release orders passed.
- Native Godot 4.8 graphics checks passed 18 weather variants with motion on, motion off and pause, plus the full, partial, reverse and unselected mesa controls. The partial control recovered 336 silhouette pixels beside 2,229 visible hull pixels. Clear and unselected views each had zero silhouette pixels.
- The isolated command `python3 .umpire/game.py test KharosLens Galaxy Biome Arsenal Planet PlanetEvents Survey Basin KharosClock FieldCommands CommandWheel` passed. The graphical tests used `PlanetEventsTest.tscn -- --weather` and `-- --mesa`. The two still-capture runs reported two resources retained on exit. The separate graphical weather and mesa checks shut down cleanly.
- The 1280 × 800 native movie runs at 60 fps. From 15 seconds it replays a rapid pinch and twist starting at each of the five zooms. These are native simulation captures. Browser frame pacing, cutout handling and physical touch remain separate checks.
