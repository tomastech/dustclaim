# K15 · Reading the ridge

[Watch both traversals](Crossing.mp4) · [Shelf under sandstorm](New-Storm-4.webp) and [baseline](Base-Storm-4.webp) · [Crossing under sandstorm](New-Storm-0.webp) and [baseline](Base-Storm-0.webp)

At 94 ore, the basalt route runs from a cool shelf past two striped mesas. The short return crosses windblown orange ground before the intake. The plateau suppresses seismic exposure. Its colour alone doesn't promise clearance for a building or protection from enemy fire.

| Seed 173 | 17 m | 34 m | 52 m | 86 m |
|---|---|---|---|---|
| Shelf | [Base](Base-4-0-17.webp) · [New](New-4-0-17.webp) | [Base](Base-4-0-34.webp) · [New](New-4-0-34.webp) | [Base](Base-4-0-52.webp) · [New](New-4-0-52.webp) | [Base](Base-4-0-86.webp) · [New](New-4-0-86.webp) |
| Shelf reverse | [Base](Base-4-1-17.webp) · [New](New-4-1-17.webp) | [Base](Base-4-1-34.webp) · [New](New-4-1-34.webp) | [Base](Base-4-1-52.webp) · [New](New-4-1-52.webp) | [Base](Base-4-1-86.webp) · [New](New-4-1-86.webp) |
| Crossing | [Base](Base-0-0-17.webp) · [New](New-0-0-17.webp) | [Base](Base-0-0-34.webp) · [New](New-0-0-34.webp) | [Base](Base-0-0-52.webp) · [New](New-0-0-52.webp) | [Base](Base-0-0-86.webp) · [New](New-0-0-86.webp) |
| Crossing reverse | [Base](Base-0-1-17.webp) · [New](New-0-1-17.webp) | [Base](Base-0-1-34.webp) · [New](New-0-1-34.webp) | [Base](Base-0-1-52.webp) · [New](New-0-1-52.webp) | [Base](Base-0-1-86.webp) · [New](New-0-1-86.webp) |

The camera starts on the working face, then follows the path home while reversing bearing. Two 180-frame pans, muted, 1200 × 750, 30 fps fixed-step Godot movie. The field is paused so the ore, crew, contact shadows and fog stay comparable. The storm plates use the same moment with the sandstorm set three seconds into the event. The test makes no claim about live browser speed.

[Regolith](../../../../scripts/world/Regolith.gdshader) uses the existing noise, history, wind and contact maps. Broad slip faces carry the wind direction. Fine ripples fade at lower pixel density. The shelf has cooler rock, a narrow worn margin and warmer drift. [Strata](../../../../scripts/world/Strata.gdshader) adds exposed crest, seam and joint shading to the existing cliff chunks. Both materials follow the original Kharos campaign gate when a cached map changes mode. Neither changes vertex positions, vein picking, pathfinding or sensors.

## Checks

All 18 matched native captures have identical draw counts before and after the surface change. The two routes, two bearings and both seeds use the same navigation and sight tests as [K08](../K08/README.md). Godot 4.8 Compatibility passed `python3 .umpire/game.py test Galaxy Biome Arsenal Planet PlanetEvents Survey Basin KharosHistory History`. For capture, copy [this driver](Light.gd.txt) into `tests/Light.gd` in an isolated project, duplicate BasinTest.tscn there as Light.tscn and point its first resource at Light.gd. Set PLATES to an empty absolute directory. Use a disposable HOME and run Godot with `--resolution 1200x750 --audio-driver Dummy --fixed-fps 30 --disable-vsync --write-movie /tmp/orbit.avi res://tests/Light.tscn -- --orbit`. Compare the first 18 plates to the originals at actual size.

Player recognition, final integrated field, phone hardware and Web frame times remain open.
