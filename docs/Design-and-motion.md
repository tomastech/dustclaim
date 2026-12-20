# DUSTCLAIM design and motion

Use this guide with the [Umpire project profile](../.umpire/project.md). It describes the artistic direction, the current implementation and how to judge a change. Check the owning files when the implementation changes.

**The test of a landing is whether a player cares about bringing a loaded crawler home.** At command distance, can they find the seam, see the load, read a threat, choose a response and understand the result? After the smoke clears, can they tell where work and fighting took place?

## Start with one playable moment

1. **Name the choice.** For example, “Divert the loaded crawler or send the Vanguard to intercept.” Record the cost of each option.
2. **Find the weakness.** Watch a real attempt at play speed. Record the first ambiguous frame, false input or consequence the player misses.
3. **Choose a comparison.** Pin the build, seed, save, unit, camera bearing, zoom, input, speed, motion setting and lighting. Capture the original interaction.
4. **Change the cause first.** Correct an inaccurate target, late warning, sliding wheel or conflicting order before decorating it. Keep working shortcuts.
5. **Repeat and challenge.** Replay the same attempt, its cancellation and a failure. Change bearing, speed or input. Verify the resulting game state.
6. **Judge the complete exchange.** Compare matched evidence. Fix the largest remaining player-visible problem in scope, then repeat the relevant checks.

A useful brief names the **player decision**, **cue**, **mechanism**, **consequence**, **counterplay**, **recovery**, **evidence** and **failure condition**. Use these terms in task descriptions and reviews.

## Visual language

**Cassette-Punk Desert Industrial** combines faceted geology, heavy field machinery and precise brass instruments. Start with a clear silhouette. Place functional detail at joints, vents, cutters and cargo bays. Keep the brightest local accents for active information. Preserve distinct planet identities.

| Term | Direction for the artist and engineer | Check at play size |
| --- | --- | --- |
| Silhouette | Keep the crawler’s low jaw, the Vanguard’s gun deck, the Bastion’s wide stance and the refinery’s twin stacks distinct. | Recognise role and facing with names hidden. Check both bearings and a crowded group. |
| Value grouping | Group sand, basalt, painted hulls, bright ore and UI by lightness. Keep shadows attached to their casters. | Inspect a grayscale view. Preserve ownership and damage with shape, livery, marks and labels. |
| Material response | Use worn enamel, graphite, steel, a bright mineral face and a small set of working lights. Concentrate wear where work occurs. | A worn machine keeps faction paint. Repair removes damage wear. Persistent soil marks remain legible. |
| Contact | Put wheels, plinths, tools and wreckage on the sampled surface. Use local shadow, compression or dust where force transfers. | Orbit a slope. Check ground, silhouette, targeting and shadow together. Watch for hover and clipping. |
| Depth | Let nearby rock overlap the frame edge. Keep the work plane sharp. Reduce contrast on distant ridges through atmospheric perspective. | Pan and reverse the bearing. Parallax should clarify distance. Haze must conceal unknown terrain and preserve known threats. |
| Visual priority | Give the decisive hit, loss or urgent response priority over repeated light fire, ambient dust and general notifications. | Pause the busiest frame. Identify the selected unit, immediate threat and available response. |

Start from the [model specifications](../scripts/world/MODELS.md), [terrain contract](../scripts/world/TERRAIN.md), [freight blueprint](Freight.md) and [orbital artwork](Orbital-art.md). The model guide owns dimensions, pivots, collision guides and triangle budgets. A tile is 2 × 2 m. Preserve the ground origin, shared `SilicaTrim` palette and faction swatch 7. Keep moving parts separate at real pivots. Check the asset and procedural fallback. Follow the profile’s bake and import steps when geometry changes.

### Camera review

- **Close detail, around 17–18 m.** Check tire roll, scoop contact, muzzle sockets, transfer points, cut edges and assembly joints. Compare a moving and stopped pose.
- **Command distance, 34–54 m.** Judge the design here first. Follow a hauler through a fight. Verify faction, load, heading, recoil, priority and the next legal order.
- **Overview, 86–108 m.** Reduce small moving details. Preserve formation spacing, route, danger direction and operational state. Check that overlays remain anchored and selectable.
- **Environmental stress.** Repeat in a storm, under fog of war and from the opposite bearing. Check camera gestures during a pending placement. Keep the target under the pointer. Confirm aircraft picking above a ground unit.

Use the actual fixture distances for measurements. A close-up can explain a defect that a player sees at play distance. It cannot establish readability at that distance.

## Motion language

| Phase | Meaning | Example |
| --- | --- | --- |
| Anticipation | Show what will move and in which direction, within the actual wind-up. | Slew the gun deck or align the jaw with remaining ore. |
| Commitment | The action becomes real under the simulation rules. | A weapon fires, a placement is accepted or a load enters the intake. |
| Contact | Synchronise position, light, sound and the authoritative event. | A shot lands on a moving hull. A rigid module seats and displaces dust. |
| Follow-through | Continue motion in the direction of force. Different mass changes the response. | The barrel recoils, the struck hull compresses and ejecta travel downwind. |
| Recovery | Return to aim, travel or idle. Allow legal interruption throughout. | Suspension settles. A turret tracks again. A new order breaks the loop cleanly. |
| Aftermath | Make the changed state readable after short effects expire. | Show a full bin, missing seam, repaired panel, crater or wreck. |

**Timing and space.** Keep authoritative movement, damage, scoring and reloads on simulation time. Give interface input an immediate response. Keep physical effects attached to their world positions. Reserve screen space for instruments and readable markers. Check the same event at 1× and 4×. Inspect the clip in real time before advancing by frames.

### Existing implementation anchors

These are current engineering contracts. Read the owner before changing a number or introducing a second timer.

| Mechanism | Existing rule | Defect to catch |
| --- | --- | --- |
| Assembly | [RelayModels](../scripts/world/RelayModels.gd) seats the base at start. The next modules begin at 20%, 50% and 78%. Each descends 0.56 m over 6.5% of the build duration with quadratic acceleration. | Dust before contact, an early operating state, or an assembly replay on load. |
| Running gear | [UnitBase](../scripts/world/UnitBase.gd) measures actual left and right travel. [Vehicle shader](../scripts/world/Vehicle.gdshader) rotates the tire, marks and normals around local pivots. | Skating, identical wheel travel through a turn, a free spin during pause, or a jump after lift or reload. |
| Incoming force | The unit converts the source direction into chassis space. The Bastion uses 0.6 of the standard response. The rig absorbs impact while steering and targeting keep their true positions. | A sideways kick from a frontal hit, a hitbox displaced by recoil, or a light strike masking the decisive hit. |
| Combat feedback | [CombatUnitAI](../scripts/world/CombatUnitAI.gd) uses `HIT_TIME = 0.40` on its visual clock. Shot reactions receive simulation delta divided by `min(speed, 2)`. | At 4×, distinguish compressed feedback from an unintended change to weapon damage, reload or AI speed. |
| Terrain history | [FieldHistory](../scripts/world/FieldHistory.gd) records observed events. [RegolithHistory](../scripts/world/RegolithHistory.gd) bounds records at 256 sites, 100 mines, 128 scars and 4,096 rut samples. | Revealing a hidden rival, erasing a major wreck with light fire, or diverging saved and displayed ground. |

**Motion Off** preserves essential state and orientation. Provide a stable substitute for shake, settling, animated wakes and repeating effects. Never require audio, animation or colour alone to recognise a threat. Keep pause, AEGIS suspension and the user’s selected speed independent.

## Direct each interaction

| Moment | What the player should see, hear and decide | Failure or recovery to test |
| --- | --- | --- |
| Build | Show footprint, legality, price and the effect on power. A real foundation grades the worksite. Seat the intake and stacks before operation. Give contact a short mechanical accent. | Cancel leaves no mark or debit. Compare a blocked site, outage, interruption, repair and rebuild. |
| Mine | Turn the scoop to the real seam. Align, bite, shed chips, transfer and settle. Recede the working face and leave an exhausted cut. Make the load readable from the chassis and bin. | A partial deposit stays targetable. A depleted deposit stops taking orders. A hidden rival cannot update the player’s knowledge. |
| Haul | Compare empty departure with loaded return. Preserve paired wheel marks near the seam. Distinguish mined, carried, seized and delivered resources. Credit standing at successful refinery unload. | Lose the intake, reroute, recover and deliver near cutoff. Confirm a single receipt and correct standing across reload. |
| Deal a hit | Identify the firing unit through aim, muzzle discharge and recoil. Track the true contact point. Let a quieter armour sound and a local cue confirm actual damage. | A miss has no hit confirmation. Track moving freight and aircraft. Repeat with the target leaving sight. |
| Receive a hit | Show direction at the struck side, brief compression, recoverable health loss and urgency. Keep one grouped offscreen warning and a useful Locate action. | Open Build during danger. Preserve selection and existing orders. Mask any unseen attacker. Test rescue, retreat and failure. |
| Lose a unit | Let the strongest exchange dominate. Project flame and sparks from the wreck with wind. Settle mass on the surface. Keep the kill mark separate from physical debris. | Orbit a frozen wreck. Physical debris stays in world space. A last-sensor loss may retain a marker without disclosing hidden fire. |

### Ground and gameplay

Show three distinguishable histories after dust clears. A foundation leaves a graded shoulder and seams. Mining removes material, raises a rim and leaves a return track. A battle leaves directional burns, impact relief and wreck evidence. Use the existing height sample for rendering and ground contact. Basalt retains a level building surface. Preserve the difference between visual relief and a traversability or cover rule.

For game design, test a decision with at least two credible responses. For example, compare escorting a loaded crawler with withdrawing it. Hold the starting save constant. Measure delivered silica, lost time, repair spend, escort opportunity cost and survival separately. Explain what the player knew at commitment. Check manual intervention, assisted behaviour and Full Auto when the affected system supports them. If one response always wins, examine information, geography and timing before adjusting rewards.

## Instruments and attention

Keep the original brass-rimmed marks. [FieldHUD](../scripts/world/FieldHUD.gd) owns field composition. [CommandBar](../scripts/world/CommandBar.gd) owns command presentation. Use the matching constants, existing labels and cooldown sources. Check [field marks](../assets/textures/field_marks.svg), [command marks](../assets/textures/command_marks.svg) and [survey marks](../assets/textures/survey_marks.svg) before drawing another symbol.

| Surface | Existing vocabulary |
| --- | --- |
| Typography | `FACE` uses Chakra Petch Bold. `MONO` uses JetBrains Mono. Use the existing display and telemetry hierarchy. |
| Field | `GLASS #10151def`, `CREAM #fff2d9`, `MUTED #cebba0`, `MINT #87e4c9`, `SKY #e8c28c`, `ORANGE #ffab55`. |
| Commands | `NIGHT #0d1119f7`, `PAPER #fff4df`, `GOLD #ffd288`, `MINT #81ead0`, `ICE #b0d7fa`, `HOT #ff7967`, `DIM #aaaeb8`. |
| Placement | Match controls at the top. Selection, health and field orders beside the portrait. Production with its queue. Anchor warnings clear of both. |

Use [Ahmed Salama’s four attention states](https://uxdesign.cc/pacing-the-flow-of-information-in-aaa-games-ad68f0745627) to place information. Match the available reading time to the player’s situation.

1. **Lean in.** Under fire, show victim, bearing, consequence and immediate action. Group repeated alerts. Defer routine teaching.
2. **Lean forward.** On inspection, show cost, readiness, route or one blocking reason. Retain the field context.
3. **Lean back.** Offer deliberate comparisons and production planning. Display the real pause state. Return to the same selection and camera.
4. **Lean out.** Put extended instructions, control settings and reference in a dedicated view. Preserve the order in progress.

**Kharos wheel trial.** On original Kharos IV the optional selector keeps eight stable positions and caps running time at 0.20× while choosing. Release arms an action. A separate input commits a target or spend. Test cancel, stale selection, touch interruption and speed restoration. Preserve direct orders. The [field recipe](../.umpire/fast-paths/kharos-field.json) covers both interfaces. Default adoption awaits player evidence.

## Reference shelf

Open the smallest relevant pair before changing anything. Use these as art references. For acceptance, capture the candidate again at matching settings.

| Question | Existing reference |
| --- | --- |
| Can a player see progress and resume it? | [Bare pad](../build/Assembly-010.png) → [intake](../build/Assembly-045.png) → [stacks](../build/Assembly-060.png) → [reload](../build/Assembly-060-reloaded.png) → [crucible](../build/Assembly-085.png) → [commissioned](../build/Assembly-100.png) |
| What did the work leave behind? | [Untouched](../build/Untouched.png) → [earthworks](../build/Earthworks.png) → [worked seam](../build/Exhausted.png) → [collapse](../build/Collapse.png) → [cleared](../build/Cleared.png) → [reload](../build/Reloaded.png) |
| Can a player distinguish travel from work? | [Loaded tracks](../build/Haul-Loaded.png), [parked](../build/Haul-Parked.png), [return at 1×](../build/Impact-08-return-1x.png), [return at 4×](../build/Impact-08-return-4x.png), [empty](../build/Impact-09-empty.png) |
| Does the hit have direction and a consequence? | [Approach](../build/Impact-01-before.png) → [hit](../build/Impact-02-hit.png) → [loss](../build/Impact-03-destruction.png) → [aftermath](../build/Impact-04-after.png) |
| Can a player recover while building? | [Compact alert](../build/UnderFire.png), [last sensor](../build/LastSensor.png), [damaged](../build/Refinery-Pair.png), [repaired](../build/Refinery-Pair-Repaired.png) |
| Does the sequence work in motion? | [Extraction and crossfire](../build/Dustclaim-Field.mp4), [rescue and aircraft loss](../build/Dustclaim-Locate.mp4), [five wrecks and frozen orbit](../build/Dustclaim-Wrecks.mp4), [stereo contact](../build/Dustclaim-Contact.mp4) |

## Verification after authorised changes

Use the [profile](../.umpire/project.md) for exact prerequisites, scene capture arguments, generated assets, browser setup and escalation to full checks. Use clean test storage. Choose the row for the actual change. The following commands run from the project root.

| Change | First check | Inspect beyond the test result |
| --- | --- | --- |
| Site, mineral, track or visible history | `python3 .umpire/game.py test History Impact Grid Economy Vision Industry` | Check an interrupted build, a nearly spent crystal, a hidden rival and reload. Compare contact against terrain picking. |
| Steering, shot or hit | `python3 .umpire/game.py test Fire Render Combat Orders Convoy Impact` | Check a miss, returning fire, mixed salvos, loss, repair and a moving target at both speeds. |
| Alert or rescue | `python3 .umpire/game.py test Sentry Field Fire Impact Combat` then `UMPIRE_E2E_OUTPUT_DIR=$(mktemp -d) python3 .umpire/game.py sentry` | Locate a threatened unit during Build. Check the original selection, hold order and absence of hidden fire. |
| HUD or field controls | `python3 .umpire/game.py test Match Galaxy Squad Field Opening Arsenal` | Check mouse, direct keys and touch. Use browser `--phone`, `--safe` or `--motion` on a matching export as applicable. |
| Visibility, weather or depth | `python3 .umpire/game.py test PlanetEvents Vision Render` | Use the weather and fog captures. Check the same event at two bearings. Inspect paused Motion Off with `--still`. |
| Delivery or pressure | `python3 .umpire/game.py test Rush Frontier Industry Conflict Economy` | Reconcile cargo, credited delivery, interruption, last haul and an equivalent assisted run. |

### Stress and frame pacing

1. Run `python3 .umpire/game.py spacing` and repeat with `--fast`. Review the longest overlap, closest pair and separation at frames 174 and 360.
2. Run `UMPIRE_E2E_OUTPUT_DIR=$(mktemp -d) python3 .umpire/game.py battle`. Repeat with `--fast`. Add `--storm` to compare weather at the same speed. Use a fresh output directory each time.
3. Check live shots, wakes and hull spacing. The current browser fixture expects zero pairs under two metres at frame 174. It permits up to 12 wake puffs per rover. Motion Off must have zero visible wakes.
4. Compare the same frozen volley with motion on and off, in colour and grayscale. The fixture uses 54 m at 1× and 34 m at 4×. Both include 86 m. Compare like camera settings before attributing a difference to speed.
5. Separate `p95_ms` from `step_p95_ms`, world draw calls from total calls, and capture overhead from normal play. Use the profile’s isolated `--hitches` check for performance changes. Report the actual device and browser. Mark emulated input explicitly.

For shared simulation, input, saves, engine or export changes, follow the full `python3 .umpire/game.py all` procedure. Do not overwrite the live export to collect a reference. Use the existing preview for authorised browser checks. Run the package procedure only when packaging is in scope.

## Review and handoff

For each affected area, record **pass**, **revise** or **unverified**. Keep gameplay, visual hierarchy, motion, audio, input, accessibility and performance separate. A strong art frame cannot compensate for a lost order, a hidden enemy disclosure or an incorrect payment.

| Handoff field | What the next session needs |
| --- | --- |
| Decision | One sentence about what the player can recognise, choose and recover from. |
| Reproduction | Build identifier, source, seed, checkpoint, camera, speed, device, inputs and short steps. |
| Evidence | Comparable before and after frames, a real-time clip for motion, relevant timings and the resulting game state. Identify staged sequences. |
| Critique | The most important defect observed, how it affected a decision, the correction and the repeat result. |
| Limits | Unchecked hardware, missing player feedback, proposed targets and remaining risk. Keep private captures outside shared files. |

**Example of a useful review question.** At 4× with Build open, can the player identify the threatened crawler, locate it and get back to the original order? Check the silent compact view, then repeat with audio. Verify that neither the held order nor the player’s selection changed unexpectedly. Describe the exact event if the team cannot tell where the damage came from.
