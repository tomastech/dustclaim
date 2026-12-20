# K08 · Two routes through the Kharos basin

A full bin takes **2.5–3.75 seconds** to cross back over sand and **10.8–15.55 seconds** to return on the shelf. On each seed the third sand trip met a natural tremor. Sending the crawler back immediately saved 32 ore on 173 and 18 on 951060807. All ten shelf trips returned 100.

[Twenty round trips](Trips.csv) · [Practice scene](../../../../tests/BasinTest.tscn) · [Recorded inputs and checks](../../../../tests/BasinTest.gd) · [Hostile version](../K11/README.md)

## Play the route

From a disposable copy with Godot 4.8, use a fresh profile for each session. The scene refuses an existing campaign save. It starts paused, with AEGIS suspended. Press **P** to run.

```sh
HOME="$(mktemp -d)" godot --path . res://tests/BasinTest.tscn -- --play --replay --shelf
```

Omit `--shelf` for the crossing. Add `--alternate` for 951060807 or `--fast` for 4×. Omit `--replay` to scout and build by hand. Send the Vanguard to HQ + (−11, −21) metres, pave the chosen tile and build a refinery there. Select the crawler and order it to the indicated vein. Use Unload at the first tremor. The replay sets up that first trip, then leaves orders to the player. The automated test orders five round trips, waits out each breach at the dock and runs the separate formation, lift and rival checks.

| Seed | HQ world X,Z | Forward tile → Vein 01 | Rear tile → Vein 05 |
|---|---|---|---|
| 173 | 138, −26 | (100, 23) → (151, −14) | (97, 23) → (121, −57) |
| 951060807 | −132, 38 | (−35, 55) → (−118, 50) | (−38, 55) → (−148, 5) |

Tile offsets are (−1,+4) and (−4,+4) from the HQ grid origin. Intake centres are (−2,+8) and (−8,+8) metres from HQ. Each test pays 780 CR through normal Foundation and Refinery orders and advances the construction queue 20 seconds to commissioning. Travel times start at Seek. They exclude scouting, commissioning and time spent waiting between trips. The first empty leg over sand takes 10.6 seconds because the new crawler leaves from the refinery spawn. Subsequent empty legs take 2.55–3.80 seconds. Shelf outbound legs take 10.4–13.2 seconds. Every transfer takes 1.6 seconds. These are 50 ms simulation samples with live weather, upgrades and opposing crews.

## Read the terrain

Two stone towers sit at HQ + (−25, −10) and (−26, −23) metres. The rear lane bends round their east face on three overlapping basalt shelves. Basalt removes seismic exposure. The ridge blocks ground routes. Neither protects from shots or shortens sensors. Vein 01 is known at landing. Vein 05 requires scouting. Both are still in sensor coverage in the two-bearing test. The loaded shelf legs cover 29.83–31.58 m entirely on basalt. The 5.10–6.32 m loaded crossing includes 1.91–5.21 m of exposed ground.

**Matched native views** at 1440 × 960 and zoom 52, stopped at the first full bin with Motion Off. Each pair uses yaw 0.37 and the reverse. Original and practice are independent runs with the same orders.

| Route | Generated | Authored | Intake / overview |
|---|---|---|---|
| 173 shelf | [Out](Basin-173-4-0-0.webp) · [Reverse](Basin-173-4-0-1.webp) | [Out](Basin-173-4-1-0.webp) · [Reverse](Basin-173-4-1-1.webp) | [Unload](Dock-4.webp) · [86 m](Tactical-4.webp) |
| 173 sand | [Out](Basin-173-0-0-0.webp) · [Reverse](Basin-173-0-0-1.webp) | [Out](Basin-173-0-1-0.webp) · [Reverse](Basin-173-0-1-1.webp) | [Unload](Dock-0.webp) · [86 m](Tactical-0.webp) |
| 951060807 shelf | [Out](Basin-951060807-4-0-0.webp) · [Reverse](Basin-951060807-4-0-1.webp) | [Out](Basin-951060807-4-1-0.webp) · [Reverse](Basin-951060807-4-1-1.webp) | |
| 951060807 sand | [Out](Basin-951060807-0-0-0.webp) · [Reverse](Basin-951060807-0-0-1.webp) | [Out](Basin-951060807-0-1-0.webp) · [Reverse](Basin-951060807-0-1-1.webp) | |

## Access and isolation

- Three Vanguards crossed in line on the shelf in 3.85 s and in column beside the crossing in 3.10 s. Minimum centre separation was 3.79 m and 4.99 m respectively. Four rescues across the ridge lasted 6.23–6.83 s with 0.60 m minimum clearance from the passenger origin to the cached summit. Riders arrived repaired on navigable ground.
- The Kinetix start, East and West base positions, both legal pads, ordered deposit list and shared 8,100 limit are intact. Both rival depots have open paths to both sites. Each rival completed a controlled 48-unit haul at the local intake on both seeds and both routes. Shelf hauls took 29.90–31.80 s and sand hauls 14.85–16.25 s. This isolates navigation and rival hauling. Actual rivals choose their own sites in campaign.
- All 32 world → screen → ground checks at 52 and 86 m recovered the surveyed pad and deposit within 0.00003 m. The terrain cache distinguishes the practice overlay from the generated key. Restarting the ordinary same seed recovered original obstacles and deposits. Loading classic Kharos and generated Nacre restored the original 241 and 140 obstacles respectively. The authored overlay exists only in this test scene. A practice save is not a new map format.
- Godot 4.8 headless checks passed in an isolated copy with `python3 .umpire/game.py test Galaxy Biome Arsenal Planet PlanetEvents Survey Basin`. The paired views are native captures. No browser performance, mobile or player-recognition verdict is implied.
