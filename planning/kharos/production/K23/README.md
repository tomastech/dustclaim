# K23 · Three loads, one gate

The refinery can settle one loaded crawler at a time. At 1× the three already parked bins emptied on display frames **97, 193 and 289**. At 4× they emptied on **25, 49 and 73**. Before this change all three paid together on frame 97 or 25. An individual transfer still takes 1.6 simulation seconds.

[Watch the 1× approach and 4× reroute](Intake.mp4) · Three full bins converge on the forward plant. At 14.33 s its replacement takes over after a staged loss. At 19.50 s the queue runs with Motion Off. Each scene starts independently. This is native Godot 4.8 movie output with game effects and music stems stopped, 1280 × 800 at 60 fps. It shows the order of events. It cannot establish live browser frame pacing.

| 1440 × 960 · seed 173 · 4× | What to check |
| --- | --- |
| [Previous gate](Before.webp) and [same frame with queue](Queue.webp) | Twelve displayed steps after all three reach the apron. The gold captions identify waiting bins. |
| [Coupled](Contact.webp) and [first receipt](Receipt.webp) | The arm goes from the plant outlet to the rear lip. A load stays visible until transfer. The counter reports ore and standing. Refining changes credits separately. |
| [17 m](Reverse.webp), [52 m](Second.webp), [86 m](Clear.webp) · opposite bearing, Motion Off | Static gate and coupler, the second transfer and the final total. The roof can hide the coupling from behind at 17 m. Placement, action and health overlays take priority over secondary labels. |
| [Missing receipt](Missed.webp) and [visible above Sundial](Compact.webp) · native 320 × 800 window | A follow-up practice replay found that the waypoint, hull and plant bars could block every candidate slot. The narrow layout now uses 18-unit type and tries two more positions above the obstruction. These captures use the actual Practice entry, wheel, bare refinery, Place, Crawler and Harvest actions with injected input. They predate the optional coaching cues. |

## What changed

The player and AEGIS share the same reachable intake planner. An explicit refinery order uses that site. Traffic can approach from an open side and turn the bin toward the machine. Nearby occupied and reserved cells are excluded during the route query, then restored before the next order. The first arrived worker takes the gate. Others keep their loads and can leave on command. Empty workers move aside when a clear exit is available and another load needs the plant. A worker can stay parked if the exit crosses an inbound lane. Ordinary sight, routes for other teams and Frontier races retain their existing rules.

At commit the actual remaining cargo becomes raw silica. The event records both the delivered amount and the observed change to team share. Each committed transfer emits once. The HUD groups closely spaced receipts from the same intake for 1.5 real seconds, showing load count and combined amounts. No receipt is replayed on restore. The optional checkpoint fields preserve the destination cell and the active transfer timer. A lost plant releases its queue and surviving workers try another reachable site.

## Evidence

Run `python3 .umpire/game.py test KharosDock` from an isolated checkout. The [fixture](../../../../tests/KharosDockTest.gd) uses the [split ridge](../K08/README.md) with Kinetix at 192, Normal, two rivals and AEGIS suspended. Two additional workers and prepared starts isolate dispatch from production. The fixture takes 300 actual ore from Vein 01. The shortage and recovery cases add a second completed plant. The alternate seed uses Motion Off. Steps are 60 per displayed second, with time scaled by 1 or 4.

| Trace | Observed outcome |
| --- | --- |
| [24 convoy ledgers](dock.csv) | Six scenarios at each of two seeds and two speeds. Opening credits 1,220 became 2,120 after 300 delivered and refined. Diverting 40 through the freight withdrawal path left 260 and 2,000 CR. Destroying the first plant during transfer credited 300 to its replacement. Its 440 CR opening plus 900 in sales and one 10 CR low-balance grant became 1,350. Rival extraction can lower global ore further. |
| [20 checkpoints](reload.csv) | All retained global stock, carried quantity, standing, raw, credits, event count and transfer time. At 1× the middle restore had 100 delivered, 200 aboard, 80 raw and 1,280 CR. A save after the third transfer generated no new event. |
| [12 interruptions](interrupt.csv) | Hold and restart, SkyCrane, zero residual cargo, hull loss, −30 MW and blocked access at both speeds. The first two completed once. Empty bins and destroyed workers emitted no credit. The existing low-power rules keep the refinery running. A refused manual order worked after access reopened. |
| [Six depletion finishes](cutoff.csv) | With 125 ms of transfer left, a 123 ms allowance left 15 aboard and no receipt. At 125 and 127 ms, one receipt and 15 standing at both speeds. |

The first reroute allowed centers to pass within 0.034 m. Reserving incoming and parked positions raised the minimum in the four plant-loss traces to 4.47 m. The single-file approach stayed above 4.70 m. These are sample minima for the three returning workers. Detours cost time. At seed 173 a parked rover extended the third approach to 12.0 simulation seconds at 1×, against 7.72 s on the other seed. This is a local approach rule, with no global guarantee for arbitrary crossing orders.

Tests ran in a disposable copy with isolated profiles. All 13 suites passed with `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy KharosDock KharosHaul KharosClock Basin RaidLane KharosPressure KharosMine KharosPlant`. Human recognition, physical touch input, the final sound mix and release performance remain separate checks.
