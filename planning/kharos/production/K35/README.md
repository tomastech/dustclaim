# K35 · What changed after the first integrated review

[C8 integration and pre-release checks](HUD/C8/README.md) cover the latest HUD, targeting, recovery and browser measurements. [Fresh observer materials](HUD/C8/Trials.md) are ready for independent trials.

[C5 browser follow-up](Web/README.md) covers the next web export, launch and frame timings. The films below remain attributed to C4.

**Kharos IV C4** · Web pack `c11045065d31b6513bb9a2d39bc6d7fdeda6f1d81ac62b8179576f31c28947e5`. This is the C4 comparison record. The [review index](../README.md) identifies which build is playable. Human and device gates remain open.

[First return, 1×](Return.mp4) · [Full match to standings, 4×](Auto.mp4) · [Reader deck](Readers/Glance.html) · [24 settlements](Outcomes.csv) · [Three control modes](Settlement.txt) · [84 checks and Large](Checks.txt) · [Archive receipt](Archive.txt)

## First, protect the load

Recreate the [K30 sequence](../K30/README.md#replay-the-decisions) in an isolated profile. Compare the original [64–66 second berth](../K32/frames/manualIn.png) with the same moment in Return. A load of 100 earns nothing while the truck is full. At 64.9 s it transfers 100 to the intake and 100 to standing. Credits increase as the ore is sold. The held building proposal no longer crosses the bin. It is still available in Plans.

In the 4× film the first load is smaller. It earns 52 delivered and 46 share. At 122 s compare standings. The crews delivered 4,042 / 2,046 / 1,732. Their shares are 3,770 / 2,046 / 2,004, giving the player first place and 215 XP. Both columns sum to 7,820. Cargo can be lost before reaching a refinery. The original 8,100 is a reserve, not a guarantee of paid deliveries.

Both films use the C4 scripts, scripted ordinary inputs, Godot 4.8 Compatibility, 1280 × 800 at 30 Hz with audio, Motion On and fresh storage. Return is 70.67 s. Auto is 123.83 s including 476.67 simulated seconds through depletion and the final standings. Use [the recording recipe](../../../../.umpire/fast-paths/kharos-field.json) with `--film --receipt` or `--film --fast`. These movies cannot measure browser performance. The separate 0.25 s input test matched the C2 passage log exactly, including nine reopen checks. The [manual loss](Deficit.png) is from this latter cadence, at 1,603 against 3,134. “Next time” leaves the settled 1,531 gap explicit. It is a suggestion, not a diagnosis of the loss.

## Rival knowledge

The [C2 assessment](../K31/README.md#visibility-and-continuity) found that 8/8 plans included a refinery beyond the acting faction's sight. Six aimed directly at it. In [C4](Replay/qaC4Organic.log) neither faction included or chose the hidden plant in any of the eight cases. Known HQ locations and physical obstructions still matter. A sighted facility can change the plan. A player's or another faction's sight alone cannot do so. Replanning preserves committed direct attacks, patrols, core windup and held orders.

A contact shorter than the planner interval could still influence a later plan in the first revision. The additional tests cover gaining and losing that sight between surveys, owner order, converted scouts, transport and save boundaries. Both Open Conflict waves launched at 420 s. On 173 the old blind refinery attack became a flank on the core. Contact shifted from 461.25 to 475.25 s. On 951060807 it shifted from 440.50 to 441 s. The two 40 s combat branches agreed on cash, debt, deliveries, share, health and survivors after reopening. An inactive timer differed. No early attack was added to the peaceful campaign.

## Where the opening wins or fails

The [24 rows](Outcomes.csv) join each 150 s measurement to its own settlement. Repeat [K31](../K31/README.md#reproduce-from-a-disposable-c2-source-copy) on a copy of C4 with the planner constructor changed to `RaidPlan.new(ops, ip)` in OrganicQATest. Keep the two seeds, routes, controls and presence of an injected Bastion separate. In this sheet a negative time means that event never occurred for the original crawler. Replacement payments count toward total deliveries. All 24 zeroed the unexplained player cash remainder and conserved combined shares at both checkpoints. Rival cash and debt remain snapshots, not a complete spending journal.

- **Peace.** All twelve opening records matched C2. The crossing yielded the first 100 at 35.00 s. The shelf paid at 42.80 or 43.90 s. When the scripted Manual operator ignored the tremor, each shelf worker survived while both crossing crews bought replacements. Each shelf crew kept 600 more CR at the same 300 delivered.
- **Pressure.** Ten of twelve 150 s player totals changed. The new planner no longer diverts an assigned attacker using hidden information. This deliberately harsh test starts with 90 HP, cancels expansion and inserts a Bastion as digging starts. No original shelf worker got the first load home under this attack. This is a risk for that opening, not a natural early raid rate. The separate loaded [encounter](Replay/qaC4Matrix.log) and [save branch](Replay/qaC4Branch.log) lost eight of eight held workers. Unload and Escort each saved all eight loads of 100. Escort cost 324 or 518.4 HP, versus 0 or 129.6 HP on Unload. A single attacker that withdraws after delivery favours early unloading.
- **Deliberately limited agency.** All 24 reached depletion and placed third. Fourteen posted no further delivery after 150 s. The fixture explicitly disables expansion, including for automatic modes. Manual allows one replacement before 150 s. Under normal opening rules [Full Auto](Replay/qaC4Live.log) placed first twice and Assisted first and third. This small set does not establish balance for other seeds.
- **Matched recovery.** On 173, shelf with pressure, both Assisted and Full Auto lose their only worker at 20.9 s with 1,220 CR. [Expansion off](Replay/priority-off.log) leaves both at zero personal deliveries. [Turning expansion to 2 at the loss](Replay/priority-on.log) spends 780 CR at 21.45 s and results in 1,719 and 2,309 delivered respectively. Neither wins. For the paired check repeat Follow with [GuardMatrix](Replay/GuardMatrix.gd.txt) and [GuardFollow](Replay/GuardFollow.gd.txt) in the private copy and flags `--shelf`, then `--shelf --enable`. Its cash journal includes automatic purchases excluded from the fixture's manual construction column.
- **Ordinary Full Auto.** A separate reviewer removed the first worker without adding an attacker, on both seeds after either the first bite or roughly 40 cargo. Both 1× branches and the mid-load 4× branch produced two receipts on each seed by 137.75 s. A replacement worked by 59 s in 6/6. See [the reproduction](Replay/Recovery.gd.txt) and probe, mid and fast files in [Replay](Replay/). Replace KharosPassageTest.gd in an isolated copy only. Pass seed, threshold 1 or 40 and speed 1 or 4 after the Godot argument separator.

## Remaining checks

| Owner | Disposition |
|---|---|
| Systems | [Eight delivery deadlines](Replay/qaC4Race.log) matched rank and payment through reload. [Synthetic saves](Replay/qaC4Save.log) under artificial protection can still send an injected attacker back to patrol. Legacy or different-planet snapshots can reset action timing. Keep these separate from live Kharos combat and the genuine reopening checks. |
| Field UI | [Matched transfer and marker tests](HUD/README.md) isolate the two HUD changes on C2. The [C3 terrain check](Views/README.md) traced both buried flank rovers to forced solid cells. Legal movement stopped on open ground with the selected silhouette. No sight or path override was added. |
| Art | [C4 cards](Readers/README.md) use 19 fresh game captures and 15 controls. Five independent readers still needed. The [earlier motion critique](../K32/README.md) applies to C2. |
| Performance and access | [K33 measurements](../K33/README.md) include repeatable outliers outside the smooth opening traces. Physical touch, thermal endurance and enlarged text are unverified. |
| Player research | [K34 trial](../K34/README.md) remains at zero of eight people. The wheel remains optional. No scripted run counts as a participant. |

The formal K35 gate depends on K31–K34. These targeted fixes do not close the missing trials or give a K36 verdict.
