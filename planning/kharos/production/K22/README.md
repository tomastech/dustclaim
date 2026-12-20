# K22 · The last bite

[Before](frames/before.jpg) · [After](frames/after.jpg) · [Tooth contact](frames/contact.jpg) · [Play distance](frames/play.png) · [Motion Off](frames/static.png)

Watch the bucket press into the green face and the chips carry over the cab. The last nub remains a harvest target until the return starts. The turning tracks and the fan of waste rock remain on the empty cut.

| Camera | Previous rig | K10 crawler working in the field |
| --- | --- | --- |
| 34 m play distance | [Before](motion/before-wide.mp4) | [After](motion/after-wide.mp4) |
| 17 m tool view | [Before](motion/before-side.mp4) | [After](motion/after-side.mp4) |
| Opposite bearing | [Before](motion/before-reverse.mp4) | [After](motion/after-reverse.mp4) |
| 4× | [Before](motion/before-fast.mp4) | [After](motion/after-fast.mp4) |
| Motion Off | [Before](motion/before-off.mp4) | [After](motion/after-off.mp4) |
| Rail profile | | [After](motion/after-profile.mp4) |

These staged sequences use native Godot 4.8 Compatibility, Apple M1 Max, 1200 × 750 and 30 fps. All are silent with HUD hidden. The [driver](../../../../tests/KharosMineTest.gd) starts generated original Kharos IV, seed 173, Kinetix, 192, Normal, two rivals, free for all. AEGIS is paused. It places a legal foundation and refinery at (136, −18), advances construction 20 s and orders the commissioned crawler to seam 0 at (151, −14). The worker faces in from (148, −16). Bearings are 0.37 radians, 0.37 + π for reverse, and −0.588 for profile.

**The cut at 6.8 s, or 1.7 s at 4×, skips the middle of depletion.** The fixture holds the worker, saves and reloads, resumes to about 30 cargo, then uses the game's extraction function to stage exactly 12 remaining. The next 12 come out through normal harvesting. The field clock advances 1/30 s per rendered step before the speed multiplier. Each 1× clip contains 407 frames and each 4× clip contains 102.

## One ore ledger

| Moment | What changed |
| --- | --- |
| [Fresh](frames/Fresh.png) → [Working](frames/Working.png) | At 1× the worker has 27.167 ore at the interruption. At 4× it has 27.75. |
| [Held](frames/Held.png) → [Reloaded](frames/Reloaded.png) | Holding stops the scoop and chips without spending reserve or changing cargo. Reload restores cargo, tip height, relief bytes, burn mask and every tailings transform. |
| [Twelve](frames/Twelve.png) → [Last](frames/Last.png) | In the 1× recording, 30 aboard becomes 42. The final unit still shows a tip above 0.45 m. |
| [Dry](frames/Dry.png) → [Clear](frames/Clear.png) | At 9.2 s the target retires and the tip disappears. The cut records 900 removed including staged depletion. Both runs credit 42 once after rounding and leave 13 rut samples. |

## Moving parts

The [crawler kit](../../../../assets/models/kharos/Foundry.gd) caches three single-surface parts per livery. Hull, bucket and paired hydraulic rails total 948 triangles. Five load pieces and four chips bring the maximum to 1,083 of 1,150. The [renderer](../../../../scripts/world/UnitRenderer.gd) reuses the wheel and wear material, draws the rails together and takes the stroke from actual cargo gain, one bite per four ore. It shortens a partial final bite. A 12° press seats the teeth at the surveyed extraction point before the 32° lift. The opposing chassis pitch and loaded return use [K17](../K17/README.md). The rear lip for K23 is `bot.rig.to_global(Vector3(0, 1.58, 1.91))`.

A narrow contact window initially skipped the fully seated pose at 4×. Widening the seat to phases 0.28–0.49 gave 58 sampled contacts at 1× and 10 at 4× within 1 mm of the seam target. Those runs showed chips on 152 and 43 checks respectively. Motion Off holds a steady engaged pose as the face recedes, with 231 registered contacts and zero chip checks showing motion. These counts include still checks.

[KharosTerrain](../../../../scripts/world/KharosTerrain.gd) brightens newly exposed side facets and builds one bounded batch of up to twelve angular stones per remembered cut from the surveyed extraction fraction and world position. It updates with relief, including new impacts. These stones add visual volume without changing collision, routing, ore yield or checkpoint format. Existing surveyed relief, fog memory, shared depletion and travel tracks remain authoritative.

## Tap accuracy

The Kharos pick fallback now projects the wide centre prism as well as exposed branches. The final half pixel at a projected edge accounts for partial pixel coverage. It leaves ground tolerance, object priority and the existing fog gate in place. The [probe](OreProbe.gd.txt) uses the tallest group on seed 173, seam 22, and 951060807, seam 16. It checks 17, 34, 52 and 86 m from four bearings with 0, 450, 875, 899 and 900 removed. It toggles the crystal batch without shadows and requires the sampled pixel and its four direct neighbours to change.

- All 47,518 visible samples in the two-pixel sweep picked the correct seam. Of these, 4,289 were beyond the nearby ground and central target bands.
- All 1,752 real orders issued through `handle` entered `SEEK_SILICA` for the intended seam. These included 384 centre and 1,368 branch samples.
- None of 128 former-height probes above the receding face triggered a harvest.

## Recheck

In an isolated project with an empty HOME, `python3 .umpire/game.py test KharosMine KharosTravel KharosHistory KharosHaul History Impact Fire Vision Industry` passed all nine checks. For frames run the following in a fresh copy. Add `--wide`, `--reverse`, `--profile`, `--off` or `--fast` after the capture flag. Encode numbered JPEGs from `user://` at 30 fps.

```sh
HOME=$(mktemp -d) godot --path . --resolution 1200x750 --audio-driver Dummy --fixed-fps 30 --disable-vsync res://tests/KharosMineTest.tscn -- --capture
```

For the independent graphics probe in that disposable copy, run

```sh
cp planning/kharos/production/K22/OreProbe.gd.txt tests/KharosOreProbe.gd
sed 's/HistoryTest/KharosOreProbe/g' tests/HistoryTest.tscn > tests/KharosOreProbe.tscn
HOME=$(mktemp -d) godot --path . --resolution 1200x750 --audio-driver Dummy --fixed-fps 30 --disable-vsync --quit-after 700 res://tests/KharosOreProbe.tscn
```

The matched captures use one isolated source snapshot with and without K22, before K23 intake integration. Remaining checks include the combined build, browser performance, touch hardware, additional seams and human readability at speed.
