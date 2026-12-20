# K13 · Leave a build site, find the threatened crew and come back

The player can inspect one incident, cycle to the next without panning and use **Locate** when ready. During placement, **Site** brings the camera back to its saved focus, zoom and bearing. The current blueprint, speed, funds and unit selection survive both jumps.

## Matched native views

Both columns in each pair use original Kharos IV, seed 173, Kinetix, 192, Normal, two rivals. These are staged native Godot 4.8 Compatibility frames on an Apple M1 Max with audio muted and Motion Off. Open the full-size WebP files to compare. The reference is the private pre-HUD project copy with the same staged decisions. Concurrent work on other field systems means these are layout comparisons.

| Decision | 320 × 800 | 450 × 760 | 768 × 1024 | 1440 × 960 |
|---|---|---|---|---|
| Idle | [Before](320x800/Idle-before.webp) · [After](320x800/Idle.webp) | [Before](450x760/Idle-before.webp) · [After](450x760/Idle.webp) | [Before](768x1024/Idle-before.webp) · [After](768x1024/Idle.webp) | [Before](1440x960/Idle-before.webp) · [After](1440x960/Idle.webp) |
| Selection and cooldown | [Before](320x800/Selection-before.webp) · [After](320x800/Selection.webp) | [Before](450x760/Selection-before.webp) · [After](450x760/Selection.webp) | [Before](768x1024/Selection-before.webp) · [After](768x1024/Selection.webp) | [Before](1440x960/Selection-before.webp) · [After](1440x960/Selection.webp) |
| Five credits short | [Before](320x800/Shortage-before.webp) · [After](320x800/Shortage.webp) | [Before](450x760/Shortage-before.webp) · [After](450x760/Shortage.webp) | [Before](768x1024/Shortage-before.webp) · [After](768x1024/Shortage.webp) | [Before](1440x960/Shortage-before.webp) · [After](1440x960/Shortage.webp) |
| Tap occupied HQ | [Before](320x800/Placement-before.webp) · [After](320x800/Placement.webp) | [Before](450x760/Placement-before.webp) · [After](450x760/Placement.webp) | [Before](768x1024/Placement-before.webp) · [After](768x1024/Placement.webp) | [Before](1440x960/Placement-before.webp) · [After](1440x960/Placement.webp) |
| Two victims during preview | [Before](320x800/Raid-before.webp) · [After](320x800/Raid.webp) | [Before](450x760/Raid-before.webp) · [After](450x760/Raid.webp) | [Before](768x1024/Raid-before.webp) · [After](768x1024/Raid.webp) | [Before](1440x960/Raid-before.webp) · [After](1440x960/Raid.webp) |
| Locate in Build | [Before](320x800/BuildAlert-before.webp) · [After](320x800/BuildAlert.webp) | [Before](450x760/BuildAlert-before.webp) · [After](450x760/BuildAlert.webp) | [Before](768x1024/BuildAlert-before.webp) · [After](768x1024/BuildAlert.webp) | [Before](1440x960/BuildAlert-before.webp) · [After](1440x960/BuildAlert.webp) |
| Return after result | [Before](320x800/Result-before.webp) · [After](320x800/Result.webp) | [Before](450x760/Result-before.webp) · [After](450x760/Result.webp) | [Before](768x1024/Result-before.webp) · [After](768x1024/Result.webp) | [Before](1440x960/Result-before.webp) · [After](1440x960/Result.webp) |

[Leading crawler hit](320x800/Raid.webp) → [cycle to scout](320x800/Cycle.webp) → [locate scout, retain site](320x800/Located.webp). [Breach and other damage](450x760/Breach.webp) share the same warning slot. The small number counts the other incidents. It changes the displayed threat without moving the camera. The two shortcuts remain comma for damage and period for a breach.

## What changed

- Credits, net MW, personal haul, current share and chosen speed remain in view. Seismic danger takes the fourth number as heat rises. Raw inventory stays available on the refinery. Running wheel focus adds 0.20× beside the chosen rate. The pause control remains independent.
- Assisted play keeps Plans and Pause AI on the field. The opening queue moves out of the running view. Pausing or opening AEGIS reveals more detail. Suspended orders stop promising a countdown. Train retains its paid queue and refund controls. An offline plant says Offline.
- Direct commands keep their brass glyphs. Attack stays named during cooldown. Placement shows the live price and resulting margin. A refused tap anchors the ghost at the attempted tile so the reason stays visible before cancellation.
- Repeated hits refresh the same victim. The most injured surviving crew leads the initial damage list. A visible breach takes the first slot. The arrow shows the direction to the victim. The attacker's position never enters the report. Selection and orders are preserved.
- Build and Train leave the small map accessible. The selector has at least 48 display pixels reserved above the right edge of the strip. Its launcher is added separately by K19.

## Verification and limits

[Ten checks passed](Checks.txt) in a private copy. Run `python3 .umpire/game.py test Match Galaxy Squad Field Opening Arsenal Sentry FieldCommands CommandWheel KharosHUD`. For the additional rendered assertions run [KharosHUDTest](../../../../tests/KharosHUDTest.gd) in an isolated project with private HOME using `Godot --resolution 320x800 res://tests/KharosHUDTest.tscn -- --capture` at each size above. The scene uses real hit, refusal, queue and Locate handlers. It manually stages an enemy outside sight, a 100-unit delivery and a settled result. The layout captures hold the clock at the staged 4× choice.

All four native sizes passed the launcher reservation, map, tray and warning checks, retained 2,000 CR during rejection and returned to the original site with the same Vanguard. The independent 4× eight-sequence RaidLane fixture completed without invalid muzzle polygons after localizing the tiny Bastion flash triangles. Its temporary runner reported six leaked instances and three resources at shutdown. The production script checks above did not report that error.

The compact test sets the game's touch flags in a desktop window. It does not certify physical finger reach, system text magnification, screen readers, browser insets or human recognition. The separate [selector check](../K14/README.md) includes doubled type and inset bounds. On the smallest field the small resource captions remain a readability limit. Critical feedback is repeated in named buttons and the active preview. Live wheel input and pressure trials remain integration work.
