# K31 · Is the first haul worth defending?

**Hold C2 for a scouting fix.** The faster crossing pays first. The shelf preserves a vulnerable worker when the ground starts moving. Both give a player a reason to choose. A rival can currently direct a raid at a refinery it has never seen.

[Opening matrix](Matrix.csv) · [Three accounts](Accounts.csv) · [Counterplay](Responses.csv) · [Settlements](Settlement.csv) · [Campaign controls](Live.txt) · [Reloads](Checkpoints.csv) · [Detailed trace](Trace.json) · [Five regression checks](Checks.txt)

**Candidate** · [K30](../K30/) · Web pack SHA-256 `7a36d17667060f59e8579f514ab78b31009c307242e9fb630a61456608f39563`. These are Godot 4.8 native headless probes in an isolated copy with that pack and matching gameplay scripts. All times are simulated seconds. Kinetix, original Kharos IV, 192, Normal, two independent rivals and 8,100 shared ore. Each pair below gives seed 173 first and 951060807 second. No human, device or browser timing claims.

## What the two routes buy

The [K08 basin](../K08/README.md) fixes the approaches. Scout both, pay 780 CR for a paved refinery and advance its construction 20 s. Start the clock on Seek with 1,220 CR, 10 MW spare, a 90 HP crawler and a supporting scout. The probe clears the usual opening plan before assigning Manual, Assisted or Full Auto. In half the runs a staged East Bastion enters when digging starts. No pressure run here estimates when a campaign opponent would choose to attack.

| First trip and 150 s outcomes | Forward crossing · Vein 01 | Rear shelf · Vein 05 |
|---|---:|---:|
| Seek to first receipt, all modes and both pressure states | 35.00 / 35.00 s | 42.80 / 43.90 s |
| Return order to receipt, including unloading | 4.40 / 4.40 s | 12.40 / 12.95 s |
| Manual, no raid · delivered / lost workers by seed | 300 and 1 · 300 and 1 | 300 and 0 · 300 and 0 |
| Assisted, no raid · delivered | 200 / 200 | 300 / 300 |
| Full Auto, no raid · delivered | 400 / 400 | 320 / 260 |
| Full Auto, Bastion · delivered | 360 / 100 | 60 / 160 |

Manual ignores the first tremor in this comparison. Both crossing workers die around 79 s, prompting one bare 600 CR replacement plant each and roughly 51 s of power deficit. Both shelf crews keep the same output and **600 more CR** without an outage. A separate forced 99.99 heat test at 20 cargo returned 20 over the crossing and 100 on the shelf on both seeds. The shelf protects against local seismic exposure. It offers no armour against gunfire. Automatic workers may change seams after the first trip. The totals compare opening decisions.

**Counterplay.** Start separately with 100 aboard and 90 HP. Replay the authored encounter and branch from a generated campaign save on each route and seed, adding the same hostile after loading. Hold lost the crawler in 8/8. Unload saved 100 in 8/8, costing the command rover 0 HP on the crossing and 129.6 on the shelf. Escort saved 100 in 8/8 and drove off the Bastion at a cost of 324 or 518.4 HP respectively. Each saved load eventually brought 300 CR. The drill sends the attacker home on delivery, loss or repulsion and orders a surviving escorted load home after repulsion. This rule favours immediate Unload for one load. It cannot establish the value of an escort against a persistent wave.

## What survives a longer match

- **Cash and stock.** All 24 player balances at 150 s reconcile to zero unexplained CR after smelting, freight income, purchase escrow and replacement construction. For example, 173 crossing Full Auto in peace ends at 1,220 + 1,320 + 120 − 200 = 2,460 CR. The 400 delivered and 408 shares describe different things. All three crews' combined shares equal total deliveries both at 150 s and settlement. The two rival balances and debts are snapshots. A separate controlled 48-unit delivery paid each rival 144 CR and a 100-unit player delivery paid 300 CR on both seeds. This checks unit pricing, without claiming a complete rival spending audit.
- **Recovery risk.** All 24 constrained replays matched their opening measurements, reached Seams depleted at 676.80–923.55 s and placed third. In 15, player deliveries never increased after 150 s, including all four pressured Full Auto starts. Manual allows one replacement before 150 s, then issues only haul and evacuation orders. The cancelled opening and weakened crawler limit generalisation. In Settlement.csv a last receipt of 150 s means the last payment happened **at or before** 150 s. Exact tracking begins there.
- **Normal starts.** [Six fresh controls](Live.txt) preserve normal terrain, construction time and full health. Full Auto took first twice, reaching 3,696 and 3,226 shares with peaks of seven and six crawlers. Assisted took first and third with 3,018 and 2,573. A scripted manual opener with two paved refineries and a bare tap cost 1,860 CR. It led the other player policies in deliveries at 150 s but finished third twice with over 300 s of low power each. Test recovery from a lost worker under normal opening rules before changing prices or concluding only one strategy works.

## Visibility and continuity

**High priority · RaidPlan.** In [the original planner probe](probes/OrganicQATest.gd.txt), 8/8 plans included an unseen refinery, 6/8 chose its exact coordinates. A separate campaign run selected Open Conflict through World, paid for the rear refinery and assigned a worker to Vein 01. At 420 s East on 173 chose Disrupt production at (130, −18) from 243.58 m from HQ. Neither side covered the refinery in 1,680 quarter-second observations up to dispatch. On 951060807 East instead chose Raid core. The C2 planner gathered home structures and defenders without checking faction sensors. Retest each faction unseen, in sight and after losing sight, including replanning. Preserve the peaceful opening.

**Natural combat.** The two Open Conflict waves entered local combat at 461.25 and 440.50 s. Saving then replaying 40 s matched credits, rival debts, deliveries, shares, HP and surviving fighters. One inactive worker timer differed. The separate early combat fixture injects an attacker with no campaign tactic during opening protection. Restore sends it to patrol. East's closing cash differed by +240 and −250 CR respectively in those two artificial branches. Keep these cases separate.

**Save boundaries.** The [28 comparisons](Checkpoints.csv) include a stray truncated temporary file beside the valid save. Both current Kharos runs retained the recorded outcomes through construction, outbound travel, first extraction, partial bin, return, dock and last unload. Nonpositive timers can reset. The [earlier development trace](Before-deadline.txt) had two third-to-first reversals after reloading 50 ms short of delivery. In C2 all eight cutoff comparisons agree. At exactly 6.05 or 6.35 s the 100 counts once, giving 190 and first. At 6.00 or 6.30 s the player stays at 90 and third. The synthetic legacy shape strips haul, dock, unload and rut fields. It pays once at 1.70 s instead of 0.80 s. Ember Reach preserves the 100 delivered but restarts the action and has 0.4 or 1.4 units of stock drift after 8 s. Neither control proves identical simulation.

**Other challenges.** Four blocked approaches retained 72 through route rejection and an interrupted unload, then paid 216 CR once. Both 911-damage repairs charged 171 CR once across reload. Vein 12 retained its observed half cut through hidden depletion and reload, retiring on rescout. Varying 33–34 hidden veins individually left each rival harvest plan unchanged. Wheel focus at 4× matched the same elapsed simulation in 500 equal steps on both seeds. Using 25 larger outer steps instead changed one patrol state and 0.25 of rival cargo. No player cash or receipt gain appeared.

## Reproduce from a disposable C2 source copy

Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` first. Use the archived [probe sources](probes/) as data outside production. In the copy, set `probes` to that directory, then use a Godot 4.8 editor binary with assertions enabled. Keep each profile empty and inspect the log for script errors and the final END line.

```sh
set -e
for source in "$probes"/*QATest.gd.txt
do
  name=$(basename "$source" .gd.txt)
  cp "$source" "tests/$name.gd"
  sed "s/BasinTest/$name/g" tests/BasinTest.tscn > "tests/$name.tscn"
done
HOME="$(mktemp -d)" godot --headless --path . --import
for suite in Matrix Branch Audit Save Race Organic Live
do
  HOME="$(mktemp -d)" godot --headless --path . "res://tests/${suite}QATest.tscn"
done
for flags in '' '--shelf' '--alternate' '--alternate --shelf'
do
  HOME="$(mktemp -d)" godot --headless --path . res://tests/FollowQATest.tscn -- $flags
done
```

Use a POSIX shell for flag splitting. Matrix and Follow start at 50 ms steps. Follow continues at 250 ms outer steps from 150 s. Branch and the Matrix comparison of Hold, Unload and Escort run at 60 Hz. In Trace.json, PLANNER records seed, pad, faction, sight, estimated strength, site membership, tactic, objective X/Z and site X/Z. RAID records seed, time, faction, tactic, objective X/Z, sight, distance to HQ, first refinery coverage times and sample counts. Crew order is player, East, West. A blank time indicates no observed event in the window.
