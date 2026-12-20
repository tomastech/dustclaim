# K21 · The first powered stroke

[Watch a 20-second build at 4×](Commission.mp4) · [Check the grid at 52 m](Tactical-0.webp)

On original campaign Kharos IV a refinery opens its hatch, lights both stacks and puts one crawler on the ground at commissioning. At 99% the gate is still shut and the dark stacks have no output. A completed turret with a raised brass switch and dark lamps needs power. The adjacent refinery continues converting ore during a shortage.

## Watch the site

| Stage | Before | Kharos | Turn 180° |
|---|---|---|---|
| Bare shelf and survey | [Paid deck](BeforeSurvey-0.webp) | [Bare](Bare-0.webp) · [Brass marks](Survey-0.webp) | |
| Feet and housing | | [10%](Build10-0.webp) · [40%](Build40-0.webp) | |
| Intake at 53% | [Original](BeforeBuild53-0.webp) | [Intake](Build53-0.webp) · [Reload](Load53-0.webp) | [Reverse](Build53-1.webp) |
| Twin stacks | [Original](BeforeBuild82-0.webp) | [82%](Build82-0.webp) · [99%](Build99-0.webp) | [Reverse](Build82-1.webp) |
| Commissioned | [Original](BeforeBuild100-0.webp) · [Reverse](BeforeBuild100-1.webp) | [Operating](Build100-0.webp) · [Reload](Load100-0.webp) | [Reverse](Build100-1.webp) |
| Power shortfall at −5 MW | | [Open switch](Offline-0.webp) · [Tap still building](Waiting-0.webp) | [Reverse](Offline-1.webp) |
| Tap online at +145 MW | | [Switch seated](Operating-0.webp) | [Reverse](Operating-1.webp) |
| 40% health | | [Soot and dim lamps](Damage-0.webp) | [Reverse](Damage-1.webp) |
| Repaired for 180 CR | | [Clean housing](Repair-0.webp) | [Reverse](Repair-1.webp) |
| Loss and reuse | | [Scorched slab](Wreck-0.webp) · [Second housing](Rebuild-0.webp) | [Reverse](Wreck-1.webp) |

The paid slab carries inset marks. Along the ground the existing worksite mask grades the shoulder as the build advances. Local slope changes the apparent height and colour of displaced soil. The +Z apron leaves an opening in the striped edge. This is surface shading. Basalt elevation, navigation, picking and the saved footprint stay fixed.

[Foundry](../../../../assets/models/kharos/Foundry.gd) shares a shell, moving assembly and four rigid lifts by design and livery. A local material controls heat, soot and lamp output per site. The K10 model keeps its intake hinge and discharge socket. `model.intake(phase)` closes at 0.5 and reopens at 1. `model.discharge_socket()` returns world coordinates. The mill entrance faces +Z. [K23](../../Tasks.md#k23) owns the handoff from the crawler.

Grit leaves the installed upper sockets when each lift seats. The stack vents and powered strips pulse for 0.85 simulation seconds at commissioning. The tap rotor takes 2.04 seconds per turn. Pausing holds the action. Motion Off seats the modules directly, keeps the gate and lamp states legible and suppresses lift travel, the rotor, pulse and plumes. Restoring a completed site never restarts its pulse.

## Verify the handoff

The [native fixture](../../../../tests/KharosPlantTest.gd) uses Kinetix, seed 173, 192, Normal, two rivals, AEGIS suspended. Camera bearings differ by π. The original and revised stills use 1200 × 750 with Motion Off. The orthographic view spans 17 m at the site, 34 m over the grid and 52 m in the tactical view.

* Native PNG pairs matched byte for byte before WebP encoding at 10%, 40%, 53%, 82%, 99% and 100% in both directions. Each capture refreshes sight first, including the newly arrived crawler. The state comparison checks visible mesh transforms and bounds, health, time to the nearest microsecond, power, credits and unit count.
* A two-ore probe stayed at 1,220 CR through the penultimate simulation step, credited 1,223 CR on the commissioning step, held during pause and credited 1,226 CR on the next step after reload. Only one crawler arrived. Upper socket contact, commissioning and decay passed at 1× and 4×.
* The recovery probe starts with 2,000 CR. Cancellation spends zero. The first mill costs 780 CR including the pad. Repair costs 180 CR once. A paved turret costs 430 CR and a paved tap 480 CR. The fixture supplies 1,000 raw ore for the production test. At both −5 and +145 MW the mill converts 30 units in one second. Replacing the lost tap and refinery on their existing slabs costs 300 and 600 CR. The final balance is 2,230 CR after 3,000 CR of sales.
* Godot 4.8 Compatibility passed `python3 .umpire/game.py test History Industry Field Opening Economy KharosHistory KharosPlacement KharosPlant Arsenal`. The nine checks passed again with the prepared machine bank, along with `res://tests/models/KharosModels.tscn`. Native images and the movie use runtime generation before the bank was added.

In a disposable copy with a private HOME run `godot --path . --rendering-method gl_compatibility --resolution 1200x750 --audio-driver Dummy res://tests/KharosPlantTest.tscn --fixed-fps 60 -- --capture` for the PNG pairs in `user://`. To record the build, replace the final options with `--fixed-fps 30 --disable-vsync --write-movie /tmp/Commission.avi -- --film`. The 1280 × 800 clip is a muted native recording of 161 fixed steps on Apple M1 Max. It does not measure live frame time. Browser pacing, phone hardware, audio mix and uncoached recognition remain unverified in this pass.
