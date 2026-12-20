# K34 · Can a newcomer save the haul?

**Awaiting participants. Zero fresh players, zero attempts.** Outcomes, misfires, timings and physical devices are unmeasured. [K34](../../Tasks.md#k34) is an observation protocol. [K05](../K05.md) leaves the wheel optional.

## Set up out of sight

1. Review the [original route and input sequence](../K30/README.md) and [current handoff](../K35/HUD/C8/README.md#candidate) privately. From the candidate root verify `shasum -a 256 build/web/index.pck` against the handoff. Use one exact build throughout. Record its full hash and keep earlier captures separate.
2. Use fresh private profiles. For desktop run `python3 -m http.server 0 --bind 127.0.0.1 --directory build/web` there and open `/index.html` at the printed port. Preserve the existing preview and saves. Phones need approved access to the same files locally. Mark missing hardware unverified.
3. Use eight consenting newcomers with no prior baseline, cue review or demonstration exposure. Copy [Sessions.csv](Sessions.csv), [Attempts.csv](Attempts.csv) and the [K29 observer sheet](../K29/Trials.md) locally. Record actual settings and device. Keep only slot codes, relative clip references and de-identified notes.

## First pass · free choice

Start Kharos IV at 1×, manual, default bearing, Kinetix, 173, 192 × 192, Normal, two independent rivals and 8,100 shared ore. Read only the middle column, one goal at a time. Give no hints or demonstrations. Record game prompts. Stop at success, abandonment or first help. Log retries separately. Privately reset any blocked start.

| ID | Say to the player | Observer check |
|---|---|---|
| Build | “Try a site, back out without spending, then build a safe place to process ore.” | Cancel leaves credits and ground intact. A legal paved intake works. Record any refusal, price or power misunderstanding. |
| Haul | “Earn your first share. Tell me when it counts.” | A real transfer changes standing once. Note any earlier claim at pickup or later claim at sale. Record the route. |
| Hit | “Keep this crew and its load safe.” | Use the separate contested return fixture listed in K30 on this build. Start at the first visible threat, mark actual contact separately. An intentional withdrawal, delivery or intervention protects the load. Record damage and prevention separately. |
| Recover | “Restore this damaged intake and get ore through it.” | Use the reset below. One quoted repair restores integrity and a subsequent receipt proves operation. |
| Explain | “Who finished ahead? What made the difference?” | Show the current candidate’s settled standings without narration. Check rank, deciding share difference or tie rule and the pivotal delivery against the ledger. Record the answer verbatim after redaction. |

**Recovery reset.** Choose Practice → Skip. Build only a 600 CR bare refinery one tile left and four down from HQ. At 1× with AEGIS suspended, wait for a crawler and falling integrity. Log HP and credits. Hand over. Compare the debit with Fix or wheel Repair. Watch the next unload. Reset via New → Practice.

The [K29 scout](../K29/README.md) suggests Move and heals its shot automatically. Use it only after scoring. [K18’s crossing](../K18/README.md) and [K26’s haul](../K26/README.md) are observer references. Missing K30 combat or settlement stays unverified.

## Matched comparison · after all five goals

Follow the session order. In Practice with tips skipped, select the same Vanguard and mark reachable empty ground. Reset position, selection, camera and speed each time. Ask “Move this unit here.” Give two practices then one measured attempt per surface. Flag the learning advantage for direct orders, always last.

- **Strip** · Move then ground. **Wheel** · brass ring or backquote, Move then ground. Center, outside or Esc cancels. Choosing caps play at 0.20×. Targeting and confirmation resume normal speed. Match pause is independent.
- **Direct** · right-click clear ground with the selected rover or tap clear ground on touch. Record V then ground separately if used. **List** · stationary long press on the launcher or Shift + backquote, arrows and Enter. Record access alternatives separately.
- **Probes** · Box-select a crawler and Vanguard for a joint move. After the first Practice receipt, start Drill. Arm Attack and wait until the scout vanishes. Ask the player to stand down. Note stray attack-moves. Leave and return to an open wheel. Check for unintended orders.
- **Recall** · After at least five minutes away from the task, repeat the first assigned move without reminders. Record the actual gap. Ask what changed the ground, why they took that route, what they expected and whether the slowdown felt controllable.

## Score from raw records

Append rows for practice, comparisons, probes and repeats. Time from one real-time origin per run. Mark cue, observable recognition, open, first valid choice, accepted order and outcome. Direct choice and commit may coincide. For speech, time the correct answer’s start and end. Leave missing times blank with a reason.

| Measure | Calculation |
|---|---|
| Choice and commitment | Choice − cue, commit − cue and commit − choice. Show raw times, medians, worst cases, missing counts and paired wheel minus strip and direct differences by device and order. |
| Wheel target | Choice − open on measured trials after two practices. Group medians strictly below 1.2 s pointer and 1.6 s touch. Keep unsuccessful attempts visible. |
| Task gate | For each goal count independent first successes out of eight, with both groups shown out of four. Require ≥7/8 on **each**. Any unintended spend, attack or destructive order fails safety. Separate rejected misfires from executed orders. Missing trials keep the gate open. |

Report [evidence entries](../../README.md#copyable-evidence-entry) with each mistaken prediction, reason, recovery, owner and retest. These small groups guide revisions. Only a named reviewer can accept the slice at K36.
