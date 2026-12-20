# DUSTCLAIM field guide

[Quick start](README.md) · [First crossing](#practice-the-first-crossing) · [Orders](#your-first-six-minutes) · [AEGIS](#hand-a-match-to-aegis) · [Signal Desk](#signal-desk) · [Checkpoints](#checkpoints)

## Start the campaign

Open [project.godot](project.godot) in Godot 4.8 and press F5. The main scene is [res://scenes/Main.tscn](scenes/Main.tscn). All four autoloads and scene connections are already in the project. The game opens on the match setup screen. Choose **Campaign → Make Landfall** or **Skirmish → Start Match**, or use **Load Save** to restore your local checkpoint. Running the terminal scene alone with F6 is also supported.

## Fly the Frontier

From Campaign setup press **F** and **8**. Each sector offers six destinations. Pick a globe, read its objective, climate, time window and industrial tradeoff, then choose **Set Destination → Make Landfall**. You can take the same crew across an open-ended series of sectors. **F** switches back to the original six worlds.

Each Frontier world has a fixed survey seed for that sector. The map, color, terrain details, mineral reserves, economy and weather combine differently across sectors. A familiar biome still supplies its local technology and three expeditions. Each charter moves to a different biome in the next sector. A failed claim ends your streak and opens the next sector, so the trip continues either way.

Press **7** for the live claim and **Tasks** for expeditions. Time is measured in simulation seconds. The usual window is 9–12 minutes, extended to 13–16 for Siege. **P** pauses play and the clock. Ore goals count personal refinery deliveries, before pooling. Buying cargo or receiving a gift does not count.

| Charter | How to secure the claim | Crew unlocked for later landings |
| --- | --- | --- |
| Gold rush | Be first to deliver the posted 1,000–1,400 ore. The field compares delivered totals against the leading rival. | Ferry pilots bring 75 raw ore. |
| Relic hunt | Open the Vault, complete all three expeditions and deliver 600 ore. | Archivists release 190 CR. |
| Observatory | Bring radar online, finish two expeditions and recover five caches or chart Firebird. | Stargazers mark up to three unclaimed caches and pay 90 CR. |
| Grid watch | Power an outpost and radar for 90 seconds. | Grid techs add 45 MW to the command core for the landing. |
| Convoy pact | Deliver two outbound shipments and 600 ore, or meet the larger 1,400–1,800 ore target. Solo crews use an ore target capped to leave at least 200 in reserve. | Envoys bring 100 CR and +10 trust with other crews. Solo crews receive 90 CR and cache locations. |
| Siege | Start in open conflict. Power an outpost and two turrets for 120 seconds. | Mechanics repair your base and fleet and pay 80 CR. |

**Chart Firebird.** From Campaign setup in sector one, press **F → 8 → Right → Right → Enter**, then **Make Landfall** on Morrow Fall. On later sectors look for Observatory. Open **Chart Stars** or **7**. Select a fighter on the field and tap Heart, Wing or Tail to send it. The first crew inside 4 m gets the cache. The gold expedition boundary follows the terrain at 7 m.

If another crew gets there first, tap **Talk**. An alliance or live intel agreement supplies its readings. Secure at least one of the three stars yourself and finish while all three readings are available. If a partner pulls out, you can still win with five personal finds, including any stars you recovered. Both routes require two completed expeditions and powered radar. The shared ending stays in your record even if the deal ends. Older in-progress Observatory landings keep their five-cache objective.

You can send fighters yourself while AEGIS runs the base. Full Auto weighs the star routes and can ask trusted crews for intel with trade set to Normal or High.

**Defend the uplink.** In your first sector press **F → 8 → ← → Enter** from Campaign setup to select Siege. A live outpost and two powered turrets start the broadcast. One hostile commander can challenge the site. The launch warning gives you 24 simulated seconds, or six real seconds at 4×. Use **Locate** to center on the outpost. Reinforce it or negotiate a truce before launch. The Claim panel shows the same countdown. Pause with **P** to think or give orders.

A challenger must have a patrol to spare and leave a guard at home. If you build early, rivals have up to 54 simulated seconds to train a spare from their own budget. Your signal keeps charging. When the first patrol is too far away to finish a capture in time, a nearer base may get a chance to send its own crew. A fast build can still win on distance, especially on Titan. The counterattack follows ordinary routes and sensor rules. A rival that captures your post can interrupt the broadcast without firing a shot. When **Losing post** appears, click **Locate** or press **,** to jump there. Get a fighter within 12 m before the six-second capture finishes.

Grid watch and Siege lose half a second of progress for each second offline. The meter names the missing equipment, power shortage or jam. When the seams dry up, the clock shows the earlier of the delivery cutoff and the charter deadline. Finishing exactly on that tick counts. In open conflict, taking every hostile core and securing the Vault is an alternate victory. Running out of ore and exhausting the final delivery grace period without securing the charter loses the claim. Success adds 50 XP and up to 25 XP for spare time to the ordinary settlement award. An unsuccessful claim pays half the ordinary award up to 55 XP. A checkpoint replay never pays twice.

**The last delivery.** On the Gold rush board, gold extends your bar by the largest load aboard one of your crawlers. Press **Locate** to center the camera on that load. Your selection, orders and game speed stay put. **Final** means this crawler could win on arrival. If the last seam dries up, Last haul shows whichever ends first, the 60-second grace period or the charter clock.

Crews head back as soon as they have enough ore to finish. Only completed refinery unloads count toward the goal. Cargo seized in combat still earns credits. An unload on the deadline counts. Crews reaching quota at the same instant share first place and a tied player earns the charter. Claim and the Flight Log show the result. The Gold rush and Last haul examples use staged finishes. The Locate view shows a live campaign paused with 15 ore aboard.

**Radio traffic.** At 40 and 145 simulated seconds a transmission can arrive. Press **9** to read it, **1** or **2** to answer, or **Esc** to fold it. Your first choice changes the follow-up. Eight two-part stories have four paths apiece. Every block of eight sectors deals each story once, regardless of which planet you choose. The next block opens with a different story. A checkpoint keeps the story and replies you started. A crew might fix the fleet now or trade its spare stock, then ask you to publish the makers’ names or sell their designs in secret. Full Auto allows 20 simulated seconds to intervene per reply. Reading holds the reply timer while the field keeps moving. Open **7** to check your map and press it again to return to the same decision. Checking the map without opening the incoming message leaves AEGIS free to answer.

**Dead drops.** A radio story can follow you to the next planet. In The Listening Buoy, taking the cargo promises faster mining on the next landing. Sell the footage and the film crew sends a fast tracking rig instead. Finish both replies yourself or let AEGIS answer. After scoring a win or loss, land in the next Frontier sector and look for the gold diamond inside a mint ring on **World [7] → Claim**. The sender’s note identifies the prize.

Select a fighter and press **Recover** or use the compact map. With no fighter selected, **Locate** takes you to the site. The first fighter across the 4 m boundary wins the cache and equips its crew until departure. Rivals can take it first. Exact ties use the map seed. The 32 endings offer fleet speed (+6%), sight (+3 m), mining speed (+8%) or hull protection (5% less damage). AEGIS weighs the drop when assigning scouts. Loading a match keeps the original prize and its owner. Earlier checkpoints keep their existing map.

**Flight Log.** Press **7 → Claim → Flight Log** on a Frontier world. Before the first transmission, the log opens on your most recent landing if one is available. Use **Older**, **Newer** or **← / →** to browse the last eight scored Frontier landings. **Live** returns to the current landing. Each record shows the objective when scoring stopped, time, XP, crew and the messages you or AEGIS answered. In this Full Auto run, AEGIS opened the channel for trust, took the cargo and finished 289 ore behind East. Check the original rewards even when ore prices or the number of rivals change. The log holds automatic departure. Field time still runs until you press **P**. Older careers start recording with their next result.

**Crew calls.** Each earned seal unlocks a permanent contact. Choose a lit seal under Claim, preview its benefit and press **Call**. You have one call per Frontier landing. Full Auto assesses the fleet, power, treasury and trade priorities after 75 simulated seconds and spends an unused call when the atlas and transmission are closed. Pause AEGIS with **0** to keep the choice for yourself.

**Onward travel.** Choose **8** while playing to plan the next landing. After settlement, use **Fly To** or change course. Full Auto departs after 25 real seconds, using your destination first and otherwise weighing missing seals, priorities and variety. It avoids Siege while you keep the peace. **Hold** stops travel until you resume. Opening Galaxy, pausing the game or pausing AEGIS also holds departure. A failed career save prevents automatic departure. Manual and assisted crews depart on your command.

## Find a crew under fire

A core raid reports the credits and raw silica lost across the wave.

If a crew or building takes enemy fire outside your view, a [two-note warning](assets/audio/fx/sentry.wav) and an Under Fire card give you the location, unit type and remaining health. Click **Locate** or press **,** for that site. Press again to visit the next one. You keep your selection, Hold orders, speed and open Build menu. **0** pauses AEGIS. **P** freezes the match and the warning timer.

On original Kharos IV, repeated hits on one target share a report. Use **Next** to cycle between incidents. On other landings, nearby hits within 14 m can share a report. Selecting **Locate** takes you to the victim. You can return to a pending construction site without paying for it.

## Escape a breach

At full seismic heat you have nine simulated seconds to reach basalt or leave the 8 m circle. At 4× that gives you 2.25 real seconds. Press **P** to pause for orders. Click the warning or press **.** to center the camera without changing selection. The red arc marks the dangerous edge and mint indicates basalt. The warning shows cargo at risk and whether a unit is leaving, held or needs orders. A route out can still take too long.

With expansion and automated harvesting on, inspecting an active crawler leaves AEGIS free to evacuate it. **Hold** keeps it in place. To take over, give a move order, or select **Unload** for a return to the nearest working refinery. Press **0** to suspend AEGIS. Compare the last warning, Motion Off, breach, bite and disturbed ground.

## Read the ground

Watch a refinery go up from a bare pad to a loading bay, twin stacks, crucible and commissioned plant. The gold strip shows the same construction clock that controls the machinery. The first crawler leaves as the crystals light up. An attack during construction strikes the part already standing. The housing collapses on destruction and clears immediately if you rebuild.

A damaged building gets a short health bar at tactical zoom. The percentage fits above it when there’s space. Red means a structure is unstable or below 40% health. Select it to see current and maximum HP beside the brass portrait. In a packed fight, capture and incoming fire take priority. Repairs clear the damage marker.

A new foundation grades the worksite. A worked seam leaves an excavation, a raised rim and tracks. A battle leaves impact marks and wrecks.

Watch a crawler loading beside construction. The dust follows the planet's wind. Scout a rival seam and return later to see how far the excavation has progressed. The World chart and minimap remember what you saw. From left to right, the seam is half full, emptied out of sight, checked by a scout and left behind. The dim pin stays available for your orders and AEGIS until someone confirms the seam is dry. A crawler arriving first reports the loss. It can take another safe route under AEGIS or head home without a load. Global exhaustion closes every route.

Follow a loaded crawler to the refinery. When the empty vehicle moves clear, the paired ruts show which way it drove. A later refinery leaves earlier tracks intact. Motion Off keeps the marks.

Crawlers turn toward the seam before the scoop starts moving. The first crystals collect in a crawler's bin as it extracts ore. Compare a full load, the same return at 4× with Motion Off and the empty bin after delivery. The meter uses that crew's cargo capacity. With a crawler selected, tap the center or a leaning crystal to harvest. Once the branch has receded into the pit, tapping its former tip orders a move across the exposed ground. Watch the beam meet the last shard on the pit floor. It disappears when the seam runs dry in sight.

Crater radii range from 2.875 m for the scout to 4 m for the tank. The kill marker stays the same size for every class at a given zoom. Debris clears after the impact. The terrain stays changed when you reload.

Watch the selected SkyCrane cross a rover. The brackets follow the aircraft. Its broken line drops to the hollow waypoint where the route starts. The same separation works for hostile aircraft at strategic zoom. On a kill, watch the rotor and motor fall, strike the surface and settle. Compare Chrome at 1× and 4×, top and bottom. Only the landing leaves a crater. A restored fall lands silently.

A loaded SkyCrane climbs over a Vesper spire with its passenger. A shootdown releases the survivor on reachable ground with its existing cargo and health. You can give it a new order right away. If construction blocks the landing pad during a successful flight, the pilot unloads nearby and the normal field repair still applies.

When your last sensor goes down, a brief amber cross marks the loss as fog returns. It gives you the last position of your unit. Send another scout to find the attacker.

The Kestrel swivels a raised emitter, the Vanguard alternates barrels, and the Bastion drives a pressure wave along the ground. Each has a separate sound and recoil profile.

In a crowded fight, short arcs under the hulls show selected vehicles. A downward notch marks an enemy. Hover to inspect a unit's order and health. A gold chevron shows incoming fire. It fits around the bars when a shot comes from directly above or hits a loaded crawler at strategic zoom. A broken cross marks a kill. Compare the same volley with Motion Off in grayscale.

When several rounds connect at once, the health bar counts them all. The heaviest impact drives the suspension and the strongest visible attacker sets the chevron. Equal hits use the same world position to break ties, even when the chassis turns. Fire from the fog gives no direction.

Watch the wheel wakes spread behind a moving vehicle on sand and ice. They take their color and wind from the planet. Pausing freezes the dust in place. Motion Off removes them.

**Movement.** Two squads sent to the same point reserve separate parking spots. Ground fighters give way at close range. At a contested destination they can settle nearby. Hold orders anchor a unit, drones fly over traffic and the last part of a narrow turn takes priority over spacing. Brief hull overlap is still possible at a chokepoint.

A tall mesa can hide a selected vehicle. The striped silhouette shows its hull and gun through the rock. From top left, compare full cover, partial cover, a reverse angle and deselection. The overlay respects sensor coverage.

## Settle a planet

On the landing screen, choose **Campaign** and **Make Landfall**. The original worlds start at peace. The default world, Kharos IV, has 2,700 silica per commander in a single reserve. With two rivals, all three crews draw from the same 8,100 silica. The reserve falls as crews mine, but only loads delivered to a refinery count toward your standing. After the last extraction you have 60 simulated seconds to bring cargo home.

### Practice the first crossing

On the opening **Campaign** screen, select original **Kharos IV** and choose **Practice**. This starts a separate Kinetix landing with a temporary crew, a fixed basin and AEGIS paused. Choose **New Game** to return to the title. **Load Save** restores your previous checkpoint. Practice cannot overwrite it, change your career or join the live relay.

Try placing a refinery on headquarters. The refusal costs nothing. Look for an empty patch of basalt and compare the price and power before you build. Paving plus the refinery costs 780 CR. On touch, tap to pin the footprint and confirm separately. Select the new crawler, choose **Harvest** and pick a visible crystal. A full bin is still at risk. Deliver it to earn standing. Watch the raw ore become credits as the refinery processes it.

On original **Kharos IV**, the top strip manages the match. The mint panel at the bottom follows your selection. On crowded phones, **Hold** and **Retask** sit beside the portrait. The brass panel keeps **Build**, **Foundry** and **Roster** in place. Once a foundry is running, **Train** shows the queue count. Open it to see the next completion time or cancel an order for a refund.

If production stops during an outage or you lose the last foundry, **Queue** keeps your paid orders accessible. Select an order to recover its full cost. The remaining orders resume when a foundry comes back online.

The optional command wheel works in local Kharos IV campaign play and practice. Tap the brass dial or press **backquote**, use the arrows and press **Enter**. Hold backquote and flick for a quick order. For the **large-text list**, hold the dial still for a moment and release, or press **Shift + backquote**. Return to the center or press **Esc** to cancel. A running local field slows to 0.20× while choosing. Confirming an order returns to the selected speed. **P** pauses the match. Pausing AEGIS only stops assistance.

### Choose a destination

Press **8** or click Galaxy from campaign setup. Pick any planet and choose **Set Destination**. Set your faction, map size, rivals and alliances, then select **Make Landfall**. You can revisit a planet on a newly generated map. Mint dots mark worlds you have settled.

Drag the globe to rotate it. Browse with the wheel or arrow keys. Press **S** or select **Scan** to switch between the orbital instruments and natural color. The two gauges compare extraction speed and credits per ore. Press **U** to check level rewards and **Esc** to leave without changing your destination. On setup, **Motion** (**FX** on narrow screens) controls the animated approach and instrument effects. The browser starts with your system’s reduced motion preference.

The [surface artwork](docs/Orbital-art.md) feeds both the globe and the six destination markers.

During a campaign, press **8** to pause field time and inspect the galaxy. **Plan Next Landing** saves a destination with your next checkpoint. You can change it at any time. When the settlement ends, press **7 → Choose Next Planet**, check the highlighted destination and choose **Settle**. Your current base stays on its planet. **Back** or **Esc** returns without committing a choice. Arrow keys move between planets and **U** switches between the survey and unlocks.

| Planet | Terrain | Ore per commander | CR per unit | Mining rate | Hazard |
| --- | --- | ---: | ---: | ---: | --- |
| Kharos IV | Basalt dunes | 2,700 Aether silica | 3 | 100% | Sandstorm slows travel and mining. |
| Ember Reach | Volcanic ridges | 2,300 cinder opal | 4 | 80% | Ember rain damages exposed ground units down to half health. |
| Nacre | Pearl ice flats | 3,100 frost glass | 3 | 115% | Whiteout cuts travel speed by 45% and extraction by 30%. |
| Old Meridian | Gold terraces | 2,450 sunstone | 3 | 95% | Fault swarms slow movement and add vibration to moving units. |
| Vesper Rift | Fracture valleys | 2,600 rift quartz | 5 | 70% | Rift pulses alternate slow and fast travel every five seconds. |
| Glasswater | Crystal shoals | 3,000 tidal salt | 2 | 135% | Brine tides slow travel while boosting extraction. |

Each planet has one local grade of ore. Its price and base extraction rate apply to all crews. Ore still uses the shared raw silica cargo and trade system. A buyer earns the local refinery value for a shipment. Purchased cargo does not score a second mining delivery.

### Discover technologies

The **second expedition on each planet** grants a permanent technology. You can earn it solo, with an ally or through Full Auto. It takes effect on recovery and stays in the local campaign profile. Repeating the expedition cannot multiply the bonus. Skirmishes use their own starting rules.

Press **7** and select **Tech** for the research log. Field time stops while you read it. Return to Missions or close the chart to resume the previous pace.

| Planet | Expedition | Discovery | Effect |
| --- | --- | --- | --- |
| Kharos IV | Split Signal | Parallax lens | +4 m unit sight |
| Ember Reach | Ash Circuit | Kiln casting | +10% foundry speed |
| Nacre | Frost Lab | Rime armor | 8% less combat damage taken |
| Old Meridian | Pendulum | Pulse dampers | 25% less ground vibration |
| Vesper Rift | Split Choir | Phase drives | +10% fighter speed |
| Glasswater | Pearl Dive | Brine augers | +10% mining speed |

### Campaign unlocks

Compare Vesper Rift before with its revised terrain at maximum zoom out. Both views use the same seed and omit fog and controls to show the relief.

Open Unlocks on the galaxy map to see your level, XP and the next reward. New equipment becomes available on your next landing. The Bot Foundry trains the vehicles. AEGIS can order them within your existing spending and approval rules. Technologies apply automatically.

| Level | Unlock | Effect |
| ---: | --- | --- |
| 2 | Kestrel scout | 400 CR, 11 s. Travels at 10 m/s and sees 34 m. |
| 3 | Resonant drills | Your harvesters extract 15% faster. |
| 4 | Bastion tank | 700 CR, 22 s. Carries 960 HP and a 17 m gun. |
| 5 | Core capacitors | Your command core produces another 25 MW. |
| 6 | Rapid assembly | Your foundries work 20% faster, including on low power. |

### Expeditions

Press **7** or click **World** for the live atlas. Tap terrain to move the camera. Select a fighter before tapping a gold cache to send it after the prize. The first crew to arrive keeps it. The ring marks the current expedition. Choose **Locate** to inspect the site, **Send Solo** to dispatch your selection or **With Ally** to request a partner from a friendly base. For a joint expedition both crews have to reach the site.

| Expedition | Objective | Solo | With ally, each |
| --- | --- | ---: | ---: |
| Broken Compass | Restore the survey mast | 240 CR | 360 CR |
| Split Signal | Scan two beacons in sequence | 340 CR | 460 CR |
| Lost Convoy | Recover the stranded hauler | 460 CR | 580 CR |

Each world has three expeditions. The first, second and third pay the amounts in the Kharos IV example above. **With Ally** adds 120 CR to each crew's reward. Press **7** for live progress.

| Planet | First | Second | Third |
| --- | --- | --- | --- |
| Ember Reach | Rescue the kiln crew | Reopen both vents | Prime the forge, then deliver 120 ore |
| Nacre | Survey both ice cores | Install a probe at Frost Lab | Thaw the vault, then deliver 90 ore |
| Old Meridian | Align the dish and map another 3% | Record the ground pulses | Restart both wells |
| Vesper Rift | Record the rift signal | Tune both dishes | Follow the tape to a cache |
| Glasswater | Open both sluices | Recover a cache trace | Light the buoy and map another 4% |

Weather probes record three times faster during active weather. When a rival beats you to a marked cache, send a fighter to scan the empty crate for mission pay. The original finder keeps the treasure.

The sandstorm and whiteout follow the same wind as wheel dust. Each row shows the same base from opposite directions. Compare a fight in a storm with the tactical overview with Motion Off. Motion Off keeps the weather distinct and still. Travel, damage and extraction effects continue.

On a Rift pulse, **SLOW** means 40% travel speed and **FAST** means 125%. The number counts down the current five-second window in simulation time. The sixth window ends the pulse. On the World chart, open Missions or Tasks to see the total time left.

Check the forecast before a long trip. Events last 25–37 simulated seconds depending on the world. The hazardous fronts alternate with opportunities. On Kharos IV, an ore bloom boosts extraction by 50% and a tailwind boosts travel by 25%.

Open Standings to compare what each crew **hauled** with its **share** of the settlement. **Pool** cycles through 0%, 25%, 50% and 100%. The chosen portion of each new delivery is divided evenly among you and your current allies. The delivering crew keeps any rounding remainder and its refinery credits. With one ally and a 25% pool, a delivery of 80 earns 70 share for the hauler and 10 for the partner. Past loads stay put. The largest share wins when the reserve runs out.

Peace can last the whole planet. Choosing **Open Conflict → Confirm War** ends protected settlement for this planet. Existing alliances and ceasefires still apply. Use **R** for raid control. You can finish early by recovering the vault blueprint and looting all hostile cores. **Skirmish** on the landing screen offers the original single-match victory rules and no career awards. The combat timings below apply to skirmishes or after opening conflict.

The ordinary settlement award starts at 45 XP. Each completed expedition adds 15 XP. Caches add 5 each up to 30. Each 50 share adds 1 XP up to 50. First place with a positive share adds 45 XP, including a tie. Every 150 XP earns a level and an extra 100 starting credits on subsequent planets, up to 800 CR. **Choose Next Planet** keeps your chosen faction, match settings, active teams or alliances and AEGIS orders. It rolls a new map and starts fresh bases. Existing checkpoints retain their original terrain, mission sequence and landing equipment.

The local career in `user://dustclaim.json` updates when each planet settles. A checkpoint keeps the field, current expedition and forecast. Reloading a previously settled planet cannot earn its XP twice. Use the same browser origin to keep your career.

## Hand a match to AEGIS

Start a match, press **I**, open **Priorities** and click **Start Full Auto**. You can also start it from Tasks. Keep Expansion enabled to send spare fighters after caches, expedition sites and unexplored ground. AEGIS respects manual orders and garrison commitments. It can build, mine, solve the Ghost Trail, negotiate and settle peacefully. When conflict is enabled it can also send paid squads to loot hostile cores. It runs locally without a model server.

| Priority | Off | Low | Normal | High |
| --- | --- | --- | --- | --- |
| Expansion | Opening queue only | Keep 600 CR after an outpost | Keep 300 CR | Keep 150 CR and seek a second outpost earlier |
| Defense | No automatic dispatch | Smaller response, no raid reserve | Hold one fighter back from raids | Hold two back |
| Trade | Handle diplomacy yourself | Answer incoming offers | Seek deals with one route partner | Seek deals with up to two route partners |
| Aggression | No automatic raids | Up to 2 fighters every 160 s | Up to 4 every 95 s | Up to 6 every 48 s |

Fresh matches start **Assisted**. Expansion and Defense apply immediately. Trade and Aggression apply in Full Auto. Raid times are minimum gaps in simulated seconds. AEGIS waits for the opening peace to end and for enough idle, healthy fighters. With Defense enabled, it prioritizes nearby threats before launching. Switching a priority off can leave an objective for you to finish.

- If field time is paused, **Resume + Full Auto** restarts the clock and enables AEGIS. **P** pauses or resumes the field. **Resume Match** restarts the clock without changing control mode.
- **Take Command** returns to Assisted, recalls AI-led raids and stops AEGIS intercepts. Your manual orders stand. **0** suspends or resumes AEGIS. See the compact controls.
- To intervene with one squad, select it and give an order. Use **X** to hold it or **N** to redeploy. Keep Full Auto running to manage the rest.
- Open **1** to handle negotiations yourself. AEGIS waits while Diplomacy is open. It can arrange automatic exports. Standing purchases always need your approval. Open **T** to take the terminal. AEGIS releases its own link and leaves your session alone.

### Save and switch AEGIS presets

1. Set the four priorities in **I → Priorities** and the rules in **3 → Standing Orders**. Press **4** to open Presets.
2. Select one of six slots, enter a name of up to 16 characters, and click **Save Live**. This copies the rules in force. A second click confirms replacing or deleting a saved slot. Deleting a preset clears its automatic triggers.
3. Before a new match, use the arrows beside AEGIS Preset to choose a saved setup. **Standard** starts with normal priorities and no extra restrictions. **Load Save** restores the checkpoint’s own rules.
4. During a match, select a slot to preview it and click **Apply Selected** to switch. **Standard** resets priorities and rules. The **Live** label identifies the current settings. **Custom** indicates unsaved changes. Compact controls work the same way.

Switching keeps your AI mode, pause state, upgrades and direct orders. A new exclusion recalls matching AI raids. A new approval rule can hold an order already counting down. A change to a priority can cancel an automatic plan that is now disabled.

The HQ quota and default outpost quota travel to every map. Individual overrides apply to existing outposts at the saved coordinates on the same map seed, size, generation mode and bot count. AEGIS ignores exclusions for absent commanders. Presets live in `user://aegis_presets.json`, separate from checkpoints. Browser storage belongs to the current site and browser profile.

### Switch strategies automatically

1. Start with your usual expansion settings. Press **5** or open **4 → Auto-Switch**.
2. Use the arrows beside **Base attack** to choose **Defend** or one of your numbered presets. Leave unused rows **Off**.
3. When a visible raid threatens the base, AEGIS switches strategies. Click the readout below the field controls to see the active rule and return strategy.

The built-in **Defend** setting raises defense to High, turns off expansion and stops automatic raids. It preserves your trade priority and standing orders. A numbered preset replaces all four priorities and standing orders. **Standard** uses the starting defaults.

The first matching row wins. Base attacks take priority over attacks on your outposts, then negative power, then credits below the chosen amount. A higher priority takes over immediately. After eight clear seconds of game time, AEGIS checks the lower rows or restores the original settings, including unsaved edits. A fresh attack restarts the timer. **P** and **0** both freeze the timer.

- **Hold Switches** keeps the live settings while AEGIS continues working. **Resume Switches** lets conditions take control again.
- **Revert & Hold** restores your previous settings immediately and suspends switching. Applying another preset or editing priorities or standing orders during a switch also holds your choice.
- Each trigger starts off. Changes save automatically with your presets on this device. A new match starts with switching available. Checkpoints remember a hold, an active switch, its clear timer and the settings to restore.

### When progress stalls

An orange warning under the field controls identifies the blocking rule and suggests a fix. Click it to open the relevant plan, orders or priorities. AEGIS checks again as the situation changes. It never relaxes a rule on its own.

- If the reserve blocks an otherwise affordable purchase, AEGIS shows how much you can keep or how much more you need to earn. Setup also flags a reserve that would block the opening refinery.
- Approval requests lead to **Plans**. Other alerts cover unfilled guard quotas, disabled defense and raids blocked by garrisons, exclusions or priorities.
- **P** freezes the field while you adjust the rules. **0** suspends AEGIS and its warnings.

### Set standing orders

Press **3** or open **I → Orders**. Changes apply immediately in Assisted and Full Auto. Use **P** to pause the field while you set up. Desktop controls · Compact controls

| Rule | What AEGIS does |
| --- | --- |
| Credit reserve | Use **±100** or **±1K** to keep credits available for your own orders. The higher of your floor and the usual safety buffer applies to automatic construction, training, upgrades, repairs and buying. Recurring imports wait for funds too. Manual spending and enemy theft can take you below the floor. |
| Base defenders | Pick headquarters or an outpost on the map or use **‹** and **›**. Click its name to center the view. Set 0–6 fighters per site. **Post Default** covers new outposts and those without an override. Set an outpost to the default value to restore inheritance. Zero leaves the usual mobile defense in place. |
| Avoid attacking | Exclude commanders from automatic raids, spying, sabotage and decoys. AEGIS withdraws matching raid orders. Your manual orders, self-defense, trade and treaties stay in effect. |
| Spy and Cyber | Click each button to cycle through its modes. Both settings travel with presets. [Review intercepts with 6](#delegate-intercepts). |
| Require my approval | Select **Build**, **Outpost**, **Raid** or **Trade** independently. Orange means active. Review with 2 when a map flag reads **ASK**. Approval applies to new buildings, forward refineries, core raids and export routes. Routine production, local defense and individual diplomatic offers still follow your priorities. |

Guard counts show arrivals, fighters on the way and vacancies. Turn on Defense to staff bases. AEGIS draws from available fighters and can train replacements with Expansion enabled and a working foundry. Direct orders take priority. If all your fighters are assigned, a raid may wait for reinforcements.

Try a **1,000 CR** reserve, **one** HQ defender and approval for **Raid**. The first refinery costs 780 CR with paving. A floor above 1,220 CR can stall that opening in a 2,000 CR match. Lower the reserve or place the refinery yourself.

### Review an individual decision

Press **2**, click **Plans** or click a countdown flag on the ground. The camera centers on the selected order. The panel shows what AEGIS wants to do, why it picked that objective, and the cost, squad size or trade terms. Compact screens have the same controls.

By default only the selected order waits. Switching tabs or closing with **2**, **Esc** or **×** resumes its countdown. **ASK** plans stay held until you approve, cancel or lift that rule. A redirected plan still needs approval. An incoming offer can expire and obsolete plans can be withdrawn while the field runs.

| Map marker | What it means | Redirect |
| --- | --- | --- |
| Blue grid | A proposed building, including the cost of any paving | Click a clear, visible pad near a powered building. |
| Mint grid | A proposed forward refinery, with an estimate of the shorter ore haul | Pick a legal outpost site near a surveyed deposit. |
| Red line | A proposed raid. AEGIS weighs distance, trust, trade and intercepted reports on enemy forces, wealth and incoming raids. | Click another mapped hostile core or choose its commander. |
| Gold line | A standing export of 40 silica for 120 CR every 90 seconds, subject to both parties having the required resources | Pick a different eligible partner. Unmapped contacts can be selected by name. |

**Approve** attempts the order now. **Redirect** previews the new target before spending or dispatching anything. A green grid marks a valid site. Right-click or press **Esc** to leave targeting. AEGIS checks the current budget, threats, treaties and available units again before acting. A proposed route shows surveyed roads and the direction to a mapped destination. A truck can take a different path if a road closes.

**Cancel** skips that building type for this match, defers new outposts for 90 simulated seconds, or defers a raid or export to the selected commander for 90 seconds. Other targets remain available. Cancelling an incoming export request declines the offer. Use Diplomacy to end an active route.

Without intervention, the opening queue uses its six-second initial countdown and three-second follow-ups. AEGIS allows ten seconds for new outpost proposals and eighteen seconds for raids and trade routes. Full Auto handles raids and exports. Assisted mode also shows construction plans. Guards respond to emergencies immediately.

## Choose a battlefield

Match setup offers five map sizes and three syndicates. Each new game draws a fresh seed. **Reroll** replaces it before launch. The seed determines starting locations, the shape of the dunes, basalt shelves, rock obstacles, ore deposits, cache sites and prizes. Every commander gets room for an opening base and nearby resources. **Tab** shows your current seed on the chart.

| Map | Playable grid | Ground area | Maximum bots |
| --- | --- | --- | --- |
| Small | 144 × 144 cells | 288 × 288 m | 2 |
| Standard | 192 × 192 cells | 384 × 384 m | 4 |
| Large | 240 × 240 cells | 480 × 480 m | 6 |
| XL | 288 × 288 cells | 576 × 576 m | 7 |
| Titan | 336 × 336 cells | 672 × 672 m | 7 |

Choosing more bots enlarges the map if needed. Choosing a smaller map trims the roster to fit. Choose **0** for a solo expedition with the economy, wildlife, caches and Ghost Trail. Difficulty controls rival offensives and is unavailable in solo mode.

Open **View roster / Edit sides** to see the commanders. Select a match type before launching.

- **Free for all** starts every commander as a foe. Commanders can negotiate once the game starts.
- **Teams** starts with alternating sides, giving a 4v4 match with seven bots. Click any team number to cycle through assignments, including your own.
- **Alliances** lets you pick a name on the left and toggle each partner on the right. Every pact works both ways. Two of your allies can still fight one another.

Allies share vision and keep separate economies. They cannot attack, hack, raid or capture each other's holdings. Press **Tab** to see each commander's color, number, relationship, strategy and cache tally. The three syndicate bonuses repeat across the roster. Starting locations change with the seed.

| Commander | Color | Personality | Strategy |
| --- | --- | --- | --- |
| East | Coral | Bold | Raider, hunts ore crawlers |
| West | Violet | Patient | Warden, fortifies near home |
| Flint | Amber | Greedy | Prospector, contests rich deposits |
| Vesper | Blue | Cunning | Flanker, approaches from the side |
| Sol | Pink | Relentless | Siege, pressures structures |
| Frost | Ice white | Opportunistic | Hunter, picks off damaged units |
| Moss | Lime | Restless | Pioneer, expands to distant veins |

| Difficulty | Earliest territorial push | Earliest scheduled home raid | Home raiders | Minimum gap between launches |
| --- | --- | --- | --- | --- |
| Easy | 8 min | 9 min | 1–2 | 210 s |
| Normal | 6 min | 7 min | 2–3 | 150 s |
| Hard | 6 min | 6 min 30 s | 3–4 | 105 s |

These times use the simulation clock. Rivals need the funds and rovers to launch. Choose **Large** and **Easy** for more time to build and scout. Select **New Game** on the top bar to pause the field and configure another match. **Back** or **Escape** resumes the current one. Starting a new match discards unsaved progress. The previous checkpoint remains until your next save.

## Diplomacy during play

Press **1** or click Diplomacy. Pick a commander to see their trust in you, current allies and negotiation options. **P** pauses the simulation while you decide. You can still negotiate while paused. Bots also negotiate directly with each other.

| Offer | What happens when both sides agree |
| --- | --- |
| **Offer Ceasefire** | Both sides stop fighting for 120 simulated seconds. Units, turrets, raids, outpost captures and sabotage stand down. Each side remains a rival for victory. Covert listening can break the ceasefire if detected. |
| **Share Live Intel** | Both sides hold fire and share live sensors for 120 seconds. You can see the partner's base, buildings and scouts on the map. Bots use partner sightings to prioritize caches. Explored terrain remains on the chart when the feed closes. |
| **Trade → Buy or Sell 40 Silica** | Offer 100, 120 or 150 CR for 40 raw silica. The seller needs enough unrefined stock or harvester cargo. The buyer needs a completed refinery. The load normally refines into 120 CR. Trading a load adds 5 trust each way and starts a 60-second wait for further deals with that commander. |
| **Trade → Buy License, Sell License or Offer Tech Swap** | Price a license at 100, 200 or 300 CR, or send two trucks in opposite directions. Both parties retain their original technology. A license grants 5% less incoming unit damage, 5% faster movement or 5% faster mining for this match. The effect depends on the seller's faction. Duplicate licenses cannot stack. A license delivery adds 7 trust each way. Each half of a swap earns 4. |
| **Demand Credits** | Ask for 100, 200 or 300 CR in exchange for 90 seconds of peace. Bots compare their forces and construction reserves before paying. Accepting a demand costs the demanding side 6 trust with the payer. A refusal strains relations on both sides. |

Incoming terms show what **you** pay or receive. You have 80 simulated seconds to accept, decline or counter a price. The game checks funds, cargo and ownership again when the deal closes. If a harvester has already unloaded, the sale may be unavailable until the next load. Credit demands settle immediately. Sales and swaps use physical shipments.

**Keeping a ceasefire** through its full term earns both parties 12 trust. **Break Ceasefire** requires confirmation and costs the breaker 35 trust with the other party. That pair cannot discuss an alliance for 180 seconds or trade for 120 seconds. Bots can break an agreement if they lose trust or see a military advantage. Check the Diplomatic Log for recent outcomes.

### Running a trade route

1. Open **1 → a commander → Trade → Trade Route**. Choose **Buy** or **Ship**. A standing route moves 40 silica for 120 CR, at most once every 90 simulated seconds. The route waits for stock, a working buyer refinery, enough funds and a clear road. Bots can propose routes to you or deal with each other. In Assisted mode or with Trade off, you decide which offers to accept.
2. Open **1 → Convoys** to see routes and trucks within sight. Pick a shipment and **Locate Convoy** to center the camera. Your trucks report their position and scout a 9 m radius. Gold bins carry silica and mint reels carry licenses. The chart shows your route through surveyed land.
3. Select fighters and **right-click a truck** on the field or chart. Friendly cargo gets an escort. Enemy cargo gets an intercept order. You can also click the truck and choose an order in its manifest. A ceasefire or alliance with either party blocks interception. **X** holds the selected unit and a move order redirects it.
4. Dispatch reserves the buyer’s credits and loads the goods. Delivery pays the seller, grants the cargo and builds trust. A captured shipment goes to the raider and the buyer gets a refund. A blocked road that stays closed for 30 seconds returns the load and payment.
5. The first hit costs trust with **both** parties, cancels your routes with them and blocks trade for 120 seconds and alliances for 180. Taking the truck costs more trust. To end a route peacefully, use **Convoys → Trade Routes → partner → Stop Route**. The partner loses 6 trust in you and trucks already on the road finish their runs.

A surviving truck carries its hit marker as it moves. The mark on the ground stays where the shot struck.

See a convoy on the map or inspect the two truck models and [Blender blueprint](docs/Freight.md).

### Alliances and support

**Propose Alliance** asks for a decision and can turn a ceasefire into a full alliance. A commander may decline and explain why. Use **Break Alliance** to withdraw. The first alliance change in Teams or Free for All switches to individual pacts and preserves every other pairing.

- When **PACT** appears, open the offer to accept or reject it. An unanswered offer expires. An attack between you and the proposer cancels the offer.
- **Diplomatic Log** shows the latest five decisions, including negotiations between bots. Use **Back** from a commander or an SOS to return to the roster. Bots review the field after the first minute and every 40 simulated seconds after that. They can accept, decline, propose or withdraw without an external model.
- **Trust** runs from 0 to 100. New rivals start at 50 and starting allies at 66. Aid and joint attacks build trust. Raids, captures, exposed intrusions and attacks on a partner damage it. Concentrated fire counts as a single incident whose cost rises if the attack destroys a building or takes loot. Low trust recovers gradually after hostilities stop.
- Each bot also weighs its own interests. A Warden seeks protection, a Flanker wants a second front and a Raider can prefer to attack a rich neighbor. A common attacker can bring rivals together. Striking another ally of your partner can cost you the pact. Bots honor new pacts for at least 120 simulated seconds. Starting alliances get 180 seconds. A refusal or breakup starts a waiting period for that pair.
- A pact cancels hostile orders between its members. A pact with you also closes active intrusions and shares vision. Ending the pact recalls allied guards and ends shared sight. Mapped terrain and earlier loot remain.

- **Request Guards** calls an available rover to your base. Allies also intercept incoming raids by common enemies. Each guard comes from that commander's patrol or paid reserves and travels across the map. It may arrive late. After arrival it stays on duty for about 90 seconds and can stay longer under attack.
- **SOS** marks an ally under attack on the chart. Select your fighters and open **1** to answer. **Send Support** sends just those fighters toward the danger. **Show Distress Call** moves the camera there. **Decline Request** leaves your units in place. Outside an emergency you can send support to the allied core.
- Select your squad, pick an ally, then choose **Joint Raid** and a mapped common enemy. An available allied rover approaches the enemy and waits for your column outside the base for up to 110 seconds from launch. A normal raid can also attract an allied escort automatically. A partner at peace with the target sits out.
- Pacts, trust, attack history, ceasefires, intel links, licenses, timers, pending terms, recent decisions, active allied guards and joint raids survive a checkpoint. Older saves keep existing relations and start without new agreements. Temporary calls for help are reassessed when play resumes.

## Your first six minutes

**Read the battlefield.** Use the top strip for the whole match. The logo centers home. Pause, speed and sound sit beside the resource counters. Click the chevron beside the planet name to fold the briefing and AEGIS queue while the simulation keeps running. Click again to restore them.

**Play by touch.** Tap **Build** to see all eight construction choices. Tap **Outpost** to check a site, then **Cancel** to return to your selection without paying. Rotate to landscape for a single row of orders. On shorter screens the radar moves above the row. The speed number cycles 1×, 2× and 4×. The round pause button stops the whole match.

**On phones with a cutout.** The landing screen and landscape controls leave room for the camera and system gestures. In portrait on screens narrower than 360 CSS pixels, longer command lists split into two rows. Move and Attack stay together at the upper left. These examples use Chrome touch emulation.

**Move the camera by touch.** Start both fingers over open ground. Spread to zoom into the point between them, pinch to pull back, drag together to pan or twist to turn. A pending Move or building preview stays armed through the gesture. The **+** and **−** controls also change zoom with one finger. Drag with one finger to select a group when no order is armed.

**Set formation facing.** Choose Move or Attack, touch the destination and pull in the direction the crew should face. Lift to issue the order. A tap still sends the crew directly or targets an enemy. Add a second finger on the field to adjust the camera and keep the order armed. For **Patrol**, tap two to eight points and choose **Start**.

**Give an order.** The controls beside the large portrait change with the selection. Hover an icon for range, cost, prerequisites or a shortcut. Attack and turret rings track actual reload times. Select the command core for an AEGIS upgrade. **Tech** opens the campaign research log and the tooltip identifies the relevant discovery and expedition.

**Build, train or locate.** **Build** shows prices and the power balance after each placement. **Foundry** starts placement and becomes **Train** once a foundry comes online. Each portrait shows its training time at the current power level. Select a paid order in the queue to cancel it and reclaim its credits. **Roster** finds robots and structures.

**Select a squad.** The large portrait shows the current selection, its order and health. The smaller fleet portraits show counts and combined health by unit type. Click one to select all available robots of that type across the map. Shift-click to add a type. Double-clicking a robot on the terrain selects that type only in the current view. With an order armed, follow the pointer prompt or press **Esc** to cancel. Compact screens temporarily hide the fleet row during notices.

**Plan the base.** Press **B** and choose a structure. The mint outline marks the site AEGIS recommends. It looks for a compact footprint, open vehicle exits and short ore routes. For a turret it favors exposed facilities. Compare the proposed coverage with existing dashed gold arcs. A dashed red arc marks a blocked site. You can choose any valid position.

See the assisted opening. Fresh matches start with AEGIS defense and base expansion enabled. Your Vanguard starts for Sundial at four seconds. It surveys the relay on arrival. In Assisted mode, press **F** when ready to open the timed connection. **X** stops the selected unit and holds it. **N** replaces its current order with another useful assignment such as recovering a cache, scouting a different frontier, intercepting a threat or finding a new vein. You can also give any direct order.

AEGIS plans a refinery, geothermal tap, turret and foundry. The first countdown is six seconds. The highlighted thumbnail is the next pending job. Click any thumbnail to move that building to the front, **Later** to send the first job to the back or **Skip** to keep AEGIS from building that type for this match. You can still build it manually. Paid construction continues. AEGIS uses paved sites, skips structures you built yourself and waits for income when necessary. It keeps a default buffer of 300 CR after ordinary purchases. Expansion sets the default buffer for outposts. Emergency purchases can use that buffer to restore mining. Your standing credit reserve still applies, even in an emergency. If the only affordable option is an unpaved refinery, AEGIS accepts the stability penalty.

**I → Base Expansion** lets AEGIS keep spending after the opening. It buys power, radar, replacement workers and combat units, upgrades its own tiers, sends scouts and builds outposts near deposits it can see. It protects the perimeter and can assign spare rovers to guard freight when Defense is on. The same costs, build times, sight, placement and unit limits apply. Switching off expansion leaves the opening queue and other task switches alone. Earlier saves require opting in.

Press **0** or **Pause AI** to suspend AEGIS while field time continues. Manual orders, active construction and agreed trade routes continue. Automated guards and scouts stand down, the opening rover waits and crawlers finish deliveries before taking a break. Resume with **0**. Use **P** to pause the whole field. **I** opens the per-task switches and upgrades. The terminal command `ai off` switches off model requests independently.

### Explore and compete for first finds

Press **Tab** to open the sector chart. Maps have 35 to 97 mineral fields depending on size and bot count. Gold pings mark known caches. Select a fighter and click a gold marker on the large chart to send the closest selected fighter. Click ordinary terrain on the chart to move the camera. **G** scouts a point and returns. **H** takes the camera home.

There are **24 to 51 caches per map**, with locations and prizes determined by the world seed. Each commander's region starts with one of each prize and the rest are scattered across the desert. A fighter must get within 4 m. The first faction there takes the only reward. On the same simulation step, the closest vehicle wins, with a seeded tiebreaker. The chart shows each side's finds and your current bonuses. A checkpoint keeps the claim history. The optional two-player relay connects raids between separate campaigns, each with its own map.

| Find | Reward |
| --- | --- |
| Credit case | 240 CR immediately |
| Drive core | 4% more movement speed per core for the whole fleet |
| Survey key | 2 m more sight per key and a signal for the nearest undiscovered cache. A rival uses the intelligence to send its next expedition sooner. |

Drive cores and survey keys stack three times each. Later finds of the same kind pay 240 CR. Kinetix reduces incoming unit damage by 10%, Cipher-Vane travels 10% faster and Aether-Dynamics extracts ore 10% faster. Choose your syndicate on the setup screen.

On Normal at **1×**, regular rival outpost expeditions can depart after six minutes and regular attacks on your core after seven. Scheduled home attacks are at least 150 seconds apart. The clock runs four times as fast at **4×**. A Siege counterattack, close encounters, defending territory, retaliating against an exposed intrusion and paired player raids remain possible during exploration.

## Win a skirmish on Kharos IV

Recover the Tier-3 blueprint from the Precursor Vault and loot each hostile core. When you have no enemies, the blueprint completes your mission. Play continues after the victory message.

1. To manage construction yourself, press **0** to pause AEGIS, then **B** for construction. Select **3×3 slab pad** and click the dark basalt just left of the command core. Pick **Silica refinery** and center it on the pad. The green outline confirms a full foundation. A refinery and its nine slabs cost 780 CR. Construction takes 20 simulated seconds.
2. Select the refinery and click **Crawler** once it comes online. With assistance running, the free crawler seeks crystals automatically. Use Harvest for a manual job while paused. Click a crystal patch to redirect it. **Unload** or right-clicking a refinery sends it back. A full cargo of 100 produces 300 CR. Each deposit starts with 900 silica.
3. Add a **Geothermal tap** below the core. Follow it with a **Bot foundry** once the crawler pays for it. Click the foundry and **Train** to queue up to five robots. The top speed key cycles through 1×, 2× and 4×. Use **P** to pause field time. Network transfers and trace timers continue.
4. Build a **Radar array** for long-range sight, turret stealth detection and early warnings when a column leaves a rival base. The survey shows local contacts even without radar. **Pulse turrets** fire automatically within 16 m when the grid has power.
5. With rivals enabled, press **R**, select **Trace access log** and click the revealed raid target. Rovers and saboteurs leave together. The camera follows the lead unit. Press **H** to return the view to the plateau. Incoming fire, cargo and routes appear directly over the map.

### Scout the desert

Select a rover or a Spectre, press **G** or click **Scout**, then pick a point on the terrain or the survey in the lower left. **Space** follows the scout. Try the northeast corner, about a fifth of the way in from both edges. A blue ring marks the destination. Scouts turn back on arrival, near an enemy unit or on approach to a rival core. Use **V** to hold a forward observation position instead.

- Dark blue fog covers unknown terrain. Muted ground records where you have been. Full color marks current sight. The percentage beside the survey is the fraction of cells mapped.
- Rovers see 20 m. Spectres, drones and your core see 23 m. A powered turret sees 18 m. Other units and completed buildings see 13 m. An operational radar extends its local view to 48 m. Losing power or a radar scramble removes the bonus.
- Contact with a rival core adds its address to the raid list. Tracing or triangulating also marks a core. An outline on the survey stores a known position. Enemy movement, work, damage and construction progress disappear when you lose sight. A focus-fire order ends if the target escapes into fog.
- Survey mineral fields to unlock them for autonomous crawlers. Construction needs current sight. See the scouting view and a rival base under construction.

### Fight a living rival

Active rival commanders each start with a core, one reserve rover and a prepaid refinery under construction. They choose basalt sites based on access, ore, available space, nearby threats and the campaign seed. Blocking a building site or destroying a structure can change the next choice. Their first crawlers deploy after 14 simulated seconds. Their budgets then fund a geothermal tap, a bot foundry and a turret.

Once a rival can afford a second refinery, it looks for a rich vein away from its core. Each rival can build a forward base and operate captured refineries at the same time. Each gets its own crawler and can build a guard turret. Look for diamonds in each commander's color on the survey. A hollow diamond marks a building under construction or last seen outside current sight. The crawler hauls its loads back to the outpost. An exhausted or inaccessible mine can send the rival looking for another site.

Rival crawlers compete for the same deposits as yours. Each load carries up to 48 silica and sells for the local ore price. Their owners can replace lost refineries and crawlers on credit, paying the balance from the next deliveries. Their foundries pay 350 CR per rover and take 10 seconds at full power. Destroying a tap slows production and shuts down the industrial turrets.

Right-click a visible crawler or patrol to pursue it. Right-click a visible industrial structure to concentrate fire on it. Strike a refinery to interrupt deliveries or a foundry to stop reinforcements. The enemy will try to rebuild. A right-click on the core itself orders a vault raid.

Guards patrol five waypoints including the forward outpost when active. A rival can commit up to three paid rovers against a strong defense. Attackers compare turret coverage, rover positions and building health. They can flank the core, silence a turret, cut power or disrupt production. Watch the labels on visible raiders. Moving a defending squad or bringing a turret online during the approach can change their route. Three hits on the core let raiders steal resources and head back to patrol.

Try **4×** for about 30 seconds, then return to **1×**. Select the starting group, press **G** and click a distant vein on the survey. On the default campaign, try the vein southeast of home. **Space** follows the scouts, **H** jumps home and **P** freezes the battlefield while you issue defensive orders. See a forward outpost.

### Claim a forward outpost

1. **Build** by moving a rover beyond 20 m from the command core. Keep it near a live deposit so the ground stays in sight. **O** opens the outpost placement tool. Green diamonds mark valid centers on open basalt within 21 m of a surveyed vein. Click a diamond to spend 780 CR. After 20 simulated seconds the 3×3 pad and refinery supply a free crawler, draw 40 MW and let you extend the grid. For a first site, move southeast toward the crystals and check the shelf immediately south of them.
2. **Capture** by destroying the rival outpost turret while leaving the refinery standing. A turret under construction only stops capture when it comes online. Select rovers or saboteurs and press **K**, then click the visible, operating outpost refinery. Get at least one unit within 9 m and keep hostile fighters outside 12 m for six continuous seconds. The thin line on the ground marks the 9 m capture zone. During a takeover, the longer bar under the caption shows capture progress and the shorter bar shows the refinery’s health. **Contested** means a defender has interrupted the hold. Losing control resets the countdown. Giving every occupier another order cancels capture.
3. **Hold** the new position. The refinery keeps its remaining health. Your crew arrives with a new crawler and the rival crew withdraws. Repair the refinery if needed and use a patrol or turret to cover the supply route. Your outposts appear as mint diamonds.

**Y** or the color legend toggles territory on the terrain and survey. Mint marks your control. Match each numbered marker to the commander's color on the chart. Hatching follows the perimeter of each visible core or working outpost. A hollow diamond records the last sighting outside current vision.

Rivals can seize your outposts or each other's and prioritize recovering lost ground. Up to four reserve rovers can break an active guard and occupy the refinery. Six uninterrupted seconds within 9 m transfers the site with its current health. Bring a fighter within 12 m to contest and reset the timer. Watch the progress bar and survey ring. Intercepting loaded rival crawlers can also fund a rival's next move.

### AEGIS assistance

Press **I** or click AEGIS on the top bar. Click a task on the left to locate its recommendation and preview the route when available. Use the independent switches on the right to delegate tasks. Fresh games start with defense on. Previously saved settings are respected. These decisions run locally without a model server.

| Tier | One-time price | What unlocks |
| --- | ---: | --- |
| 1 | Included | Advice on hauling, defense, exploration and repairs. One fighter investigates ordinary intruders within 14 m. A spotted assault calls up to three fighters from within 56 m. |
| 2 | 400 CR | **Auto haul** balances available crawlers across deposits. It scores both legs, traffic, dune exposure and visible threats. **Auto defense** can send two guards against ordinary intruders or call up to four fighters from within 90 m against an assault. |
| 3 | 750 CR | **Coordinate** dispatches up to six fighters from across the map, splits reserves among simultaneous threats, holds back a core guard when possible and sends help inside contested outposts. **Counterattack** highlights a visible target once the immediate danger passes. You can order an attack or a recapture directly. Full Auto also plans raids on hostile cores. **Auto scout** sends a healthy idle fighter to retrieve nearby caches or expand the surveyed area. **Auto repair** fixes unstable buildings or those below 80% health, leaving at least 600 CR or your higher standing reserve available. |

A spotted raider within 34 m of a completed structure triggers the assault response. **Selected idle fighters can defend home.** AEGIS leaves patrols, held fighters, active manual orders and units below 25% health alone. If you see a warning about unavailable guards, check **I** for an active Defense switch and give a direct attack order with **C**. Use **X** to hold a unit. With automatic hauling enabled, an idle crawler can wait for a safe route. You can still assign a deposit directly. When automatic hauling is off, ordinary crawlers continue their original nearest-deposit routine.

### Command a squad

Fresh campaigns deploy two Vanguard rovers and a Spectre saboteur. Drag a box around them, press **Z** for a wedge, then hold the right mouse button over the destination and drag toward the enemy. The rings show the landing positions and arrows indicate facing. Release to commit. Units route around structures individually and take nearby open positions where a formation overlaps a building.

Press **R**, use **Trace access log** and close the menu. Right-click the revealed battery on the survey map to send just the selected fighters. Press **Space** to track them. The **Raids** menu and the terminal raid command still deploy all available fighters.

### Controls

| Control | Effect |
| --- | --- |
| Left-click or tap a unit | Select one unit. Click open ground to move. |
| Double-click a unit | Select matching units in view. Hold Shift to add that type to your squad. |
| Left-drag / Shift-drag | Select friendly units inside the box / add them to the selection. |
| Shift-click / All | Toggle one unit / select all available combat robots. |
| Right-click / V then click | Give a context order / move to a point. Right-click an enemy to pursue and focus fire. |
| O / K | Place a forward outpost / order the selected fighters to capture a visible rival outpost refinery. |
| J then 2–8 clicks | Mark a patrol loop on the ground or survey. Press J, Enter or Start to begin, or click the first marker again. Point eight closes it automatically. Escape cancels the draft. |
| L or right-click with a foundry selected | Set a rally point for that foundry. With L, click the ground or survey. Target the foundry itself to clear the flag. New recruits assemble with spacing. |
| Tab / Y | Expand the chart / toggle territorial borders. |
| 8 or Galaxy | Choose or plan a campaign landing. Press U in the galaxy to view level unlocks. |
| 7 or World | In Campaign, open the live atlas, expeditions, forecast, standings and settlement controls. |
| 1 or Diplomacy | Manage convoys, negotiate peace, trade, share intel, demand credits, manage alliances or coordinate support. |
| 0 / N | Pause or resume AEGIS / give the selected units new assignments. |
| 2 or Plans | Review, approve, redirect or cancel one AEGIS order. |
| 3 or I → Orders | Set minimum credits, defenders per base, factions to avoid and decisions requiring approval. |
| 4 or I → Presets | Save live priorities and rules, preview a slot, switch presets or restore Standard. |
| 5 or 4 → Auto-Switch | Set triggers, hold a strategy, revert to earlier settings or resume automatic switches. |
| I | Change priorities, start Full Auto, take command, manage tasks or buy upgrades. |
| G then click | Scout a point on the terrain or survey and automatically return. |
| C then click | Attack an enemy or raid a revealed core. On open ground, stop to fight contacts along the way and resume the route when clear. |
| Z / Regroup | Cycle line, wedge and column for the next order / form up at the squad's center facing the top of the view. |
| Right-drag from the destination | Preview formation and set arrival facing. Press Escape before release to cancel. |
| U or Roster | Select a robot or building from the roster. Shift-click robots to edit the group. |
| Space or the large portrait | Track the selected group or center a selected building. |
| X or Hold | Cancel orders for the selection. Choose Harvest or Rescue to restart autonomous work. |
| Move the mouse to an edge or corner | Pan in that direction. Move inward to stop. If the pointer exits the window, the camera glides for up to 0.45 seconds. Switching windows stops it immediately. |
| Middle-drag, Alt + left-drag, WASD or arrows | Pan manually. |
| Click or drag the minimap | Jump or scroll to that position. Right-click it to send the selection. |
| Scroll wheel or + and − | Zoom from 16 to 144 for a wide view. The numeric keypad also works. Q and E rotate. |
| B, R and H | Construction, raid control and base view. |
| P and M | Pause field time and mute or restore all sound. Click the speaker to adjust the music and effects separately. |
| F or Link | Drive the initial Vanguard to the highlighted relay and establish a link. |
| Read Tape, −, + and Lock | Tune the recording. Bracket keys adjust frequency. F performs the next relay action. |
| 6 or OPS | Open the [Signal Desk](#signal-desk) for intelligence, sabotage and defense. |
| T and Escape | Open the terminal and return to the same field. Escape also cancels a drag, a pending command or placement, and dismisses menus, the tuner and selection. |
| Up and Down in the terminal | Recall commands. Tab completes a partial command or file. |

### Construction and survival

Each cell on every map spans 2 × 2 m. The core covers 5 × 5 cells. Utility structures cover 3 × 3. Place the entire footprint on basalt within two tiles of a powered building. The outpost kit can establish a new build area. The orange outline warns of incomplete concrete. Bare structures start at 60% integrity and lose 0.2% of maximum integrity per simulated second until repaired. Select the structure and press **Fix** to pay the displayed price. A red outline explains a blocked site. Escape or right-click cancels placement.

The core supplies 50 MW. A geothermal tap adds 150 MW. A deficit disables radar and pulse fire and halves foundry speed. The control bar shows net MW, credits, unrefined stock and seismic activity. On dunes, movement and extraction raise vibration. At 100%, evacuate ground robots from the red 8 m radius or move onto basalt within nine simulated seconds. A SkyCrane automatically lifts threatened, full or badly damaged units. A destroyed starter rover redeploys after 18 seconds. The core survives at one integrity point. When funds fall below 600 CR a reserve pays 10 CR every three seconds.

Kinetix armor reduces incoming robot damage by 10%. Cipher-Vane extends a Spectre's temporary conversion from eight to twelve seconds. Aether-Dynamics repairs 60% of maximum integrity on airlift delivery instead of 35%. Recovering the SkyCrane blueprint increases flight speed by 35%. The tech catalog also describes the syndicates' research paths.

### Ghost Trail

Tape A carries an encoded address. Match the dial to the last number of the decoded address. On Tape B, subtract drift from carrier. A successful lock starts the required software transfer. After each transfer select **Scrub + Exit** and **Link** to reach the next objective. At the vault, download the blueprint, return to the local shell and use **Save** in the terminal. Use **Load** there to restore the checkpoint after a reload.

## Signal Desk

Press **6** or **OPS** during a match, or open the terminal with **T** and enter `ops`. Use **Pause** to study the desk or its compact layout. **Resume** restarts field time. **Shell** returns to the prompt and **Esc** returns to the map. Leaving the desk keeps a transmission running.

1. Pick a commander with the arrows or type `target West`. Each 90 seconds of field time gives you **one intercept across all commanders**.
2. Read the six beats, apply the clue below and pick the matching channel (`tune 1`, `tune 2` or `tune 3`).
3. Choose **Listen** or **Jam**. Transmission takes four seconds. Use `abort` before it finishes to keep the tape.

**Listen** reports credits, ready forces, the next wave estimate and a likely target. During opening peace (8 minutes on Easy, 6 on Normal or Hard), it also marks the nearest uncharted, unclaimed cache if one remains. Send a scout to claim it. With zero bots, the relay offers cache leads alone. After opening peace, listening reveals a commander's core, patrols and moving shipments for 25 seconds. If cargo is en route, the report identifies one shipment, its endpoints and price. Normal convoy rules still apply. **Locate** jumps to a cache or the tapped core.

**Jam** targets one hostile commander after opening peace. Time the 25-second disruption to support your attack. A new pact with the target cancels sabotage.

| Tape | Matching channel | Jam effect |
| --- | --- | --- |
| False muster | Read right to left | Delay reinforcements and raids already in preparation. Deployed units keep moving. |
| Night shift | Swap every high and low beat | Silence core and perimeter guns. |
| Empty hoppers | Move the first beat to the end | Halt construction and ore processing, including at outposts. |

**Exposure** is certain on a wrong channel against a commander. A correct match can succeed and still expose you. Check the odds on Listen or Jam. Spying on allies or ceasefire partners adds 22 percentage points to the base risk. Better Ghost Trail software and an open shell on the target lower it. Attempts raise heat, which falls by 10 each window.

Getting caught costs 16 trust with a rival, 35 with a ceasefire partner or 28 with an ally. It breaks a ceasefire and ends shared intel. A voluntary alliance breaks below 40 trust. Team assignments survive the incident. The target cancels standing routes, blocks new trade for 120 seconds and delays alliance talks for 180 seconds.

### Delegate intercepts

Press **3** and cycle **Spy**. Enable **Full Auto** with Aggression above Off, then return to the field. AEGIS shares your tape and exposure risk. It skips allies, ceasefire partners, excluded commanders and active trade routes.

| Spy mode | How AEGIS uses the tape |
| --- | --- |
| Off | Leaves every tape to you. |
| Intel | Listens for enemy plans. Gives you the first eight seconds of each tape and waits if heat is too high for your Aggression setting. |
| Support (default) | Also saves a tape for an AI-led raid. After opening peace, AEGIS starts a four-second jam when the lead raider is about seven seconds or less from the core perimeter. Recalling or redirecting the last raider cancels that transmission. |
| Ask | Proposes an intercept and waits. When **ASK 6** appears, press **6** to review the target, risk and reason. **Authorize** (`authorize`) approves this one transmission. **Skip Tape** (`skip`) leaves this window to you. Raid approval remains separate under **2**. |

Opening the terminal prevents new automatic intercepts. Picking a target, tuning a channel or aborting a transmission reserves the rest of that tape for you. Watch can still defend your base.

Successful listens by you or AEGIS inform raid planning for **180 simulated seconds**. Check **2 → Raid** for force strength and the estimated next wave. Rich, lightly guarded cores and commanders preparing to strike you within a minute move up the list. Standing exclusions, approval and garrison requirements still apply.

### Rival espionage

After opening peace, hostile bots can survey one another’s credits and guards every 90 seconds. They use those reports to select targets. A bot can interrupt industry between raids or silence guns as its raiders approach. The outage lasts 12 seconds, with at least 60 seconds between bot disruptions against the same target. Exposure and sabotage can damage trust. You receive alerts when either core is in sight. On desktop, **Last RX** shows the latest incident.

### Defend your base

From the earliest scheduled home raid (9 minutes on Easy, 7 on Normal, 6½ on Hard), hostile bots can target your radar, pulse turrets or foundry queue. You get **22 seconds** to respond. Defense uses credits and stays available even after you spend your tape. Once a threat clears, you have at least 105 seconds before the next warning.

| Command | Cost | Result |
| --- | ---: | --- |
| `guard` | 50 CR | Block the incoming outage. |
| `decoy` | 120 CR | Block it, mark the attacker and delay its next raid by up to 30 seconds. |
| `repair` | 90 CR | Restore an affected system immediately. Otherwise it recovers after 18 seconds. |

Press **3 → Cyber** to choose a response. **Auto** (default) guards in Full Auto. **Guard** and **Counter** also protect you in Assisted. Counter prefers a decoy when Aggression is on, the attacker is outside your exclusion list and credits allow. Otherwise it falls back to Guard. **Off** leaves the response to you.

With **Watch** on and Defense enabled, AEGIS responds in the last five seconds of the warning. It can repair an outage with more than five seconds left. AEGIS must be running and able to pay above your credit reserve. Manual purchases can spend that reserve. Toggle **Watch** (`watch`) on the desk to override automatic protection until you apply a preset or change your Cyber order.

## Play by command

At your home prompt type `scan`, `whois 192.0.2.17`, then `crack 192.0.2.17`. Once connected, type `ls` and `cat ghost.log`. Run the recording's `base64` command with the original capitalization. Submit `decode <ip>` at the source. Take `download cracker_v2.bin` before leaving. Run `scrub_log` immediately before `disconnect`. Follow the revealed address, solve the second recording and take `cracker_v3.bin`. The vault holds `skycrane_t3.bp`. Enter `help` for every command.

A remote connection starts with 150 seconds. Use `proxy` on a remote node to pool its CPU. At home use `bounce <proxy> ... <target>`, then `crack <target>`. Each distinct owned hop adds 60 seconds. Firewall time in seconds is 1,600 × firewall level / pooled MHz. File transfers use the slowest link in the chain. Disconnect during an operation to cancel it. A timeout ends the session without cleaning the remote log.

Use `cat access.log` and `trace_log` to investigate. With a rival present, the home log starts with an inbound probe. Reconnect to a remote node to trace your previous visit. `spoof_log <fake_ip>` replaces your chain with a decoy that cannot reveal another base's coordinates. New on-node actions leave fresh evidence after cleanup. Logs retain 96 entries with simulation timestamps. All node addresses, files, tools and traces exist in memory. The virtual network commands never operate on real systems. Only the opt-in model and peer commands use local network connections.

To replay a seed, choose the same size, bot count, difficulty and sides, then use a command such as `new 2 173 confirm` at the home terminal. For the original fixed terrain and two rivals on Normal, use `new 2 173 classic confirm`. The first number chooses Kinetix Corp (1), Cipher-Vane Collective (2) or Aether-Dynamics (3). The second is a seed from 0 to 2147483647. Restarting discards unsaved progress. The previous checkpoint remains until the next save.

## Turn signals into raids

In a two-bot free for all, use `scan` on Sundial to discover West Battery. Return home with the version 2 tool. From home run `crack 192.0.2.96`, then `triangulate` when the shell opens. Use `inject_bomb turret_disable`, then `scrub_log` and `disconnect`. Return to the field and select the target in **Raids**, click its revealed core or use `raid 192.0.2.96`. The initial probe in the home log points to East Battery. The rival addresses belong to the simulation.

Each rival core accepts one pending bomb. Crossing its 17 m perimeter with a friendly combat robot activates the payload for 25 seconds. `turret_disable` suppresses fire. `radar_blind` reduces detection to 8 m and masks stealth. `rogue_bots` converts deployed enemy rovers and draws out a reserve if available. Leaving an identifiable track gives the rival a 15-second retaliation countdown.

Three successful hits by a raider yield up to 600 CR. The rival seals the vault for 100 seconds and your group returns home. Your own core protects three blueprint slots and at least 25% of both credit and raw silica reserves across an attack wave.

## Local AI and multiplayer

Use **Raids → Consult AEGIS** or enter `aegis`. The terminal keeps the full advisory. Industry, patrols, defenses and assaults run continuously during field time, including while the terminal is open. Warlords reconsider their strategy every 65 simulated seconds. The default `ai off` uses deterministic choices. A local model can advise and select game actions. The optional two-player relay carries status, messages, raid orders and loot between trusted clients on the same computer. See [model setup, CORS and two-player commands](relay/README.md) and [the warlord action schema](data/warlord_action.schema.json).

## Sound

The original score pairs plucked strings, reeds, bass and glassy synths. Drums and low brass join when combat starts. Alerts briefly lower the music. Weapon sounds follow their position in the camera view.

Open the sound mixer to cycle music or effects in 25% steps. Press **M** for master mute. Preferences are stored separately from your campaign in `user://sound.cfg`. Browsers may wait for the first click before playing audio.

The rendered tracks and 20 effects are included. To regenerate them, run [make_score.py](docs/make_score.py) with Python, NumPy and ffmpeg, then [make_fx.py](docs/make_fx.py) with Python and NumPy. Reimport the project in Godot after editing audio.

## Checkpoints

Signal Desk saves retain the tape, transmission, heat, reports, live effects, pending approval, manual control, Watch override, threats and recovery timers. Rivals keep their own intelligence and cooldowns. Older saves and presets without cyber orders default to Support and Auto.

Save at the home shell. Version 4 checkpoints store the match type, teams and bilateral pacts. Version 3 checkpoints load as free for all and keep their original layout. Both versions rebuild the exact terrain and starting positions from the original settings. The local file `user://signal_silica.json` holds the virtual network, generator seed, map size, bot count, difficulty, syndicate, resources, structures, paving, orders, deposits, robots, raid targets, vaults, seismic state and warlord clocks. The checkpoint retains charted terrain, core intelligence, scout missions, formation choice, individual raid return positions, rival construction coordinates, outpost assignments, captures in progress, player patrol routes, foundry flags, rally orders, AEGIS upgrades, standing orders, per-base guard targets, the opening queue, skipped structures, Full Auto mode, priorities, automatic raid assignments and timers, pending plans, redirected targets, cancellation delays, trade routes, in-transit cargo, reserved credits, escort and interception assignments, cache ownership, the exploration timer, rival patrols and wave timers. Attackers reassess targets on load. Older saves keep the original grid coordinates of buildings and the central survey. Rival cores move to the new outer plateaus. The automated building queue only starts on a new match. Older checkpoints start with sight around their existing forces. Existing version 2 checkpoints keep their original roster. Version 1 saves start on a fresh plateau. The open review panel closes on load and automatic countdowns resume with AEGIS. Plans requiring approval remain held. Checkpoints without standing orders keep the standard spending buffers, mobile defense and timed decisions. Restoring a checkpoint reopens the local shell, resumes raids and lets autonomous workers reassess their jobs. Selection, manual move and focus-fire orders, pending HTTP requests and live peer sessions reset. An active Gold rush saves both sides’ remaining unload times and suspends rival catch-up until play resumes. On other maps, offline catch-up is limited to eight deliveries per working rival refinery, using carried cargo and available silica at the assigned deposit. The checksum detects accidental damage. Local saves are editable. Browser storage and desktop storage are separate.
