# K30 · One trip through settlement

[Manual 1× · 11m45s](Manual.mp4) · [Full Auto 4× · 2m04s](FullAuto.mp4) · [Checkpoint ledger](Settlement.txt) · [Full suite](Checks.txt) · [Economic review](../K31/README.md)

**Candidate C2** · web pack SHA-256 `7a36d17667060f59e8579f514ab78b31009c307242e9fb630a61456608f39563`. Godot 4.8 Compatibility. Both films are uninterrupted native 1280 × 800 captures at 30 frames per second with sound. They replay scripted inputs under normal economic rules. They cannot establish browser performance or human comprehension.

## Replay the decisions

1. **Land.** Start a fresh Kinetix campaign on original Kharos IV, seed 173, 192, Normal, two independent rivals, shared stock 8,100. Start at rank 1 with 2,000 CR. No forced war. In Manual, pause AEGIS. Use 52 m and turn following off.
2. **Commit.** At 1 s refuse a foundation at HQ. Cancel at 2 s. Pave four tiles left and four down from HQ at 3 s, then place the refinery at 4 s. The two purchases leave 1,220 CR.
3. **Mine.** At 25 s send the crawler to deposit zero. Every second check for a tremor during extraction. Unload when threatened, otherwise dispatch an idle empty crawler to the first reachable known deposit after warnings clear.
4. **Bank the load.** At 64.9 s in the Manual film the first receipt adds 100 delivered and 100 standing. The bin empties before the refinery finishes selling. The first early withdrawal is at 111 s with 18 aboard. The gold held-plan grid over this berth is a review finding.
5. **Counter an attack.** Use the separate [Practice landing](../K29/README.md) for a coached warning. Run `python3 .umpire/game.py test KharosPressure KharosRecovery` on this candidate. All six [recovery decisions](../K26/README.md) at 1× and 4× passed, including a final 100 ore that changed first place. The normal films contain no supplied attacker.
6. **Settle.** Leave 60 s of depletion grace for outstanding cargo. Open standings. Reconcile delivered amounts and shares across all three crews. Credits and shares are separate.

| Film | Game seconds | Player / East / West delivered | Shares | Receipts | XP | Units in play | Orders queued | CR |
| --- | ---: | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Manual | 700.37 | 1605 / 3146 / 3070 | 1605 / 3146 / 3070 | 19 | 77 | 17 | 0 | 6035 |
| Full Auto | 476.67 | 4042 / 2046 / 1732 | 3770 / 2046 / 2004 | 47 | 215 | 28 | 0 | 4466 |

## Checkpoint control

Run `python3 .umpire/game.py test KharosPassage` with the [input sequence](../../../../tests/KharosPassageTest.gd). For movie arguments use the [field recipe](../../../../.umpire/fast-paths/kharos-field.json). Non-film runs use 0.25 s input intervals with bounded internal steps, pause and nine reloads. Changing the cadence changes arrival times.

| 1× | Settlement (s) | Shares · player / East / West | Receipts | XP | CR |
| --- | ---: | --- | ---: | ---: | ---: |
| Manual | 699.25 | 1603 / 3134 / 3081 | 19 | 77 | 6029 |
| Assisted | 558.65 | 3002 / 2338 / 2481 | 35 | 155 | 706 |
| Full Auto | 483.40 | 3585 / 1984 / 2122 | 48 | 215 | 4630 |

The checkpoint checks cover build, outbound, mining, return or unloading and grace. Worker assignment, cargo, heading, speed and route survive restore. Remaining stock drift stayed below 0.0000001. All three settlements reconciled shares, awarded XP and saved. The [checks](Checks.txt) also include history reconstruction, six biomes, Frontier, 84 standard checks and a separate large autoplay run. K31–34 assess this build independently.

[Desktop opening](deskTitle.png) · [Practice](deskCue.png) · [Emulated phone](phoneLive.png)
