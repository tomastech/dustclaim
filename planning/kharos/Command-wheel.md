# Field instruments · HUD and command wheel

**DUSTCLAIM / interaction specification**  
[Director’s plan](README.md) · [Task briefs](Tasks.md) · [Visual layout and task board](Board.html)

The present goal is a single rapid choice while the player can still see the threat. The field stays visible, the clock slows predictably and direct orders remain available. This is a proposed design for K02, K06, K07, K13, K14, K19, K26, K27, K29 and K34. Implementation is paused.

## Design basis

The saved copy of [Ahmed Salama’s *Pacing the flow of information in AAA games*](https://uxdesign.cc/pacing-the-flow-of-information-in-aaa-games-ad68f0745627) describes four levels of attention. Its weapon-wheel example keeps the player engaged in action. Its blacksmith example creates space to inspect an item. A deliberate equipment comparison permits deeper reading, and a separate reference screen can take full attention. The article also shows why the accessibility of a feature should match how often and under what pressure the player needs it.

For DUSTCLAIM, measure how long the player is willing to look away from a moving convoy. The wheel applies the familiar radial selection and slow-time idea. The instrument, iconography, layout, actions and timing below are original proposals. The timing values are tuning hypotheses.

Use the existing brass-rimmed command and survey symbols as the starting point for the wheel. The [instrument design guide](../../docs/Design-and-motion.md#instruments-and-attention) describes how to reuse the marks, labels and cooldowns.

## Four attention states

| Player situation | Information in view | Time, control and sound | Exit and teaching |
| --- | --- | --- | --- |
| **Lean in** · a crawler is hit | Victim, direction, current order, one urgent consequence and fast orders. A focused wheel sector shows one verb, one reason or value and a symbol. | Field at the chosen speed. Wheel caps running play at 0.20×. Keep the world visible and danger audible. Wheel owns the active gesture. | Pick or cancel in one gesture. No reading assignment or auto-opening panel during danger. Preserve familiar direct keys. |
| **Lean forward** · inspect a pad, route or machine | Projected cost and power, status, range or cargo. One anchored detail card with a legible target preview. | Live time at chosen speed unless already paused. Pointer belongs to the preview. Keep field sound and a grouped warning. | Cancel to the exact previous selection. Offer one optional example at a safe moment. |
| **Lean back** · compare production and plans | Side-by-side options, queue, forecast effect, dependencies and next action. World remains visible but quiet. | Explicit strategic view pauses simulation where supported. Dedicated panel focus, reduced world mix and clear paused indicator. Preserve live status on any panel that still runs. | Return to the same camera and speed. A short optional sequence can show how a chain works. |
| **Lean out** · learn, configure or review | Reference, long explanations, control remapping, settings, deeper lore and session recap. | Dedicated paused view. Menu audio respects mute. Give the page room for navigation, search and larger type. | Return through the previous panel without changing a field order. Detailed walkthroughs belong here. |

**Practical audit.** Time how long each common action takes from its natural starting point. A high-frequency response buried in planning moves towards the field. An infrequent explanation competing with a danger warning moves into inspection or reference. Repeat the audit after remapping. Keep strategic terminal, chart, AEGIS controls and existing specialist paths available.

## Arrange the field before drawing the wheel

| Region | Normally visible | On demand | During a threat |
| --- | --- | --- | --- |
| Upper left | Home, credits, net power and a short delivered progress readout | Explain reserve versus cargo, exact income and queue pressure | Keep the threatened resource and any hard outage clear. Collapse decorative changes. |
| Upper right | Pause, chosen speed, sound and a single AEGIS state | Automation queues, current objective and deeper planning | Show both selected speed and temporary slowdown. Never confuse AI pause with field pause. |
| Field | Selection footprint, actual order and target | Placement, approach, range and validity only while relevant | Direction marker on the threatened side, visible victim cue and honest hit confirmation. |
| Lower edge | Selection portrait, role, health and a short direct strip with wheel launcher | Cargo, next action, exact cost, relevant readiness and formation | Keep Move and Attack available directly. Preserve the active build preview. |
| Map and warnings | Compact map and one priority slot | Expand or cycle known locations deliberately | Group repeated hits on one victim. Show the most urgent threat, count the rest and offer Locate. |
| Narrative and coaching | A small retrievable indicator for deferred information | Advisory queue, radio, tutorial and detail | Defer routine chatter and help. Keep real choices with expiring deadlines discoverable without stealing focus. |

**Priority rule.** Imminent loss of a unit or base outranks a blocked production chain. A delivery receipt yields to both. Narrative and tutorial messages yield to all three. Show one leading interruption at a time, retaining the others in the appropriate list. Do not pan automatically. A warning must never name an attacker that current vision has not revealed.

## A brass field instrument

Use a compact, slightly recessed charcoal ring with a fine brass outer scale and broad matte sectors. The focused wedge gains a bright cut edge, inward tooth, lifted value and a short verb in the hub. A disabled action gets a broken outline and an explanation on focus. Keep a dark local backing behind type even over bright silica. Let the threat stay visible in the rest of the world.

| Element | Starting specification |
| --- | --- |
| Palette | Charcoal #101C21, raised face #213239, edge brass #CDAB72, bright focus #FFD388, bone text #F7F1DC, ready mint #8CE1C9, danger coral #FF897A. Check measured contrast on composited frames. |
| Size | Try 360–400 CSS px diameter on desktop, 280–320 on touch where safe. Use eight equal angles. Allow roughly 28% of outer radius as central cancel zone. Keep interactive targets at least 48 CSS px across. Use the list when the safe footprint is too small. |
| Typography | Existing legible text family, tabular resource numbers, medium-weight mixed-case verbs. Begin at 16–18 px for primary labels and 14–16 px for metadata. Confirm at 200% text and 320 px width. |
| Layering | World, truthful selection outline, local backing, ring, hub, then the leading danger marker. Preserve a safe edge for warnings. Avoid whole-screen blur or a dark veil over the battle. |
| Movement | Apply input focus and slowdown on the first accepted event. Try a 90 ms settle, a 50 ms focus change and a 70 ms exit in real time. Never gate input on an animation. Motion Off swaps shape and text instantly. |
| Sound | One quiet detent on a deliberate sector change, one short confirm, softer cancel, clear disabled feedback. Duck background machinery slightly while choosing. Keep danger cues audible. |

### Stable compass

The eight positions always mean the same thing. Context changes availability and the specific **Work** verb. No automatic reordering, nested wheel or rotating set of sectors. Keep Scout, Claim, formation, specialist powers, diplomacy and campaign menus on their direct paths unless K02 shows a higher-frequency use than a chosen sector.

| Position | Sector | Selection and result on release | Next deliberate input |
| --- | --- | --- | --- |
| N | Move | Eligible mobile selection. Arm movement. | Tap or click ground, or drag for facing. |
| NE | Attack | Eligible fighter or supported squad. Arm its real attack mode and indicate valid targets. | Choose a legal target or attack destination using the normal targeting rule. |
| E | Hold | Eligible selected robots. Show a short Hold confirmation for the named group. | Confirm to stop the group. Existing direct Hold stays immediate. |
| SE | Patrol | Eligible patrollers. Enter route editing. | Lay two to eight points and choose Start. Cancel restores the old order. |
| S | Build | Open existing construction choices, with current funds and power. | Choose a structure, preview and place. Only legal placement debits. |
| SW | Train | Focus production and current queue, or show the missing or offline foundry reason. | Pick the unit and use the explicit priced training action. No automatic construction or queue edit. |
| W | Work | Contextual, single purpose. Harvest for an empty crawler, Unload when carrying ore, Rescue for a compatible aircraft, Repair for a damaged structure. | Choose a seam or confirm the exact existing action, destination and cost. No new spend or automatic target on release. |
| NW | Locate | Offer the leading known danger, otherwise the relevant selection or home. State which one before release. | A pure camera focus can complete on release. It never issues an order or changes the selection. |

**Examples.** An empty crawler highlights Harvest in the west. A loaded crawler highlights Unload there, displaying only real cargo. A damaged refinery displays Repair and its actual cost. A mixed squad gets only the common safe actions, with “Select one crawler” or another short actionable reason where necessary. With no valid selection, navigation and Build stay discoverable. Show one disabled reason at a time.

### Input contract

1. **Enter.** Try a remappable backquote key after checking keyboard layouts, terminal input and browser conflicts. Provide a visible wheel button, hold and toggle preferences, tap access and the same actions in a keyboard-navigable list. Preserve Tab, Space, P, 0, speed keys, map controls and existing order shortcuts. Text entry and blocking menus take priority.
2. **Anchor.** Snapshot the selection IDs, pending intent, preview, pointer origin, focus owner and available variants. Open near the pointer or a reachable thumb anchor, clamped to the safe rectangle and away from the principal victim. Use movement relative to the original press when clamping changes the centre. Do not select a sector just because the ring shifted.
3. **Choose.** Use eight 45° sectors, a centre dead zone, a small angular margin around the previous sector and an outer continuation for large flicks. Start with about 5° of hysteresis. Keyboard users can move focus around the ring, Enter to choose and Escape to cancel. A tap opens a persistent selector, then a sector tap chooses. Support single-hand use without sustained pressure.
4. **Arm.** On hold release or explicit selection, revalidate the captured identity, target knowledge, ownership, ability, funds and current variant. A stale selection or changed Work verb cannot substitute a different action. Consume the release. Move to the matching pending state and restore the field clock. A new target gesture, priced button or confirmation commits the action once.
5. **Cancel.** Return to the centre, press Escape, tap outside in toggle mode or dismiss the list. Restore the prior valid preview, order and squad. If a valid new target mode temporarily replaced a preview, cancelling that mode returns to the preview until a new order is committed. Reject stale references safely.
6. **Interrupt.** Loss of window focus, cancellation by the OS, a second touch during selection or a rotating screen ends capture safely. Require a fresh gesture before camera manipulation. A direct order shortcut cancels wheel focus first and runs its normal path once. Warnings can update without stealing selection. End of match or loading a save clears all transient wheel state.

### One clock, separate responsibilities

The current [field loop](../../scripts/world/RelayField.gd) steps simulation in small increments and also feeds renderer timing separately. K06 must account for both paths. The selected speed remains the source of truth. A wheel is a temporary cap in single-player. Keep pause independent from selected speed and AEGIS suspension.

| Starting state | While choosing | On exit |
| --- | --- | --- |
| Running 1×, 2× or 4× | 0.20 simulated seconds per real second in each case | Restore the chosen 1×, 2× or 4× without catch-up. |
| Manually paused | Zero advancement. Keep the paused indication distinct. | Stay paused. Normal paused order rules still apply. |
| Player pauses during use | Pause wins immediately and dismisses the wheel safely. | Remain paused until deliberate resume. |
| AEGIS suspended | Keep that independent flag. Running world still slows. | Preserve AI suspension. |
| Planning, terminal input, match result or load | Blocking focus prevents wheel entry, or cancels an active wheel. | Return control to the correct owner. Clear any time override. |

Simulation, projectile contact, delivery, territory, cooldowns, AI, weather and physical poses should consume the same **actual** elapsed simulation time, including partial steps and deadline clamps. Keep pointer motion, selection feedback and interface animation responsive in wall time. Do not rewrite the saved speed, globally slow the UI or bank elapsed time. Offer a deliberate tactical-pause mode and a full-speed accessibility choice if user testing shows a need. Preserve the same command validation in every mode.

## Review scenarios

| Test | Reproduction after resumption | Expected evidence |
| --- | --- | --- |
| First command | Select a rover, choose Move, cancel, then move via a direct command. Repeat with Attack. | One order only from the chosen commit. Facing and selection agree. No click passes through to the map. |
| Under fire | While placing a refinery, trigger offscreen danger, open the wheel, cancel and use Locate. | Warning stays visible. Preview and funds survive. No attacker identity leaks through fog. |
| Changing selection | Open Work on a partly loaded crawler, change its load or lose it while holding. Repeat with a mixed squad. | The original action remains honest or refuses safely. There is no swapped verb or accidental command. |
| Timer edges | Hold for five wall seconds at each speed and pause. Test a stalled frame, a last-tick unload and a simultaneous rival delivery. | About one simulated second at normal frame cadence, zero in pause. Respect caps and correct settlement with no catch-up. |
| Touch interruption | Open near each edge, flick over a boundary, cancel in the centre, add a second finger, rotate, background and return. | No orphaned input, camera jump, accidental order or stuck slowdown. The next gesture works. |
| Access | Use keyboard alone, visible button, hold, toggle and large-type list. Repeat muted, Motion Off, high contrast and portrait with safe insets. | Stable order, obvious focus and equivalent outcomes. Target at least 4.5:1 for normal text and 3:1 for essential non-text distinctions. Measure locally. |
| Pressure | Play a loaded return under raid at 4×. Use both strip and wheel with paired seeds, including immediate cancellation. | Compare total time to useful order, wrong target, missed danger, perceived control and loss. A fast highlight alone is insufficient. |

## Teaching sequence

On safe ground, offer one brief instruction to open and cancel. During the first valid build, show a projected power change. At the first unload, show cargo becoming credited standing. During contact, show only threat and actionable response. After contact, offer a voluntary short example of escort or retreat. Keep full diagrams, build chains and detailed comparisons in the slower states.

At K34, report where players used a direct command by choice, where they failed to discover the wheel and where the wheel interrupted their view. Keep the fast path that wins for each task. A player should never have to open the wheel to prove it exists.
