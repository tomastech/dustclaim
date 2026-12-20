# K05 · What makes a load worth saving?

**Review requested from Tomas · HOLD · No decision recorded**  
Kharos IV only · Browser pack `8ed8c78505eb` · [Reel](K01/First-100.mp4) · [Timings](K01/K01.md) · [Friction](K02/K02.md) · [Art](K03/Sheet.html) · [Routes](K04/K04.md)

Can a player tell when the escort is free to leave? The first meaningful choice comes before firing. On the forward route a player can bank a partial load or gamble on the next bite. At 4× the whole transfer can pass in 0.40 wall seconds. The command core can hide it. A pact can take the message slot.

## Decisions for the reviewer

| # | Proposed decision | Evidence or reason to hold |
|---|---|---|
| A | Use generated Kharos IV, Kinetix, 192 cells, Normal, two independent rivals. Keep a peaceful opening. Compare seed 173 against 951060807. Stage open combat separately. | Rear and forward pads work on both. Terrain alone grants no proven cover. No change to yields, alliances or hostility. |
| B | Prioritise the first rejected placement and first credited load. Keep the reason, projected power and cost visible before spend. On receipt, close the intake once and leave a brief static amount by the plant. Keep the current warning slot free. | [Narrow rejection](K02/touch.png) · [Obscured transfer](K03/motion/h4.mp4). Preserve brass, distinct crew silhouettes and direct controls. Ground work follows actual contact, including zero travel. |
| C | Treat the eight-sector wheel as an optional comparison against the direct strip. Test a temporary single-player 0.20× cap. Keep the strip, shortcuts, accessible list and explicit Pause. | [Paper control](../Board.html) only. No human comparison, wheel timings or commitment to ship. Defer if it hides danger or loses to the strip. |
| D | Nominate the local M1 Max and Chrome at 1440 × 960 as the desktop reference. Keep 60 fps, p95 ≤20 ms, p99 ≤33.4 ms, focus <100 ms. Choose the real iPhone and Android models before locking mobile targets of 30 fps, ≤36/50 ms. | Desktop opening p95 18.0–18.2 ms. The short battle sample cannot establish sustained limits. Retain the phone targets as proposals. Confirm devices, thermal protocol and reviewers. |

## Six moments to freeze only after review

1. **Land** at the [34 m camera](K01/K01.md). Identify the core, Sundial and Vein 01. Check the reverse bearing and 86 m overview.
2. **Place** on (97,23) or (100,23). Reject HQ, cancel once, then spend 180 + 600 CR. Expect +10 MW at commissioning.
3. **Mine** until full or act on a tremor. Keep advance warning, actual jaw contact, a readable bin and the cost of leaving early.
4. **Return** via the real route. Show the difference between ore aboard, credited shares and the later sale. Repeat behind HQ and within 8.5 m of intake.
5. **Respond** to the controlled Bastion attack. Find the victim, compare interception with withdrawal and let the loaded crawler die in the control run. Keep both speed and storm variants.
6. **Recover and settle** through a paid repair or a failed rebuild. Use the independent late Full Auto save to explain personal deliveries versus pooled shares. The branches do not form one match.

## Paper walk-through and ownership

With a loaded crawler selected and a valid pad preview pending, Locate can move the camera immediately. Open Work on the crawler. Snapshot stable selection IDs, ownership, cargo-derived verb, valid preview and chosen speed. Release arms Unload. A separate confirmation revalidates the destination and current load before issuing one return. If cargo empties, refuse the stale verb. Never substitute Harvest. Esc or centre restores the prior valid preview with zero cost. A direct key exits first and acts once. A second touch, focus loss or rotation consumes the interrupted gesture. Reload drops transient focus and the slowdown. Match pause stays zero. Five ordinary wall seconds choosing consume one simulated second at 1×, 2× and 4×. No catch-up. AEGIS suspension remains independent.

| Proposed owner and boundary | Handoff to verify |
|---|---|
| K06 · RelayField clock. K19 takes input integration after handoff. | One consumed delta per slice including deadline clamps to simulation and world poses. HUD focus uses wall time. |
| K07 · CommandBar, FieldOperations, SquadOrders | One action query returns IDs, eligibility, cost, reason and intent. Revalidate at commit. K13 owns FieldHUD, then hands off to K19, K26 and K29 in order. K14 owns the separate wheel. K20 supplies site data. |
| K08 · terrain geometry. K09 · FieldHistory. K15 · surface shader. | Placement, extraction, loaded travel and visible damage pass world position, source, tick and intensity to the surface record. Preserve cap, visibility, remembered state and reload. |
| K10 · RelayModels. K17 · UnitBase. K16 · economy. K18 · combat AI. | K21 assembly, K22 extraction, K23 transfer and K24 weapons deliver distinct events. K25 owns hit integration. K28 owns camera. At damage, pass visible source if known, victim, point, loss and kill state to visuals and K27 audio. K12 supplies cues. |
| K23 · receipt. K26 · recovery. K30 · frozen fixture. | One receipt per transfer with unit, intake, rounded raw, share deltas and tick. Refining updates CR separately. Verify a cancelled order, reload mid-return, tie and missed deadline. K31–K34 review independent copies. |

**Open gates** · Newcomers 0/5. No physical touch devices, Safari, blind recognition test, 24-run full pressure matrix or human art and interaction approval. Retain the original [criteria and targets](../README.md#how-to-judge-the-result). Pending evidence means hold. K05 and implementation remain unstarted.

**Decision log** · Candidate 8ed8c78505eb · Scope A–D · Requested reviewer Tomas · Decision pending · Approval date unset. Record approve, revise or defer for A–D and name device and discipline reviewers before changing scope. A planning decision alone does not authorise implementation.
