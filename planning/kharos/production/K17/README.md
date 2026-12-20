# K17 · Weight on the tracks

[Approach before](before-0024.jpg) · [Approach after](after-0024.jpg) · [Pickup before](before-0197.jpg) · [Pickup after](after-0197.jpg)

A Kestrel, Bastion and two crawlers accelerate together. The near crawler carries 100. Watch their noses at the hard stop at 1.13 s and their first turn at 2 s. The second shot at 6.4 s shows a damaged Vanguard picked up by a SkyCrane, crossing the paired mesas and settling on the refinery approach. The early lift previously jumped the height of the ridge in one frame.

| Matched playback | Existing rigs | With suspension |
| --- | --- | --- |
| Side, 34° | [Before](motion/before-side.mp4) | [After](motion/after-side.mp4) |
| Overhead, 77° | [Before](motion/before-high.mp4) | [After](motion/after-high.mp4) |
| Opposite bearing, play pitch 42° | [Before](motion/before-reverse.mp4) | [After](motion/after-reverse.mp4) |
| Side at 4× | [Before](motion/before-fast.mp4) | [After](motion/after-fast.mp4) |
| Side with Motion Off | [Before](motion/before-off.mp4) | [After](motion/after-off.mp4) |

These are staged native Godot 4.8 Compatibility recordings from an isolated copy using the [K08 basin](../K08/README.md), seed 173, Kinetix, 192, Normal, two rivals. The camera changes bearing for flight to keep both ends on screen. Ground span is 34 m, flight 42 m. The [fixture](../../../../tests/KharosTravelTest.gd) uses real travel, steering, ground marks and lift, with other activity held between samples. A staged 100-unit load makes the pair comparable. The HUD is hidden. All clips are silent 1200 × 750 at 30 fps. At 4× each displayed frame groups four 1/30 s steps. At 1× it shows one step. The footage predates K22 crawler integration.

## Contact and control

[UnitBase](../../../../scripts/world/UnitBase.gd) fits a support plane to four track contacts. It integrates the actual displacement and rise into wheel travel, and uses the change of speed, current heading change, upcoming bend and cargo fraction for a damped pitch, lean and vertical compression. Heavy equipment settles more slowly. The merged rig shares a small compression along its local vertical axis. This approximates tread compression without separate suspension geometry. The [renderer](../../../../scripts/world/UnitRenderer.gd) uses projected size to reduce motion and emits dust at the rear axle from measured speed. It refits a visible shot to the same contact after the pose. It never advances its timer or fires it again.

The lift eases up over 0.62 s and lowers on the final 3.8 m of a clear approach. The cached summit edge takes precedence. If a new obstacle blocks the destination, the existing reachable-ground release takes over. The pilot and passenger simulation positions remain separated by 2.7 m vertically while attached. Motion Off retains the previous immediate transfer. The code targets original Kharos campaign only. Neither simulation speed nor heading rules changed.

| Measurement | Before | After |
| --- | ---: | ---: |
| Mean absolute vertical gap at four track samples, 1× | 7.61 cm | 3.29 cm |
| Same at 4× | 7.62 cm | 3.43 cm |
| Largest displayed change in passenger height, 1× | 6.57 m | 0.535 m |
| Same at 4× | 6.57 m | 2.11 m |

A rigid track across an uneven lip still leaves small gaps. The worst 1× corner was 4.0 cm below or 10.3 cm above the sampled terrain. At 4× it was 4.1 cm below or 10.6 cm above. The probe checks four local contact points, not every rendered triangle. All ten runs recorded the same hash 627315004 for 4,212 floats covering travel, heading, speed, passenger HP and aircraft altitude. The fixture checks contact, load pitch, braking, freeze, relocation, selection at flight height, absence of airborne tracks, clearance at indexed summits and moving gun alignment above 0.999.

## Recheck

Run `python3 .umpire/game.py test KharosTravel KharosClock Basin Fire Impact Render Field` in a disposable copy. All seven passed. The two standard BattleBench controls passed `python3 .umpire/game.py spacing` and `python3 .umpire/game.py spacing --fast`. Zero of 360 frames below 2 m in each run, closest 2.0 m at frame one. The final nearest pairs were 3.159 m at 1× and 3.573 m at 4×. The shared encounter is a regression control. The Kharos-specific exercise is the basin fixture.

Use a separate empty HOME for each invocation of `godot --path . --resolution 1200x750 --audio-driver Dummy --fixed-fps 30 --disable-vsync res://tests/KharosTravelTest.tscn -- --capture` with optional `--high`, `--reverse`, `--fast` or `--off`. Encode the numbered JPEGs from `user://` at 30 fps. The baseline uses the preceding UnitBase and UnitRenderer and omits the new motion assertions. Live web performance, physical devices, irregular routes beyond these samples and human readability remain unverified.

