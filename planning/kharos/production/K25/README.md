# K25 · Who took the hit?

[Muted shuffled take](current.mp4) · [Before on the same field](former.mp4) · [Opposite bearing at 4×](fast.mp4) · [Motion Off at 52 m](still.mp4)

Watch the nine short takes before reading the order. The small double strokes mark a successful player strike. Coral corners mean a hit on our crew, with an extra stroke below 30% health. The edge mark points toward the affected unit or building. The gold bearing appears only for a known shooter. A broken X is a confirmed loss.

| Matched moment | Before | Now | 4× reverse | Motion Off |
| --- | --- | --- | --- | --- |
| Vanguard receives 64.8 damage | [Before](frames/former-Return.jpg) | [After](frames/current-Return.jpg) | [Fast](frames/fast-Return.jpg) | [Static](frames/still-Return.jpg) |
| Kestrel deals 16 | [Before](frames/former-Graze.jpg) | [After](frames/current-Graze.jpg) | [Fast](frames/fast-Graze.jpg) | [Static](frames/still-Graze.jpg) |
| Bastion lost | [Before](frames/former-Lost.jpg) | [After](frames/current-Lost.jpg) | [Fast](frames/fast-Lost.jpg) | [Static](frames/still-Lost.jpg) |

The order is incoming damage, [basalt](frames/Rock.jpg), [Bastion collapse](frames/collapse.jpg) and [hollow](frames/hollow.jpg), light outgoing contact, unpaired shot, [SkyCrane](frames/Air.jpg), [sand](frames/Sand.jpg), [refinery](frames/Plant.jpg) and [silica](frames/Vein.jpg). Each 1× take lasts 2.3 s including 16 frames before discharge. Each 4× take lasts 35 frames including seven before discharge. The paired 34 m views are 0.19 radians and the reverse adds π.

## What changes in play

A blow now compresses the struck track first. The moving rig returns to its normal ride without moving the unit or camera. [Vehicle shading](../../../../scripts/world/Vehicle.gdshader) briefly warms the exposed panel. [UnitRenderer](../../../../scripts/world/UnitRenderer.gd) sends thin shards off the struck side, lifts grit on loose ground and emits smoke from a finished K10 structure’s Hit marker. A hidden shooter produces a vertical dip with no directional heat, bearing or directed debris. Aircraft shed metal at altitude. Ground effects wait for touchdown. The spent hull of a heavy or a Vanguard rolls under its ejected turret, then sinks into the lasting scar.

The original 96-piece cap covers recognisable fragments, slumping bodies, loose debris and up to 36 new splinters. One extra tinted batch handles those splinters. At most 36 additional puffs reuse the wake material. Projected size thins both. Motion Off retains the health, confirmation, danger, loss and terrain cues and has zero new fragments, tilt or panel heat. The first mint ticks landed on the rover paint. Moving them to the outer corners made both sides visible at the recorded zooms.

[K24](../K24/README.md) still owns discharge timing. A witnessed paired hit now carries `confirmed` for player fire. Unpaired, hidden and restored hits default to false. No target, cooldown, damage, path, camera shake or save-format change.

## Recheck

[The fixture](../../../../tests/KharosStrikeTest.gd) uses native Godot 4.8 Compatibility, Apple M1 Max, 1200 × 750, Kharos IV 173, Kinetix 192 Normal, two rivals, AEGIS suspended and open conflict. It stages the combatants, HP, aim and discharge, then advances the real field. The bare surface impacts and deliberate unpaired trace are injected controls. They demonstrate rendering without introducing a miss rule or a new way to aim at the terrain. The incoming Vanguard went from 208 to 143.2 HP. The aircraft went from 400 to 335.2 without altering the ground. The refinery went from 332 to 116.

At both speeds 500 hits on one point, one wreck and 84 tightly grouped hits left five scar entries. The 64-reaction limit preserved the wreck. The fragment batch peaked at 36, culled to zero on a paused pan, returned to 36 and dropped to zero at 144 m. Full relief bytes and saved marks matched after settling and reload, including the 19.67 cm hollow. Hidden ground produced no reaction. The hidden incoming test produced no direction. The fixture checks the static unit coordinates, recovery and fixed camera.

`python3 .umpire/game.py test Sentry Fire Impact Field Combat KharosBattery KharosStrike KharosHistory KharosTravel KharosMine` and `python3 .umpire/game.py sentry` passed in isolation. For numbered JPEGs use a fresh HOME and `godot --path . --resolution 1200x750 --audio-driver Dummy --fixed-fps 30 --disable-vsync res://tests/KharosStrikeTest.tscn -- --film`. Repeat with `--fast --reverse` and `--off --wide`. Encode at 30 fps. The control uses the same scene without K25 or its new assertions. The four silent clips contain 621, 621, 315 and 621 frames. The browser check covers Sentry controls. Hardware, combined battle performance and blind human recognition remain unverified.
