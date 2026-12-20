# Kharos IV · 36 work packages

[Director’s plan](README.md) · [HUD and command wheel](Command-wheel.md) · [Visual board](Board.html)

This is the planning snapshot. **All work is deferred.** The private Umpire tracker holds the live state. Short codes match the first word of each issue title. Discipline names describe the skill needed, with no personnel assigned. Only the four briefs in the first row can start when development is expressly resumed. A cleared dependency permits work when authorised and its files are free.

**Milestone** · 965f84c8-1394-48cd-abbb-74ca1c241a94  
**K00 · Direction and integration** · 151356f1-b0cc-4854-980e-184639f13d9d

## Parallel work order

Rows group the earliest possible starts by dependency depth. A team can advance as soon as its own prerequisites clear. Reserve shared files according to the [ownership rules](README.md#ownership). The four evaluation reports must all cover the same candidate.

| Group | Independent starts | Deliverables |
| --- | --- | --- |
| 1 | [K01](#k01) · [K02](#k02) · [K03](#k03) · [K04](#k04) | Four baseline briefs |
| 2 | [K05](#k05) | Evidence and contract review |
| 3 | [K06](#k06) · [K07](#k07) · [K08](#k08) · [K09](#k09) · [K10](#k10) · [K11](#k11) · [K12](#k12) · [K14](#k14) | Clock, command rules, geography, history, assets, encounter, sound, wheel design |
| 4 | [K13](#k13) · [K15](#k15) · [K16](#k16) · [K17](#k17) | HUD, terrain, economy, locomotion |
| 5 | [K18](#k18) · [K19](#k19) · [K20](#k20) · [K22](#k22) · [K28](#k28) | Enemy behaviour, input, placement, extraction, camera |
| 6 | [K21](#k21) · [K24](#k24) | Construction and weapon motion |
| 7 | [K23](#k23) · [K25](#k25) | Docking and hit response |
| 8 | [K26](#k26) · [K27](#k27) | Recovery and sound integration |
| 9 | [K29](#k29) | Contextual teaching |
| 10 | [K30](#k30) | Frozen playable cut |
| 11 | [K31](#k31) · [K32](#k32) · [K33](#k33) · [K34](#k34) | Four independent reviews |
| 12 | [K35](#k35) | Corrections and repeated trials |
| 13 | [K36](#k36) | Human verdict |

## Task index

| ID | Assignment | Depends on | Directly unlocks |
| --- | --- | --- | --- |
| [K01](#k01) | Capture a reproducible landing and frame budget | Explicit resume | [K05](#k05) |
| [K02](#k02) | Find where players lose the thread | Explicit resume | [K05](#k05) |
| [K03](#k03) | Set the art and movement standard at three distances | Explicit resume | [K05](#k05) · [K14](#k14) |
| [K04](#k04) | Prove the economy and combat choices on paper | Explicit resume | [K05](#k05) |
| [K05](#k05) | Agree the playable cut and its shared interfaces | [K01](#k01) · [K02](#k02) · [K03](#k03) · [K04](#k04) | [K06](#k06) · [K07](#k07) · [K08](#k08) · [K09](#k09) · [K10](#k10) · [K11](#k11) · [K12](#k12) · [K13](#k13) · [K14](#k14) |
| [K06](#k06) | Give the wheel one authoritative simulation clock | [K05](#k05) | [K17](#k17) · [K19](#k19) · [K24](#k24) · [K27](#k27) · [K28](#k28) |
| [K07](#k07) | Expose one safe set of field commands | [K05](#k05) | [K13](#k13) · [K19](#k19) · [K20](#k20) |
| [K08](#k08) | Shape the basin around two readable supply routes | [K05](#k05) | [K15](#k15) · [K16](#k16) · [K17](#k17) · [K18](#k18) · [K20](#k20) |
| [K09](#k09) | Define how work changes the ground | [K05](#k05) | [K15](#k15) · [K20](#k20) · [K22](#k22) · [K25](#k25) |
| [K10](#k10) | Build a distinctive industrial silhouette family | [K05](#k05) | [K17](#k17) · [K21](#k21) · [K24](#k24) |
| [K11](#k11) | Design a counterable raid and a meaningful retreat | [K05](#k05) | [K16](#k16) · [K18](#k18) |
| [K12](#k12) | Compose the sound vocabulary and mix priorities | [K05](#k05) | [K27](#k27) |
| [K13](#k13) | Recompose the field HUD around the next decision | [K05](#k05) · [K07](#k07) | [K19](#k19) · [K20](#k20) · [K29](#k29) |
| [K14](#k14) | Design the brass command wheel at actual play size | [K03](#k03) · [K05](#k05) | [K19](#k19) |
| [K15](#k15) | Light and surface the Kharos basin | [K08](#k08) · [K09](#k09) | [K21](#k21) · [K22](#k22) · [K25](#k25) · [K28](#k28) |
| [K16](#k16) | Make the route choice pay off in the economy | [K08](#k08) · [K11](#k11) | [K18](#k18) · [K22](#k22) · [K23](#k23) |
| [K17](#k17) | Give travelling machines weight and contact | [K06](#k06) · [K08](#k08) · [K10](#k10) | [K22](#k22) · [K23](#k23) · [K24](#k24) · [K28](#k28) |
| [K18](#k18) | Make enemy pressure readable and fair | [K08](#k08) · [K11](#k11) · [K16](#k16) | [K24](#k24) · [K26](#k26) |
| [K19](#k19) | Connect the wheel to live play and every exit | [K06](#k06) · [K07](#k07) · [K13](#k13) · [K14](#k14) | [K26](#k26) · [K27](#k27) · [K29](#k29) · [K30](#k30) |
| [K20](#k20) | Make a placement decision legible before payment | [K07](#k07) · [K08](#k08) · [K09](#k09) · [K13](#k13) | [K21](#k21) · [K29](#k29) |
| [K21](#k21) | Stage the rise and repair of a working refinery | [K10](#k10) · [K15](#k15) · [K20](#k20) | [K23](#k23) · [K26](#k26) · [K30](#k30) |
| [K22](#k22) | Show the seam changing with every extraction | [K09](#k09) · [K15](#k15) · [K16](#k16) · [K17](#k17) | [K23](#k23) |
| [K23](#k23) | Choreograph the return, queue and credited unload | [K16](#k16) · [K17](#k17) · [K21](#k21) · [K22](#k22) | [K27](#k27) · [K29](#k29) · [K30](#k30) |
| [K24](#k24) | Stage each weapon from warning to impact | [K06](#k06) · [K10](#k10) · [K17](#k17) · [K18](#k18) | [K25](#k25) |
| [K25](#k25) | Make giving and taking a hit feel different | [K09](#k09) · [K15](#k15) · [K24](#k24) | [K26](#k26) · [K27](#k27) |
| [K26](#k26) | Make the cost of damage and recovery playable | [K18](#k18) · [K19](#k19) · [K21](#k21) · [K25](#k25) | [K29](#k29) · [K30](#k30) |
| [K27](#k27) | Mix the battle, factory and wheel in context | [K06](#k06) · [K12](#k12) · [K19](#k19) · [K23](#k23) · [K25](#k25) | [K30](#k30) |
| [K28](#k28) | Give the camera depth without hiding orders | [K06](#k06) · [K15](#k15) · [K17](#k17) | [K30](#k30) |
| [K29](#k29) | Teach one action at a time and defer the rest | [K13](#k13) · [K19](#k19) · [K20](#k20) · [K23](#k23) · [K26](#k26) | [K30](#k30) |
| [K30](#k30) | Integrate one uninterrupted landing through settlement | [K19](#k19) · [K21](#k21) · [K23](#k23) · [K26](#k26) · [K27](#k27) · [K28](#k28) · [K29](#k29) | [K31](#k31) · [K32](#k32) · [K33](#k33) · [K34](#k34) |
| [K31](#k31) | Challenge balance, replay value and save integrity | [K30](#k30) | [K35](#k35) |
| [K32](#k32) | Judge visual storytelling and motion at game speed | [K30](#k30) | [K35](#k35) |
| [K33](#k33) | Measure frame pacing and access on real hardware | [K30](#k30) | [K35](#k35) |
| [K34](#k34) | Test the wheel and the landing with new players | [K30](#k30) | [K35](#k35) |
| [K35](#k35) | Fix the largest observed failures and repeat the trials | [K31](#k31) · [K32](#k32) · [K33](#k33) · [K34](#k34) | [K36](#k36) |
| [K36](#k36) | Decide whether Kharos meets the quality bar | [K35](#k35) | Decision |

## Briefs

Use the smallest relevant existing check plus the observations below. Run commands only when the corresponding work resumes. All game paths are relative to the project, with world scripts under `scripts/world/` by default. In each handoff include the build ID, changed files, reproducible inputs, evidence, remaining risks and reviewer. Identify a failed criterion explicitly.

<a id="k01"></a>

### K01 · Capture a reproducible landing and frame budget

**Performance engineer** · Baseline  
**Requires** · Explicit restart  
**Scope** · Existing benchmark scenes, project checks, isolated profiles  
**Deliver** · A labelled comparison set and device sheet shared by every discipline.

1. Pin Kharos IV, campaign, Kinetix, seed 173 as a proposed fixture, 192 cells, Normal, two rivals. Verify the seed and save the exact camera transforms. Add a second seed and a late crowded checkpoint.
2. Capture untouched landing, placement, first load, attack, loss, repair and settlement at 1×. Repeat contact at 4× and in a storm. Preserve paired stills and 60 fps clips if the recorder permits.
3. Sample frame distribution without recording, plus input latency, peak live objects, draw calls and memory. Distinguish cold load, warm play and capture overhead. Record hardware, browser, build ID and run length.

**Pass when** · A second reviewer reproduces the same camera and scenario from a clean profile. Each evidence file identifies the build and conditions.

**Prove it** · Replay twice and compare world state at equal simulation ticks. File the baseline sheet and raw timings. Use the device protocol in README.md, plus `.umpire/game.py battle` and `battle --fast`. Use separate unrecorded frame traces.

[Task index](#task-index) · Local Umpire ID `3a3cb591-b903-4023-9d5f-f8f6cc9b62da`

---

<a id="k02"></a>

### K02 · Find where players lose the thread

**UX researcher** · Baseline  
**Requires** · Explicit restart  
**Scope** · Existing playthroughs and a separate observation sheet  
**Deliver** · A ranked list of hidden decisions, interruptions and misissued orders.

1. Observe five first-time strategy players if available. Ask them to deliver ore, locate a threatened crawler, cancel a build, retaliate and understand settlement without coaching. Mark untested cases.
2. Record time to first useful action, selection changes, forgotten previews, panel visits and false orders. Split manual and assisted behaviour. Ask what players thought the last alert meant.
3. Classify every HUD element and interruption by Salama’s four attention states. Mark what should persist, appear briefly, move to inspection or wait until safety. Identify direct shortcuts to keep.

**Pass when** · Every critical action has a baseline or a clearly marked evidence gap and an attention state. Frequent actions have a short path.

**Prove it** · Review the event timeline, wrong turns and annotated normal and narrow screenshots with the interaction designer. Use the player trial sheet in README.md. Record unassisted first attempts before showing the intended path.

[Task index](#task-index) · Local Umpire ID `84c42912-cac0-4dd4-8fe7-0dc437f27875`

---

<a id="k03"></a>

### K03 · Set the art and movement standard at three distances

**Art director** · Baseline  
**Requires** · Explicit restart  
**Scope** · Reference sheet, existing captures, material and motion inventory  
**Deliver** · One approved look sheet with a play-distance test for every proposed detail.

1. Choose a landmark, a refinery, a crawler and an exchange of fire as the four anchor shots. Compare close, play and overview frames under normal and storm light.
2. Draw value groups, silhouette targets and movement arcs over copies. Give geology broad shapes, industrial machinery mid-scale edges and active commands the brightest local accents.
3. Make an asset gap list for geometry, authored texture masks, rig pivots, effects and sound. Record reuse, required new original work, budget and fallback for each. Reject detail invisible at normal zoom.

**Pass when** · Art, animation and UX reviewers agree on a recognisable planet, a distinct unit roster and a clear threat hierarchy at play size.

**Prove it** · Review grayscale thumbnails and muted clips at actual screen size, including a busy field without HUD labels. Use the six matched scenes in README.md, with grayscale crops, muted real-time clips, both bearings and Motion Off.

[Task index](#task-index) · Local Umpire ID `afc1f899-5cc9-4875-b131-514077d0e113`

---

<a id="k04"></a>

### K04 · Prove the economy and combat choices on paper

**Systems designer** · Baseline  
**Requires** · Explicit restart  
**Scope** · Scenario notes and economy worksheet  
**Deliver** · Two competing site plans and a recovery path with explicit predictions.

1. Trace starting credits and power, build order, extract rate, load capacity, return distance, unload, repairs and settlement. Separate shared depletion from delivered standing.
2. Compare a protected long haul against a short exposed seam. Predict break-even trips, lost income during escort, replacement cost and the power margin for defence. Give each a plausible victory case.
3. Sketch peaceful expansion, a contested return and a lost facility. Respect Normal attack windows, diplomacy and player aggression. Specify the information available before each choice and a plausible recovery.

**Pass when** · A player can explain a reason to choose either route, a reason to divert a fighter and how a lost load can alter the final standing.

**Prove it** · Audit the worksheet against campaign rules and hand-simulate a peaceful run, a raid and one failed recovery. Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` and compare the ore and credits ledgers.

[Task index](#task-index) · Local Umpire ID `49fcf4e2-dd6d-4c40-9cb2-90a3e12d4415`

---

<a id="k05"></a>

### K05 · Agree the playable cut and its shared interfaces

**Creative and technical leads** · Direction  
**Requires** · [K01](#k01) · [K02](#k02) · [K03](#k03) · [K04](#k04)  
**Scope** · Decision log, test fixture and shared interface definitions  
**Deliver** · A signed-off one-page sequence, event vocabulary, ownership map and measured budgets.

1. Choose the fixture, camera marks, values and motion examples. Lock the target hardware and achievable budgets before comparing polished work. Record unknowns explicitly.
2. Specify selected IDs and command availability, intent versus commit, simulation time consumed, observable impact events and terrain history records. Give each shared file and test fixture a single integrator.
3. Freeze six moments from first choice through recovery and settlement. Walk the sequence with paper controls. Drop ideas that obscure a threat, change scoring silently or need unrelated campaign expansion.

**Pass when** · The four briefs reconcile. Every producer and consumer has one owner, one agreed contract and a reproducible acceptance scene.

**Prove it** · Review an order from wheel to simulation to audiovisual response, cancellation and reload. Record human approval of scope. Record a named reviewer, candidate, scope, decision and open questions in the decision log. No automatic approval.

[Task index](#task-index) · Local Umpire ID `538836f8-28c6-4b6a-a7b0-045bc3e400a1`

---

<a id="k06"></a>

### K06 · Give the wheel one authoritative simulation clock

**Simulation engineer** · Controls  
**Requires** · [K05](#k05)  
**Scope** · RelayField.gd process loop and simulation-time consumers  
**Deliver** · A transient time override that leaves the player’s selected speed untouched.

1. Compute the accepted simulation delta once, respecting pause, current cap, small steps and expedition end limits. While the wheel owns focus, propose 0.20 simulated seconds per real second at 1×, 2× and 4×.
2. Advance AI, deliveries, projectiles, cooldowns, environment and motion from actual consumed simulation time. Give interface motion and pointer tracking real time. Audit timers outside the main step and renderer sync.
3. Handle nested pause, panel switch, loss of focus, end of match, quick reopen and save/load. Never bank skipped time. Keep AEGIS pause independent. Keep the override local to single-player.

**Pass when** · Five ordinary wall seconds in the selector advance about one simulated second at every speed and zero while paused. Exits never repay lost time.

**Prove it** · Compare fixed-delta traces within one simulation step, including a slow frame, deadline unload, pause and reload. Run `python3 .umpire/game.py test Rush Frontier Field Opening Planet` and add a focused clock and cancellation regression.

[Task index](#task-index) · Local Umpire ID `80840404-ff8f-43d6-ae6d-c8a5679287b3`

---

<a id="k07"></a>

### K07 · Expose one safe set of field commands

**Orders engineer** · Controls  
**Requires** · [K05](#k05)  
**Scope** · CommandBar.gd action assembly, FieldOperations.gd and SquadOrders.gd validation  
**Deliver** · One eligibility and execution path for the strip, wheel, keyboard and touch.

1. Inventory each command ID, selection type, ownership, prerequisites, price, order state and failure reason. Distinguish focus, target, panel and confirmation intents from execution.
2. Expose the existing decisions without copying costs or creating a second dispatcher. Snapshot the selection and available variants at open. Revalidate at release and commit against live information.
3. Exercise an empty selection, mixed squad, full and empty crawler, airborne unit, offline foundry, changing funds, target entering fog and death mid-gesture. Reject stale actions with one useful reason.

**Pass when** · Equivalent actions from both surfaces yield the same legal order and cost. Canceled or stale actions yield no order or expenditure.

**Prove it** · Compare order logs, resource deltas and selection IDs for every wheel slot and failure mode. Run `python3 .umpire/game.py test Match Galaxy Squad Field Opening Arsenal` and the input matrix in Command-wheel.md.

[Task index](#task-index) · Local Umpire ID `8864c196-fa42-4148-81b4-714e53b49550`

---

<a id="k08"></a>

### K08 · Shape the basin around two readable supply routes

**Level designer** · Planet  
**Requires** · [K05](#k05)  
**Scope** · KharosTerrain.gd layout and a Kharos-only scenario fixture  
**Deliver** · A playable graybox with a landmark, protected shelf, exposed seam and a viable return.

1. Use existing traversable basalt, sand, deposits and buildable ground where possible. Stage a split ridge, a sheltered arc and a fast crossing in the fixture. Document how sight and exposure actually work.
2. Preserve legal start pads and approach lanes for all crews. Check traversal, formation width, safe unloading and airlift clearance. Make each departure and return recognisable from either bearing.
3. Measure empty and loaded travel, enemy observation and reinforcement times. Keep the 8,100 total for this three-crew setup. Isolate authored changes from procedural maps and legacy saves.

**Pass when** · Both routes are usable by player and rivals. The protected route costs time and the exposed route creates a visible, avoidable risk.

**Prove it** · Trace ten round trips and a formation crossing per route. Compare start fairness and re-open a non-Kharos save. Run `python3 .umpire/game.py test Galaxy Biome Arsenal Planet PlanetEvents Survey` and compare navigation, camera and sight on two seeds.

[Task index](#task-index) · Local Umpire ID `fc3e6f1b-e2b4-4d95-b414-21359f4361ef`

---

<a id="k09"></a>

### K09 · Define how work changes the ground

**Terrain systems engineer** · Planet  
**Requires** · [K05](#k05)  
**Scope** · FieldHistory.gd and RegolithHistory.gd data, save and visibility boundary  
**Deliver** · A bounded surface history shared by placement, harvest, impacts and repairs.

1. Reuse current history events. Agree footprint, direction, radius, depth, material, age, tile and visibility. Merge repeated activity locally and reserve space for important scars under sustained fire.
2. Separate permanent grade, excavation and crater relief from short dust and heat. Record changes only on authoritative events. Make rendering respect last-observed state and avoid revealing distant opponents.
3. Define migration for old checkpoints, deterministic limits and tile rebuild. Keep visual relief within a safe contact envelope. Any change to routes or cover requires explicit path, AI and save tests.

**Pass when** · Ground records survive reload within agreed limits. Preview, cancellation and unseen enemy activity leave no player-visible trace.

**Prove it** · Flood one tile with impacts, load old and current saves, scout away and return. Compare record caps and visible histories. Run `python3 .umpire/game.py test History Impact Fire Vision Industry` and compare a pre-event, post-event and reloaded tile.

[Task index](#task-index) · Local Umpire ID `b735db5e-6286-4142-aebd-30ab97404c6d`

---

<a id="k10"></a>

### K10 · Build a distinctive industrial silhouette family

**Vehicle and structure artist** · Art  
**Requires** · [K05](#k05)  
**Scope** · Original meshes, material masks and pivot specifications, with no renderer integration  
**Deliver** · A refinery, power source, crawler, rover and heavy attacker that read together and apart.

1. Block machinery around function. Give the refinery a bright intake and twin stacks, the crawler a low articulated scoop, the rover a clear turret line and the heavy a planted firing base.
2. Author consistent hatch sizes, joints, tyre widths and contact points. Separate painted metal, ceramic insulation, worn tread, exposed mineral and hot machinery by reflectance and edge shape.
3. Provide working pivots, sockets for discharge and hits, damage masks, team-mark space and reduced-detail versions. Check 180° views and avoid narrow ornamental detail that flickers.

**Pass when** · Five silhouettes are distinguishable in a muted play-scale lineup. Each model supports its working, damaged and low-cost states.

**Prove it** · Review turnarounds, grayscale crops at all zoom bands and a per-model triangle, material and draw budget sheet. Use the six matched scenes in README.md, with grayscale crops, muted real-time clips, both bearings and Motion Off.

[Task index](#task-index) · Local Umpire ID `ecb43a5b-43a3-4d46-906e-c86edaaa5aa5`

---

<a id="k11"></a>

### K11 · Design a counterable raid and a meaningful retreat

**Encounter designer** · Combat  
**Requires** · [K05](#k05)  
**Scope** · Encounter staging, faction intent and timing sheet  
**Deliver** · A contact that produces an informed choice between escort, interception and withdrawal.

1. Plan scout, reveal, approach, first damaging hit, escalation, break-off and recovery. Let a player see or hear enough to react using only legitimate intelligence.
2. Compare reserving a rover at the bottleneck, moving cargo out and raiding the enemy refinery. Account for formation travel, range and lost production. Give retreat a cost and a credible payoff.
3. Separate deterministic hostile practice from the peaceful campaign. Respect treaties and scheduled attack rules. Define how a first hit changes the next decision and how defeat is explained.

**Pass when** · Three distinct responses can change the outcome. The raider has a readable objective, a route home and a fair abort condition.

**Prove it** · Walk both supply lanes and mark warning-to-impact windows at 1× and 4× using the baseline movement data. Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` and compare the ore and credits ledgers.

[Task index](#task-index) · Local Umpire ID `343aa95a-1846-4f6a-8a1e-066fca90aee7`

---

<a id="k12"></a>

### K12 · Compose the sound vocabulary and mix priorities

**Sound designer** · Audio  
**Requires** · [K05](#k05)  
**Scope** · Original audio assets and cue sheet, independent of AudioSynth integration  
**Deliver** · A material and event cue sheet with a small set of auditionable variations.

1. Pair motor strain and scoop bite with load, coupler clank with deposit, spin-up with live power. Separate impact on our armour, confirmed outgoing hit and heavy destruction by timbre and contour.
2. Set priority for danger, confirmation, machinery and ambience. Limit repeated voices, distance tails and simultaneous bass transients. Avoid one alarm per projectile and use a visual equivalent for every cue.
3. Prepare wheel opening, sector focus, disabled and cancel sounds with a quiet bed. Protect offscreen alerts and preserve mute. Audition at low volume and on small speakers.

**Pass when** · Listeners can distinguish delivery, threat and outgoing success. The menu remains quiet while a critical alarm is audible.

**Prove it** · Run a shuffled cue test and inspect a dense mock mix for masking, repetition, clipping and fatigue. Run `python3 .umpire/game.py test Sentry Fire Impact Field` and compare the event log with a captured mix, then repeat muted.

[Task index](#task-index) · Local Umpire ID `462f4aea-1d1e-440f-8e1e-c72557ee0b8e`

---

<a id="k13"></a>

### K13 · Recompose the field HUD around the next decision

**HUD designer** · Interface  
**Requires** · [K05](#k05) · [K07](#k07)  
**Scope** · FieldHUD.gd layout, alert priority and compact command strip  
**Deliver** · A quiet field, an inspection state and an unambiguous offscreen threat response.

1. Wireframe idle, selection, shortage, pending build, simultaneous raid and endgame. Keep spendable credits, power margin, delivered progress, speed, current intent and the field legible. Collapse routine queues and narrative.
2. Preserve Under Fire and Locate while a panel is open. Group repeated hits by target and bearing. Show one leading danger, count others and let the user cycle. Avoid auto-panning and leaking attacker identity.
3. Keep direct commands and shortcuts. Show the real price, short disabled reason or cooldown on focus. Separate inspection from strategic planning. Audit contrast, safe areas, enlarged text and muted use.

**Pass when** · At narrow and wide sizes the selected unit, pending order, leading warning and map remain usable together. No urgent action needs a tooltip.

**Prove it** · Compare six HUD states at 320, 450, 768 and 1440 widths. Trigger a second threat over a build preview and return to it. Run `python3 .umpire/game.py test Match Galaxy Squad Field Opening Arsenal` and the input matrix in Command-wheel.md.

[Task index](#task-index) · Local Umpire ID `b268d587-7caa-4bca-bef6-9634b78de4a0`

---

<a id="k14"></a>

### K14 · Design the brass command wheel at actual play size

**Interaction designer** · Interface  
**Requires** · [K03](#k03) · [K05](#k05)  
**Scope** · Command-wheel.md, original glyphs and static component layouts  
**Deliver** · Desktop and thumb designs for eight stable sectors, focus, disabled and confirmation states.

1. Use the existing brass command and survey marks as the source family. Draw a dark local annulus, broken brass rim, mineral focus notch and one short hub line. Keep the battlefield visible around the selector.
2. Apply the compass in Command-wheel.md. Demonstrate a crawler with cargo, a mixed squad, an offline plant, no selection and a destroyed selection. Hold sector positions stable and make cancellation obvious.
3. Measure reach, contrast and minimum targets in portrait, landscape, enlarged type and Motion Off. Provide a two-column equivalent for severe space constraints and a keyboard-only focus order.

**Pass when** · Reviewers find the relevant sector without reading a ring of paragraphs. Buttons have text or accessible names, shape cues and visible focus.

**Prove it** · Print or display the comps at real size. Trace a thumb sweep and an eight-way keyboard pass. Record target widths and text contrast. Use the six matched scenes in README.md, with grayscale crops, muted real-time clips, both bearings and Motion Off.

[Task index](#task-index) · Local Umpire ID `6da89def-f34e-4935-b289-98e80cc849ed`

---

<a id="k15"></a>

### K15 · Light and surface the Kharos basin

**Environment artist** · Planet  
**Requires** · [K08](#k08) · [K09](#k09)  
**Scope** · KharosTerrain.gd presentation, Regolith.gdshader base layers and shared surface masks  
**Deliver** · A basalt horizon, eroded terrace, bright seam and tactile scale under a consistent sun.

1. Author dune direction, cliff strata, sunward wear and lee-side deposits at three scales. Reserve strong specular sparkle for ore faces. Break repeating patterns at play distance.
2. Use contact darkening and short projected shadows to seat vehicles and stacks. Separate near rock edges, working ground and distant haze. Keep build bounds, deposit pick area and ownership clear.
3. Integrate the shared history mask with graded surfaces, carved rims and dust. Blend detail by projected size. Keep ore, chassis and warning contrast at storm onset, reversed bearing and overview.

**Pass when** · Players recognise shelf versus shortcut, buildable ground, ore and live units without labels. No visible tile seam, popping or floating contact.

**Prove it** · Match six reference views at three distances and both bearings, then pan and orbit slowly across every material transition. Run `python3 .umpire/game.py test Galaxy Biome Arsenal Planet PlanetEvents Survey` and compare navigation, camera and sight on two seeds.

[Task index](#task-index) · Local Umpire ID `14d675ad-586c-46ee-9dff-292c209c119b`

---

<a id="k16"></a>

### K16 · Make the route choice pay off in the economy

**Economy designer** · Mining  
**Requires** · [K08](#k08) · [K11](#k11)  
**Scope** · HarvesterAI.gd economic policy, RivalIndustry.gd and mining orders  
**Deliver** · Two supportable opening plans with different yield, travel and danger.

1. Measure a complete round trip from refinery to seam and back. Tune distance, exposure and contention before changing extraction constants. Use real path and load costs, including outage and queue time.
2. Give a selected crawler an explicit valid seam order where needed and honest feedback for blocked, empty and unknown ground. Distinguish mined ore, carried ore, credited delivery and final reserve.
3. Let manual orders persist within existing rules. Make assisted and rival decisions use only known routes and the same costs. Cover lost plant, second depot and the last 60 simulated seconds.

**Pass when** · Each route wins in at least one reproducible condition. No ore is credited twice, lost to a redirect or scored before unloading.

**Prove it** · Compare predicted and measured trips for uncontested and raided runs. Reorder, pause, exhaust a seam and unload exactly at deadline. Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` and compare the ore and credits ledgers.

[Task index](#task-index) · Local Umpire ID `86f147f0-c1c7-44fa-8ae4-cc33e321c06f`

---

<a id="k17"></a>

### K17 · Give travelling machines weight and contact

**Vehicle animator** · Motion  
**Requires** · [K06](#k06) · [K08](#k08) · [K10](#k10)  
**Scope** · UnitBase.gd and UnitRenderer.gd locomotion, contact sockets and reduced motion  
**Deliver** · Distinct unloaded, laden, braking, turning and airborne movement at play distance.

1. Drive wheel roll and dust from real ground displacement. Tune acceleration, turn anticipation, braking and settling by chassis. Keep authoritative positions and projected selection aligned.
2. Follow slopes at axle contacts. Add restrained suspension travel, tread compression and loaded body pitch. Clear prior travel on relocation, lift, landing, load and formation regroup.
3. Use projected size to simplify articulation. Preserve trajectory, facing and target footprint at 4× and Motion Off. Exercise flight altitude and liftoff with current picking behaviour.

**Pass when** · No skating, snapping on normal turns, airborne tracks, clipping or misleading hit position. Heavy and light vehicles read differently.

**Prove it** · Compare side, overhead and reversed clips of identical routes, including a full load, hard stop, lift and drop. Check formation spacing. Run `python3 .umpire/game.py spacing` and repeat with `--fast`. Check steering, body clearance and contact in real-time clips.

[Task index](#task-index) · Local Umpire ID `3dc757d0-0519-4b9e-a4cb-763d42333477`

---

<a id="k18"></a>

### K18 · Make enemy pressure readable and fair

**Combat systems designer** · Combat  
**Requires** · [K08](#k08) · [K11](#k11) · [K16](#k16)  
**Scope** · CombatUnitAI.gd and encounter rules after economy integration  
**Deliver** · A scouting and raid sequence that responds to the player’s defence.

1. Build an isolated repeatable hostile encounter using normal vision and attack rules. Use visible approach, target commitment, reaction to interception, retreat or pursuit limits and a recovery window.
2. Differentiate a light raider, line fighter and heavy threat by objective, reach and vulnerability. Give each a counter using existing orders. Preserve treaties, ceasefire and the ordinary peaceful opening.
3. Test an undefended crossing, convoy escort, early retreat, refinery loss and reinforcements. Avoid camping a spawn or chasing hidden units. Report what the player could have known at commitment.

**Pass when** · A warned player has time to choose a response. An escort can save freight at an opportunity cost. A failed attack leaves a recovery option.

**Prove it** · Replay the same contact with three orders, both bearings and both speeds. Log warning, commitment, loss and retreat in simulation time. Run `python3 .umpire/game.py test Sentry Fire Impact Field Combat`, then `python3 .umpire/game.py sentry`. Check fog and both hit directions.

[Task index](#task-index) · Local Umpire ID `18cb25dd-ab98-464e-8863-b2b8acefdc57`

---

<a id="k19"></a>

### K19 · Connect the wheel to live play and every exit

**Field input integrator** · Controls  
**Requires** · [K06](#k06) · [K07](#k07) · [K13](#k13) · [K14](#k14)  
**Scope** · RelayField.gd input focus, FieldHUD.gd wheel host and CommandBar.gd intent adapter  
**Deliver** · A fully operable hold, toggle and tap selector with safe time restoration.

1. Implement the proposed opening control after a conflict check. Enter focus once. Capture the pointer, apply a centre dead zone and sticky angular boundaries. Provide keyboard navigation and a touch button.
2. Release on a valid sector to arm a target or present the matching action. Require a separate commit for orders or spending. Reject invalid or changed selections. Swallow the release that closed the selector.
3. Exercise Escape, centre return, lost focus, touch interruption, orientation change, defeat, nested pause and load. Restore prior preview, squad and speed on cancel. Keep direct access fast and independent.

**Pass when** · No click-through, stuck slowdown, lost preview, accidental order or unrequested spend across the complete transition matrix.

**Prove it** · Run the Command-wheel.md scenarios at pause, 1×, 2× and 4× with pointer, keyboard, touch and reduced motion. Compare direct orders. Run `python3 .umpire/game.py test Rush Frontier Field Opening Planet` and add a focused clock and cancellation regression.

[Task index](#task-index) · Local Umpire ID `2172929e-19ed-4813-8409-f43e6db8d12c`

---

<a id="k20"></a>

### K20 · Make a placement decision legible before payment

**Construction systems designer** · Building  
**Requires** · [K07](#k07) · [K08](#k08) · [K09](#k09) · [K13](#k13)  
**Scope** · GridBuilder.gd placement, cost validation and placement overlay adapter  
**Deliver** · A site preview that explains grade, cost, power and access before commitment.

1. Preview footprint, orientation, current and projected power, exact debit and a practical approach lane. Show the first blocking cause through outline, symbol and short text. Avoid hidden-world information.
2. Compare a protected geothermal and refinery layout with forward industry and a turret. Let the player inspect a trade-off without paying or grading. Distinguish advice from true placement restrictions.
3. Revalidate occupancy, access rules, credits and power when placing. Preserve cancel and camera gestures. Emit one construction start event and one debit on success. Never commit from the wheel release.

**Pass when** · Legal previews match the built footprint. Blocked sites explain why. Camera moves, rejected placements and cancel leave history and funds unchanged.

**Prove it** · Exercise slab, slope, blocked apron, competing spend, existing preview, low power, touch rotation, cancel and re-placement. Run `python3 .umpire/game.py test History Industry Field Opening Economy` and reconcile placement, cancellation and repair transactions.

[Task index](#task-index) · Local Umpire ID `c3c99ff5-abb8-45fb-93f7-bc791db648dc`

---

<a id="k21"></a>

### K21 · Stage the rise and repair of a working refinery

**Industrial animator** · Building  
**Requires** · [K10](#k10) · [K15](#k15) · [K20](#k20)  
**Scope** · BuildingBase.gd, RelayModels.gd construction and Paving.gdshader  
**Deliver** · A readable sequence from bare ground through commissioning, damage and repair.

1. Grade a pad within the footprint, push a lip to the downslope edge and leave a service apron. Stage survey marks, supports, intake, twin stacks and the first powered pulse on actual build progress.
2. Make the geothermal source and turret visually distinct. Separate waiting for power from under construction using motion, local lights and shape. Keep output, shadow and contact aligned as geometry appears.
3. Show partial damage, shutdown, repair, destruction and rebuild. Localise dust and venting to sockets. Preserve worn ground after removal. Keep stable loaded mid-build and Motion Off states.

**Pass when** · A still identifies unfinished, unpowered, operating, damaged and repaired facilities. Production begins on the correct tick with no double reward.

**Prove it** · Match early, middle, late and complete saves to uninterrupted builds. Cut power and restore it during production. Review at both bearings. Run `python3 .umpire/game.py test History Industry Field Opening Economy` and reconcile placement, cancellation and repair transactions.

[Task index](#task-index) · Local Umpire ID `99368986-c48a-463e-9b15-27796b0d63f1`

---

<a id="k22"></a>

### K22 · Show the seam changing with every extraction

**Mining animator** · Mining  
**Requires** · [K09](#k09) · [K15](#k15) · [K16](#k16) · [K17](#k17)  
**Scope** · Crawler tool pose, deposit renderer and mining history consumer  
**Deliver** · A single readable cycle of approach, bite, removal, cargo transfer and departure.

1. Orient the scoop toward actual material. Brace, engage, fracture, lift, transfer and settle in phase with each extraction event. Use load height and chassis pitch to show the outbound return.
2. Lower the working face locally with shallow relief, expose fresh silica, form a tailings fan and leave turning ruts. Keep a pickable crystal until the last recoverable unit. Show a spent patch distinctly.
3. Align visual targets with real hit tests, including side lobes and thin central edges. Coordinate with the existing crystal-edge issue. Respect scouting, history limits, interruption, resume and shared reserves.

**Pass when** · The seam recedes with removed ore. A partial haul looks different from depletion. Every visible live crystal sample targets the intended resource.

**Prove it** · Sample centre, edges and branch picks across zooms, interrupt midway, load the checkpoint and compare the final bite with the ore ledger. Run `python3 .umpire/game.py test History Impact Fire Vision Industry` and compare a pre-event, post-event and reloaded tile.

[Task index](#task-index) · Local Umpire ID `6d4fc258-8bd3-430f-9e72-20525def65d9`

---

<a id="k23"></a>

### K23 · Choreograph the return, queue and credited unload

**Freight integrator** · Mining  
**Requires** · [K16](#k16) · [K17](#k17) · [K21](#k21) · [K22](#k22)  
**Scope** · HarvesterAI.gd docking, refinery sockets and delivery feedback  
**Deliver** · Loaded haulers physically return to an intake and visibly settle their cargo.

1. Define approach, wait, berth, transfer pulse and exit using available lanes. Stagger multiple crawlers. Communicate a blocked or destroyed intake and keep the cargo visible while rerouting.
2. Synchronise a short coupler action, dock lights, cargo emptying and one legible delivery receipt with the real unload. Keep the receipt distinct from extraction and loot credits.
3. Handle a power cut, stolen cargo, interrupted transfer, active airlift and last-second turnaround. Check simultaneous arrivals and duplicate signals after save/load. Keep AEGIS and manual routing consistent.

**Pass when** · Every receipt reconciles with the ledger. A convoy of three can dock, clear the lane and recover from losing one refinery without deadlock.

**Prove it** · Replay three crawlers, plant failure and a deadline tie. Compare delivered, carried, seized and remaining quantities before and after reload. Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` and compare the ore and credits ledgers.

[Task index](#task-index) · Local Umpire ID `ff45ad2d-2920-4059-a394-125970b159e6`

---

<a id="k24"></a>

### K24 · Stage each weapon from warning to impact

**Combat animator** · Combat  
**Requires** · [K06](#k06) · [K10](#k10) · [K17](#k17) · [K18](#k18)  
**Scope** · CombatUnitAI.gd presentation events, weapon sockets and projectile visuals  
**Deliver** · A light strike, a heavy round and defensive fire with distinct timing and scale.

1. Pose the firing body to track and brace. Show wind-up, muzzle pulse, recoil and return. Distinguish light rapid fire from a heavy commitment by movement and silhouette before adding particles.
2. Bind the trace and contact point to the true shot resolution. Respect line of sight, range, misses, target movement, airborne altitude and a shooter destroyed mid-flight. Keep a common event ID for hit and audio.
3. Limit trail length and overlap at overview. Retain the directional cue at 4× without postponing damage or adding global hit-stop. Let the strongest exchange dominate a volley.

**Pass when** · Observers can point to shooter, victim and class of shot. A miss never broadcasts a confirmed hit. Damage and visible contact agree.

**Prove it** · Step through shots at moving and airborne targets, replay at full speed and compare event IDs, health and projected contact. Run `python3 .umpire/game.py test Sentry Fire Impact Field Combat`, then `python3 .umpire/game.py sentry`. Check fog and both hit directions.

[Task index](#task-index) · Local Umpire ID `59f901f9-1168-4dab-9fff-81511087ba1e`

---

<a id="k25"></a>

### K25 · Make giving and taking a hit feel different

**Effects and vehicle animator** · Combat  
**Requires** · [K09](#k09) · [K15](#k15) · [K24](#k24)  
**Scope** · UnitRenderer.gd impacts, Vehicle.gdshader and visible battlefield scars  
**Deliver** · Directional reactions on armour, ground, structures and aircraft, from graze to kill.

1. At contact, kick the struck side against suspension, shed material along the impact normal and recover to aim. Scale response by impact and mass. Show outgoing confirmation at the target, incoming danger at the victim and screen edge.
2. Differentiate sand plume and bowl, basalt chips, silica splinters, armour spall and structure breach. Stage heavy loss with failure, collapse, settling dust and a persistent wreck hollow. Align smoke to the damaged socket.
3. Budget by projected area. Keep light fire quiet, bound overlapping effects and offer reduced flash and zero camera kick. Avoid moving the authoritative hitbox, hiding targets, freezing the simulation or disclosing a hidden shooter.

**Pass when** · Players can distinguish a miss, outgoing hit, incoming hit, severe damage and kill at play zoom, including silent and reduced-motion views.

**Prove it** · Review shuffled muted clips in both directions. Flood the same tile, pan away and reload. Check lifetime, fog, hitbox and crater retention. Run `python3 .umpire/game.py test Sentry Fire Impact Field Combat`, then `python3 .umpire/game.py sentry`. Check fog and both hit directions.

[Task index](#task-index) · Local Umpire ID `a0e04b30-1fda-40d1-9eb3-4919b79f22af`

---

<a id="k26"></a>

### K26 · Make the cost of damage and recovery playable

**Recovery designer** · Combat  
**Requires** · [K18](#k18) · [K19](#k19) · [K21](#k21) · [K25](#k25)  
**Scope** · FieldOperations.gd repair and loss response, alerts and structure state integration  
**Deliver** · A useful response to danger and a credible route back after taking damage.

1. Link offscreen direction and existing Locate to the actual victim. Allow an informed response using retreat, hold, airlift where legal, repair, reroute or reinforcement. Explain disabled choices without opening a manual.
2. Show damaged output and repair cost only where rules support them. Synchronise wear, smoke, the fix, restarted operation and lingering scars. Preserve the active order if the threat disappears.
3. Stage loss of the first escort, one hauler and an operating refinery separately. Check resources available to recover, time cost and a fair terminal loss. Give a clear reason and a next attempt lesson.

**Pass when** · A player can save a threatened load, restore production after a recoverable loss or identify why recovery failed. Repairs never duplicate charges.

**Prove it** · Trace one rescue, one rebuild and one failed defence from warning to next delivery or loss, including a warning while building. Run `python3 .umpire/game.py test Sentry Fire Impact Field Combat`, then `python3 .umpire/game.py sentry`. Check fog and both hit directions.

[Task index](#task-index) · Local Umpire ID `0d472f70-2f29-411b-8b45-40541c4057da`

---

<a id="k27"></a>

### K27 · Mix the battle, factory and wheel in context

**Audio integrator** · Audio  
**Requires** · [K06](#k06) · [K12](#k12) · [K19](#k19) · [K23](#k23) · [K25](#k25)  
**Scope** · autoload/AudioSynth.gd and the shared cue dispatch boundary  
**Deliver** · A restrained spatial mix whose accents follow gameplay events.

1. Bind the cue sheet to actual shot, damage, extraction, transfer, power, build and intent events once per event. Use distance and direction without revealing offscreen hidden sources.
2. Duck machinery briefly for urgent danger. Keep sector focus and cancel on wall time. During wheel focus retain a quiet field and danger cue. Stop world sounds during true planning and restore the prior mix on exit.
3. Test muted, mono, low volume, reduced motion, browser resume after focus loss and repeated 4× volleys. Set measurable voice and transient caps using the baseline device.

**Pass when** · A blind listener distinguishes incoming fire from success and delivery. A silent player has equivalent information. No stuck ducking or doubled cues.

**Prove it** · Audit event counts, listen to normal and crowded captures through headphones and small speakers, then repeat silent and mono. Run `python3 .umpire/game.py test Sentry Fire Impact Field` and compare the event log with a captured mix, then repeat muted.

[Task index](#task-index) · Local Umpire ID `1946ccf4-397b-486b-bd74-bec2473ed32d`

---

<a id="k28"></a>

### K28 · Give the camera depth without hiding orders

**Camera and atmosphere artist** · Planet  
**Requires** · [K06](#k06) · [K15](#k15) · [K17](#k17)  
**Scope** · Camera presentation, PlanetEvents.gd visual layer and effect visibility policy  
**Deliver** · An orbit, approach and storm with a stable action plane across scale changes.

1. Compose near outcrops and low dust, a sharp playable plane and far strata fading toward the skyline. Use parallax, cast shadows and aerial perspective. Keep full-field blur and constant camera drift out.
2. Give wind an observable direction shared by wakes, vents, loose grit and storm walls. Separate a weather warning from an actual rules change. Scale particle coverage and contrast with height.
3. Preserve point-under-cursor zoom, two-finger camera gestures, selection and pending targets. Fade obstructions where useful. Limit shake to exceptional nearby events and honour Motion Off.

**Pass when** · Camera moves preserve the intended target. A storm adds depth while the route, aiming ring, unit and critical warning stay legible.

**Prove it** · Replay a slow orbit and quick pinch at 17, 34, 52, 86 and 144 m where supported. Compare picking before and after the move in both bearings. Run `python3 .umpire/game.py test Galaxy Biome Arsenal Planet PlanetEvents Survey` and compare navigation, camera and sight on two seeds.

[Task index](#task-index) · Local Umpire ID `a077aa74-494c-4ce4-ae7d-c09884b5007a`

---

<a id="k29"></a>

### K29 · Teach one action at a time and defer the rest

**Onboarding designer** · Interface  
**Requires** · [K13](#k13) · [K19](#k19) · [K20](#k20) · [K23](#k23) · [K26](#k26)  
**Scope** · FieldAdvisor.gd prompts and Practice Range or equivalent safe lessons  
**Deliver** · A short optional route from placement to the first successful response under fire.

1. Teach a single cue at the first safe opportunity. Let the player open and cancel the wheel, place a facility, see cargo become standing and answer a staged warning without penalty.
2. Offer a brief optional example during inspection. Put repair comparison, build chains and detailed instructions in deliberate planning or reference. Keep radio and long explanations out of immediate danger.
3. Stop prompts immediately on contact. Resume only if the step remains relevant. Suppress mastered and dismissed cues. Cover keyboard, touch, accessible list and direct paths without requiring wheel use.

**Pass when** · A newcomer succeeds without modal reading while under fire. A returning player can skip the teaching sequence and complete the same actions directly.

**Prove it** · Trace first and repeat runs with an interruption at each prompt. Record first success, dismissals and incorrect assumptions. Use the player trial sheet in README.md. Record unassisted first attempts before showing the intended path.

[Task index](#task-index) · Local Umpire ID `37267e20-760e-4984-9d37-92d75dc6a8f5`

---

<a id="k30"></a>

### K30 · Integrate one uninterrupted landing through settlement

**Field integration lead** · Integration  
**Requires** · [K19](#k19) · [K21](#k21) · [K23](#k23) · [K26](#k26) · [K27](#k27) · [K28](#k28) · [K29](#k29)  
**Scope** · Shared scene wiring, Kharos fixture, save and settlement integration  
**Deliver** · One identified candidate with a reproducible peaceful path and a contested branch.

1. Merge in order of ownership. Resolve the common time, intent and event contracts first. Connect the protected and exposed routes, first delivery, raid, recovery and last haul without scripted hand-offs.
2. Run manual, assisted and Full Auto from a fresh start through settlement. Cover pause, reload during build or return, supplied attack and an ordinary peaceful campaign. Check another destination as a regression control.
3. Freeze the candidate identifier, fixture, input traces and settings. Capture uninterrupted play at 1× and stress at 4×. Give the same candidate and reproduction sheet to all four independent reviews.

**Pass when** · No step needs console intervention on the player path. Final standing, surviving assets, visible ground and outstanding orders match the recorded run.

**Prove it** · Reconcile the six agreed moments, event counts and settlement. Reopen each checkpoint and play forward on the unchanged candidate. Run `python3 .umpire/game.py all`, the applicable targeted checks and the integrated playthrough in README.md. Identify the exact candidate.

[Task index](#task-index) · Local Umpire ID `48dae6ca-2b98-49a9-a147-f8aec8c8ad19`

---

<a id="k31"></a>

### K31 · Challenge balance, replay value and save integrity

**Systems QA lead** · Evaluation  
**Requires** · [K30](#k30)  
**Scope** · Independent economy, AI, visibility and persistence report  
**Deliver** · A counterexample search against a dominant opening or unwinnable recovery.

1. Cross two routes, two pressure states, three control modes and two seeds. Pair equivalent starts. Record round-trip time, delivered value, escort cost, losses, idle power, recovery and result. Separate scripted from organic encounters.
2. Compare no defence with escort and withdrawal. Explain when each route wins. Investigate scripted AI knowledge, blocked paths, endless standoffs, free repairs, duplicated delivery and exploitation of wheel time.
3. Interrupt a save at construction, active extraction, transport, combat and last unload. Check old and new saves, unseen changes, non-Kharos behaviour and all three crews’ accounts.

**Pass when** · Each route has a documented advantage under a defined condition, accounting balances and no reproducible progress blocker or fog leak remains.

**Prove it** · Attach the 24-run matrix, divergent replays and a save comparison. Escalate a dominant or only viable line for tuning. Run `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` and compare the ore and credits ledgers.

[Task index](#task-index) · Local Umpire ID `8a499d14-0e36-4f37-a2c1-de302a2217d6`

---

<a id="k32"></a>

### K32 · Judge visual storytelling and motion at game speed

**Independent art and animation reviewers** · Evaluation  
**Requires** · [K30](#k30)  
**Scope** · Paired captures, blind annotations and ranked defects  
**Deliver** · A time-coded critique of the playable scene under normal and difficult conditions.

1. Randomise baseline and candidate crops. Test orientation, route and silhouette within a short glance, then recognise the five machine states and three kinds of ground history.
2. Review uninterrupted 1× and 4× action before slow motion. Annotate contact, slide, recoil, effect overlap, camera stability, delivery timing and disabled motion. Include storm, edge alerts and both bearings.
3. Check whether viewers can reconstruct where a base stood, which seam was worked and where a fight ended after smoke clears. Flag mismatches and rate their effect on decisions before cosmetic polish.

**Pass when** · At least four of five independent viewers read each critical cue from unlabelled gameplay. Every failure has a frame or clip and a proposed owner.

**Prove it** · Use the six matched scenes, masked descriptions and separate scores for geography, machines, transfers and hit direction. Use the six matched scenes in README.md, with grayscale crops, muted real-time clips, both bearings and Motion Off.

[Task index](#task-index) · Local Umpire ID `294509da-c7bf-4d39-83ed-55f47a3d5257`

---

<a id="k33"></a>

### K33 · Measure frame pacing and access on real hardware

**Performance and accessibility QA** · Evaluation  
**Requires** · [K30](#k30)  
**Scope** · Timing traces and device matrix independent of art captures  
**Deliver** · Comparable real-device evidence for the busiest play and most constrained controls.

1. Use the K01 device set and identical inputs. Warm up, then collect three independent runs per critical condition. Report median, p95, p99, worst repeatable hitch, memory growth, input response and browser version.
2. Exercise dense volleys, simultaneous building and mining, storms, hold and toggle, backgrounding and rotation. Verify mouse, keyboard only, touch on a physical phone, safe insets, enlarged text, mute and Motion Off.
3. Check high contrast, colour-independent cues and usable target sizes. Identify a quality fallback that drops cosmetic cost first. Label absent hardware and unsupported paths unverified.

**Pass when** · Agreed frame and control targets hold on recorded devices, with no critical input obstruction, unintended command or cumulative slowdown.

**Prove it** · Attach traces and real-device recordings for the same candidate. Separate emulation, capture overhead and physical results. Use the device protocol in README.md, plus `.umpire/game.py battle` and `battle --fast`. Use separate unrecorded frame traces.

[Task index](#task-index) · Local Umpire ID `5529e35c-89a5-4164-9c77-51806bcb977f`

---

<a id="k34"></a>

### K34 · Test the wheel and the landing with new players

**User researcher** · Evaluation  
**Requires** · [K30](#k30)  
**Scope** · Independent observation sessions and anonymised timing sheet  
**Deliver** · Evidence that players can decide quickly, recover safely and explain why they won.

1. Recruit eight fresh players, with at least four touch and four pointer users. Counterbalance strip-first and wheel-first tasks. Keep the first attempt uncoached. Test the direct path separately.
2. Ask for a safe build and cancel, a useful delivery, an answer to a hit, a recovery and a final explanation. Time from cue to correct choice and commit separately. Include mixed selection and a disappearing target.
3. Probe whether slowdown felt controllable, what changed the ground and why a route was chosen. Record incorrect guesses and repeat a task after a gap. Keep formative results distinct from statistical claims.

**Pass when** · At least seven of eight complete each core task unassisted. There are zero unintended purchases or attacks. Subgroup failures stay visible.

**Prove it** · Publish counts, raw selection times, misfires and reasons, plus a counterbalanced comparison with direct controls. Use the player trial sheet in README.md. Record unassisted first attempts before showing the intended path.

[Task index](#task-index) · Local Umpire ID `39db0199-b359-4192-a350-761baf823e09`

---

<a id="k35"></a>

### K35 · Fix the largest observed failures and repeat the trials

**Integration lead with discipline owners** · Integration  
**Requires** · [K31](#k31) · [K32](#k32) · [K33](#k33) · [K34](#k34)  
**Scope** · Only the implicated surfaces and their regression checks  
**Deliver** · A new candidate with a traceable decision for every failed gate.

1. Rank issues by player harm and reproducibility. Resolve lost commands, fog disclosures, save loss and incorrect settlement first. Then address unreadable choices, frame drops, weak movement and cosmetic defects.
2. Group independent fixes by writer. Keep the original capture and failing test. Require a second review of the affected moment and rerun all linked controls or economy checks. Drop decoration that harms legibility.
3. Freeze a new build identifier. Repeat affected player trials with fresh observers where learning would bias results. Recollect comparative performance and matched art evidence on that same build. Keep failures open.

**Pass when** · Every blocking finding is demonstrably resolved on the final candidate. All remaining risks have an owner, evidence and explicit disposition.

**Prove it** · Compare old and new results for K31–K34 by build. Re-run the complete gameplay check after the last integration change. Run `python3 .umpire/game.py all`, the applicable targeted checks and the integrated playthrough in README.md. Identify the exact candidate.

[Task index](#task-index) · Local Umpire ID `28ee6452-4401-4a6f-b01e-981943e3d5ec`

---

<a id="k36"></a>

### K36 · Decide whether Kharos meets the quality bar

**Game director and producer** · Evaluation  
**Requires** · [K35](#k35)  
**Scope** · Final evidence index, handoff and decision record  
**Deliver** · A human go, revise or hold decision for the one-planet experience.

1. Package a short uncut sequence, matched before and after captures, all review sheets, actual device timings and the precise inputs needed to reproduce a questionable moment.
2. Review visual identity, movement, command confidence, meaningful strategy, battle response, performance and accessibility separately. Require one integrated candidate. Do not average away a failed pillar.
3. Record accepted strengths, blockers, unresolved risks and the decision about Kharos alone. Keep rollout to other planets, publishing and ongoing automation outside this decision.

**Pass when** · The verdict is attributable to a human reviewer. Every quality claim has supporting evidence, and unknowns remain explicitly unverified.

**Prove it** · Walk the milestone criteria with the evidence index and record go, revise or hold. Missing critical evidence means hold. Record a named reviewer, candidate, scope, decision and open questions in the decision log. No automatic approval.

[Task index](#task-index) · Local Umpire ID `44f002d9-b505-458e-ad4b-218154273d68`
