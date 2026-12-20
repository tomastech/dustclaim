# K11 · Save the load before the second shot

**Order Unload on sight.** A wounded crawler on Hold has 90 HP and 100 ore. One Bastion hit leaves 25.2 HP. From there, Unload alone lost the crawler in all 16 attempts. In the same approaches, a prompt Unload, an intercept and a counterattack each saved 16 of 16 loads.

[Play scene](../../../../tests/RaidLaneTest.tscn) · [Recorded inputs](../../../../tests/RaidLaneTest.gd) · [80-run ledger](Approaches.csv) · [Two supply routes](../K08/README.md)

## Repeat the decision

Run from a disposable copy with a fresh profile. **P** starts or pauses. AEGIS stays suspended. This practice scene commissions the same paid intake as K08. It moves to a staged hostile situation using existing units and damage. No campaign opener, deadline, price, treaty or scheduled attack was changed.

```sh
HOME="$(mktemp -d)" godot --path . res://tests/RaidLaneTest.tscn -- --play --fast --shelf
```

Omit `--fast` for 1× and `--shelf` for sand. Add `--alternate` for 951060807 or `--storm` for an active 26 s sandstorm. With no response flag, take command yourself. The camera starts turned down the approach. A Kestrel forward of the seam brings the Bastion into live sensor range. The attack label may precede the full silhouette at the fog edge. The alert names the threat and plays the existing danger cue only on sight. Pause there to inspect the two refineries, then choose.

| Replay option | Order | What it costs |
|---|---|---|
| No input | Keep Hold | Two hits destroy the crawler. The 100 already extracted never reaches the intake. |
| `--unload` | Send the selected crawler home at the warning | Fastest receipt. The shelf can still cost the exposed rover up to 194.4 HP. |
| `--intercept` | Select the command Vanguard and focus the Bastion | Three 28-point hits force retreat. The rover drops to 345.6 of 540 HP and cargo waits for the fight. |
| `--raid` | Order that Vanguard against East’s visible damaged intake | Two 84-point shots remove its remaining 168 HP. The rover leaves escort duty, the Bastion stays intact and returns home. |
| `--late` | Wait for the first crawler hit, then Unload | No safe margin in this setup. A delay commits the player to a fight or replacement. |

The scripted responses issue orders on the next displayed step after warning, except Late. Intercept holds the rover at break-off. Intercept and Raid send the crawler home at break-off. When playing manually use Hold to stop pursuit, then return the load yourself.

## Warning budget

Actual **wall seconds at 60 displayed steps per second** from first sensor acknowledgement to first crawler damage on Hold. Ranges span the two seeds. The second shot comes another 2.62 s later at 1× and 0.65–0.67 s later at 4×. The shortest 4× window rewards pausing. These are simulation traces, not a human reaction test.

| Route | Clear 1× | Clear 4× | Storm 1× | Storm 4× |
|---|---:|---:|---:|---:|
| Shelf | 5.22–6.05 | 1.32–1.52 | 7.45–8.65 | 1.87–2.17 |
| Sand | 6.68–6.73 | 1.67–1.68 | 9.57–9.62 | 2.38–2.40 |

| Warning → outcome, simulated seconds | Shelf | Sand |
|---|---:|---:|
| Vanguard first hits Bastion | 4.37–6.20 | 5.70–7.60 |
| First hits Eastern intake | 0.98–1.20 | 3.50–4.67 |
| Unload receipt | 12.20–17.27 | 4.00–5.12 |
| Intercept receipt | 19.68–25.85 | 12.80–15.63 |
| Raid receipt | 14.68–19.93 | 9.00–11.22 |

East starts at HQ + (−16, −78) on the shelf or (−6, +63) on sand, snapped to open ground. Its 340 HP Bastion travels toward the staged load with ordinary range, cooldown, targeting and navigation. It breaks off at 260 HP, intake destruction, delivery, loss of the load or truce. The retreat returns to within 1 m of the start in all 80 runs. A separate ceasefire before contact cancels the approach without a warning or damage. The encounter supplies the scout, damaged assets and objective. These represent a drill, not unearned reinforcements in campaign.

Every run pays 780 CR before contact. Successful loads produce 100 credited ore and finish with 1,520 CR after smelting. Losses leave 1,220 CR and zero credited ore. All runs finish with no unsmelted raw. The ledger records opposing deliveries independently. Columns ending in `_f` count display steps from staging, with −1 for absent events. Multiply by speed and divide by 60 for simulation seconds. `range21_f` measures physical separation from the carrier, an observation proxy only. Warning uses actual friendly sight.

## Inspect the encounter

[Watch both approaches at 4×](Contact.mp4) · The shelf runs first, followed by sand at 17.57 s. Each sequence plays Hold, Unload, Intercept and Raid in that order. The refreshed 1280 × 800 native movie contains 1,829 simulated frames at 60 fps with game sound. The engine took 38 seconds to encode the 30.48 s replay and reported one resource retained at exit. The failed muzzle polygon from the initial capture did not recur. No timing data comes from encoding throughput.

| 173 at 4× | Warning | First hit | Loss | Withdraw | Intercept | Raid |
|---|---|---|---|---|---|---|
| Shelf | [Sight](Raid-4-Warning.webp) | [Hit](Raid-4-Contact.webp) | [Hold](Raid-4-Hold.webp) | [Unload](Raid-4-Unload.webp) | [Focus](Raid-4-Intercept.webp) | [Plant](Raid-4-Raid.webp) |
| Sand | [Sight](Raid-0-Warning.webp) | [Hit](Raid-0-Contact.webp) | [Hold](Raid-0-Hold.webp) | [Unload](Raid-0-Unload.webp) | [Focus](Raid-0-Intercept.webp) | [Plant](Raid-0-Raid.webp) |

In a disposable copy, `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy RaidLane` passed. Native Godot 4.8, 1440 × 960 stills. The separate muted graphical capture process reported two MP3 playback pairs retained on exit. The isolated headless suites had no logged engine warnings. Browser performance, human timing and live campaign balance remain unverified.
