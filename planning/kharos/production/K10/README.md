# K10 · Built for the crossing

[Open the lineup](Lineup.html) · [Grayscale proof](Lineup.png) · [Turn the camera around all five rigs](motion/Orbit.mp4)

The question at play height is which end does the work. Look for an open bin and a low toothed blade on the hauler. The Vanguard has two short barrels, the Bastion one long squared muzzle and a much wider stance. The refinery keeps its bright rectangular mouth between two capped stacks. A six-vane fan occupies the centre of the power plant.

These are original Kharos IV rigs rendered in the [isolated Godot scene](../../../../tests/models/KharosModels.tscn) on a flat sand-coloured stand. The field still uses its existing meshes. The 24 [native frames](frames) use 1440 × 960, an orthographic camera at −42°, opposite bearings, 17 / 34 / 86 m vertical spans and field sun settings. The viewer starts in grayscale. Switch to colour, then 19% HP, reduced geometry or rival trim in place. At 86 m the silhouette and bin carry more information than the teeth or hub details. The scoop is occluded from the rear, so keep the load in view from above.

## What moves

Muted 30 fps clips show [1×](motion/Pose-1-1.mp4), [4×](motion/Pose-4-1.mp4) and Motion Off at [1×](motion/Pose-1-0.mp4) and [4×](motion/Pose-4-0.mp4). The fixed view is 34 m from the opposite bearing. Times below are seconds at 1×. The [six field references](../../baseline/K03/Sheet.html) show the current game. This staged sequence tests the new pieces separately, ahead of the matched in-field replay.

| Field scene | Rig proof | Still to check in the field |
| --- | --- | --- |
| 01 Landfall | [0°](frames/Active-0-34.png) and [180°](frames/Active-1-34.png) compare roof and working end | Ridge contrast, approach and selection |
| 02 First pad | At 0.8 the stacks and rotor light, then the fan turns | Placement, construction, true power transition |
| 03 Bite | The scoop dips every 0.8 s. Five crystal stages fill from 1 to 4 | Tool contact on a slope and real cargo timing |
| 04 Return | The bin clears at 5. The lid closes and reopens over 0.8 s | Dock approach, exact transfer event and one receipt |
| 05 Contact | The Vanguard kicks at 6.8 and the Bastion at 7.6. Soot appears at 8 | Combat contact, victim reaction, fog and crowded fire |
| 06 Recovery | Compare [19% HP](frames/Worn-1-34.png) to the clean panels at 10.5 | Repair curve and persistent ground marks |

Motion Off suppresses the cyclic motion. Load, worn panels, power state and a closed hatch during transfer still register. The orbit exposed an early lid angle that exceeded the stacks. Limiting travel to 40° restored the 5.69 m envelope.

## Mesh measurements

[Godot checks](../../../../tests/models/KharosModels.gd) count triangles after merging and measure rest bounds including mounts. Each rig has one shell and one working part with one surface each. Draws here are the opaque pass budget at either detail level. Shadows, later batching and actual frame cost need renderer measurements.

| Key | Width × depth × height in m | Full / budget | Reduced | Material instances | Colour draws |
| --- | --- | --- | --- | --- | --- |
| SilicaRefinery | 5.60 × 5.60 × 5.69 | 980 / 2200 | 596 | 1 | 2 |
| GeothermalTap | 5.60 × 5.60 × 5.72 | 1008 / 1400 | 580 | 1 | 2 |
| CrawlerHarvester | 3.24 × 4.00 × 2.24 | 951 / 1150 | 387 | 1 | 2 |
| VanguardRover | 3.21 × 4.65 × 2.36 | 1080 / 1400 | 440 | 1 | 2 |
| BastionTank | 4.19 × 6.14 × 2.74 | 1172 / 1440 | 396 | 1 | 2 |

## Mounts and material handoff

Instantiate [Foundry.gd](../../../../assets/models/kharos/Foundry.gd) with `model_name`, `team` and `simplified` set before entering the tree. Call `pose(phase, health, load_fraction, motion, turns, powered)`. Phase, health and load run from 0 to 1. Turns are left and right wheel revolutions. The fixture supplies the clock. The root and navigation footprint stay fixed. All models expose a root `Hit` marker. Coordinates are local metres, +Y up, vehicle nose −Z.

| Model | Moving joint and centre | Socket | Travel in the study |
| --- | --- | --- | --- |
| Refinery | Gate (0, 4.12, −0.5) | Discharge (0, 3.97, 0.61) | −40° to 0° about X and back |
| Tap | Rotor (0, 4.4, 0) | Discharge (0, 4.9, 0) | One turn about Y in 2.04 s |
| Crawler | Scoop (0, 0.58, −1.53) | Bite (0, −0.46, −0.46) on scoop, Discharge (0, 1.58, 1.91) on body | −12° bite about X |
| Vanguard | TurretHead (0, 1.76, 0.06) | Port / Starboard at (±0.39, 0, −2.385) on head | 0.18 m return along barrel axis over 0.22 s |
| Bastion | TurretHead (0, 2.1, 0.15) | Discharge (0, 0, −3.715) on head | 0.44 m over 0.42 s |

The guns use the existing `fire_at` and `muzzle` convention. Both sides track an elevated target with a dot product above 0.999 in the test. Service hatches measure 0.58 × 0.66 m. The 0.64 m light and 0.82 m heavy tread belts meet Y = 0. Axle radius and half-track come from `DRIVES` at 0.50 / 1.23 m, 0.41 / 1.21 m and 0.41 / 1.57 m for crawler, rover and heavy.

[Enamel](../../../../assets/models/kharos/Enamel.gdshader) uses the project palette. Dark tread is rough at 0.98, steel at 0.55 with metallic 0.33, paint and bevelled ivory insulation at 0.81 and sharp crystals at 0.32. The hot strips dim with health and power. Vertex alpha carries varying soot susceptibility centred on Hit with lighter wear on faction stripes. Positive UV2.x stores axle Y with Z in UV2.y. Negative UV2.x identifies staged mineral with index in UV2.y. Reduced meshes keep the mounts and remove individual hubs and grille detail. Per-rig uniforms here will need per-instance channels for live batching.

## Verification

Godot 4.8 Compatibility, Apple M1 Max, disposable project and isolated HOME. After import run `godot --headless --path . res://tests/models/KharosModels.tscn`. The assertions passed for full and reduced meshes, counts, pivot motion, independent wear, static poses and gun sockets. For stills and motion run `godot --path . --resolution 1440x960 --audio-driver Dummy --fixed-fps 30 --disable-vsync res://tests/models/KharosModels.tscn -- --capture` and repeat in another isolated HOME with `--orbit` after `--capture`. Frames are written to `user://`. The clips encode the fixed steps in order at 30 fps. Chrome decoded all 24 originals and the viewer fit a 320 px viewport with panning inside each plate.

Human recognition, hardware phone, in-game silhouettes, web frame pacing and final approval are pending.

