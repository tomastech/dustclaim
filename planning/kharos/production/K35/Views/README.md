# K35 · The rover beside the mesa

**The apparent buried rover comes from the staged formation.** I could reproduce partial occlusion on a legal approach. The selected Vanguard kept a striped silhouette, visible barrels and control. Both exact flank coordinates used by the 12-unit test are solid. Keep the fixture for visibility stress. Its near flank alone gives no reason to change targeting or terrain.

## Follow the actual order

Kharos IV campaign, seed 173, Kinetix, 192, Normal, two independent rivals, AEGIS suspended. Camera focus (41, 42), zoom 34 m, yaw 0.37. The test selected the starting Vanguard at (146, −20), armed Move, gave the in-game click handler the projected point and simulated to arrival. [Measured paths and end positions](Probe.txt).

| Requested point | Pixel | Solid cell | Legal stop | Views |
|---|---|---|---|---|
| (46, 51.6) | (626.25, 537.06) | (46, 52) | (46, 49) | [Arrival](arrival.png) · [Reverse](return.png) · [12 bearings](stopsA.jpg) |
| (46, 32.4) | (779.41, 269.28) | (46, 32) | (44, 31) | [12 bearings](stopsB.jpg) |

The strips read left to right, then down, starting at yaw zero in 30° increments. The near approach stayed at least 2.60 m from the forced point. [Selecting the forced spawn](forced.png) reveals even the hidden portion of this friendly rover. The original test selected the centre tank.

## Sundial and the minimap

With the camera reversed, the marker now occupies y 459–490 at 17, 34 and 52 m and ends at 462.64 at 86 m. Its pointer clears the TAB header. Compare the third 1× frame of the staged volley at 1200 × 750. The tank and lead rover had 934.8 and 324 HP with ten active shots. All changed RGB pixels were within x 0–169 and y 452–537. The central 665 × 490 combat crop was identical in all three pairs.

| Native view | C2 | C3 | Changed pixels |
|---|---|---|---|
| 34 m, front | [Before](../../K32/frames/fire-00-34.png) | [After](fire-00-34.png) | 0 |
| 34 m, reverse storm | [Before](../../K32/frames/fire-11-34.png) | [After](fire-11-34.png) | 4,962 |
| 52 m, reverse clear | [Before](../../K32/frames/fire-10-52.png) | [After](fire-10-52.png) | 5,091 |

**Repeat on a private copy.** Godot 4.8 Compatibility, Apple M1 Max, frozen C3 source corresponding to Web pack `f654b780fa28ec9fe0efbdb53542233533378efb5c690278f962bf8932e0abfb`. Follow [K32 capture setup](../../K32/README.md#provenance-and-limits) with a fresh HOME and empty sibling takes folder. Keep K03.gd as the base, copy [Verify](Verify.gd.txt) and [Click](Click.gd.txt) into that copy as .gd files and duplicate the same scene for each with its script path updated. Run each at 1200 × 750 without user arguments. The first records paths and matched combat. The second runs the Move clicks on separate fresh landings.

## Reader deck

[Local Chrome frame](Glance.png) · [K32 blind deck](../../K32/Glance.html). In headless Chrome 159.0.8154.108 at 1200 × 840 all 170 image references across five orders decoded, covering 34 cards. Slot 3 advanced from R22 to R14 by keyboard and click. The first image rendered at its native 665 × 490 size, then hid before advancing. No request or page errors. This verifies the deck mechanics. The original deck still contains K03 and C2 pictures. No human readers, physical devices or live browser gameplay timings were measured here.
