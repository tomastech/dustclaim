# K16 · Send the next crawler

**Use the forward pad for throughput. Use the shelf when the next tremor would interrupt a load.** The short crossing earns the same 300 CR 7.8–8.9 seconds earlier on the first clean trip. At maximum heat an unattended crossing lost the crawler and paid nothing, while the shelf returned a full load on both seeds. An early Unload is still a valid way to take a smaller payment on the crossing.

[Eight measured trips](Intake.csv) · [80 paired raid replays](Replays.csv) · [Control traces](../K08/Trips.csv) · [Orders and deadline tests](../../../../tests/KharosHaulTest.gd)

## Measured from the first Seek

| Plan and seed | Nominal travel, work and transfer | Clean delivery | 99.99 heat at first bite | Raw at transfer | Credits after smelting |
|---|---:|---:|---:|---:|---:|
| Forward 173 | 33.17 s | 35.00 s | Lost at 19.65 s | 100 or 0 | 1,520 or 1,220 |
| Forward 951060807 | 33.17 s | 35.00 s | Lost at 19.65 s | 100 or 0 | 1,520 or 1,220 |
| Shelf 173 | 41.57 s | 42.80 s | Safe at 42.80 s | 100 | 1,520 |
| Shelf 951060807 | 42.72 s | 43.90 s | Safe at 43.90 s | 100 | 1,520 |

Nominal seconds equal actual route metres divided by 3 m/s plus 100 ÷ 5 ore/s and 1.6 s at the dock. Turning, acceleration and state changes add 1.18–1.83 s. Both plans cost 780 CR and leave +10 MW. K08 supplies the first and repeat approaches. These starts exclude setup, scouting and the initial 20 s build. There is no separate per-intake queue fee. Low power slows the foundry and drops radar. Processing continues at 30 raw per second while a refinery exists.

The heat intervention changes only the starting heat at the first bite. The normal nine-second warning, sand test and breach remain active. AEGIS stays paused for the loss control. The K08 natural warnings were answered with Unload and yielded 32 and 18 instead. Basalt gives no defence against weapons. The raid comparison uses the K11 trace as the prediction and repeats every run after the route change. All 80 traces matched, including player and rival ore, raw and cash, warning, contact, retreat and receipt steps. Blank receipt cells mean lost cargo.

## Policy and recovery

- Harvest keeps the selected seam even when another route scores higher. An armed order distinguishes dry, unsurveyed, blocked, missing intake and full bin. An invalid target leaves the prior job intact. An empty path outside working range forces a new route to the same seam or a stop. A waypoint reset no longer starts remote digging. Normal clicks on empty ground still move.
- On original Kharos IV the default chooser and AEGIS score planned outbound and return paths, expected payload, drill rate, exposure, visible danger and competing crews. Autonomous home crawlers for rival factions use the same calculation with their own 48-unit bins and 6.6 m docking radius. The two generated home veins are within a surveyed 28 m start area. That chart grants no live quantities. Active sensors grant stock and threat knowledge. Observed dry sites are remembered in an optional bounded account list. Dedicated outposts retain their assigned seam. No change to prices, drill constants, patrol schedules or other destinations.
- In the forced blockage case a 60-unit load bypassed the nearest inaccessible intake and credited once at a second working refinery. Destroying the only intake during transfer left 72 units aboard through three seconds of outage and a new 20-second build. A single receipt restored the 72, with 726 CR remaining after conversion and low-cash support. Reordering en route and exhausting the next vein paid exactly the last 13 units. Pausing mid-transfer preserved the timer and bin.
- At global exhaustion the 60-second grace still accepts a transfer at the deadline. The 1× and 4× closing controls gave 0, 15 and 15 credited and shared for 123, 125 and 127 ms remaining against a 125 ms unload. The post-result game cannot alter the settled standing.

## Recheck

Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy KharosHaul KharosClock FieldCommands Advisor History Opening Basin RaidLane` in a disposable copy. The native tests use the [K08 fixture](../K08/README.md) and [K11 drill](../K11/README.md). These are deterministic controls. They do not measure human play or long-campaign economic balance.
