# Assemble DUSTCLAIM in Godot

Import [`res://project.godot`](../project.godot) in Godot 4.8. Let the editor import the fonts and textures, then press **F5**. The project already contains the scenes, autoloads and connections described below. To rebuild the hierarchy manually, create the component scenes first and preserve the exact node names and parent relationships.

## Project settings

Use the Compatibility renderer. Set the viewport to 1280 × 800, the stretch mode to `canvas_items` and the aspect to `expand`. Set the main scene to `res://scenes/Main.tscn`.

For Web, keep the custom shell `res://assets/web/landing.html` and set `html/canvas_resize_policy=0` together. The shell uses the browser's safe area and dynamic viewport height. A ResizeObserver keeps the drawing buffer at the display pixel density of that rectangle, including after a rotation. Keep the canvas `touchcancel` listener ahead of engine startup. `RelayField` checks its counter because the Web build can report a canceled finger as a normal release.

In **Project Settings → Globals → Autoload**, enable these scripts in order. Each creates a `Node` under `/root`. Use the first column as its singleton name.

| Singleton | Script | Global class |
| --- | --- | --- |
| `GameState` | [`res://autoload/GameState.gd`](../autoload/GameState.gd) | `CampaignState` |
| `NetworkSim` | [`res://autoload/NetworkSim.gd`](../autoload/NetworkSim.gd) | `VirtualNetwork` |
| `LLMBridge` | [`res://autoload/LLMBridge.gd`](../autoload/LLMBridge.gd) | `WarlordBridge` |
| `AudioSynth` | [`res://autoload/AudioSynth.gd`](../autoload/AudioSynth.gd) | `CassetteSynth` |

Keep the catalogs `res://data/units_buildings.json` and `res://data/syndicate_tech.json` and the action schema `res://data/warlord_action.schema.json` available at runtime. The network reads the selected syndicate's starting software when it creates the home node.

## Editor trees

Indentation indicates a child node. An instance brings its complete subtree and attached scripts into the parent scene. Keep the 3D scene roots at the identity transform.

### [`res://scenes/terminal/NetworkMapGraph.tscn`](../scenes/terminal/NetworkMapGraph.tscn)

    NetworkMapGraph (GraphEdit)
      Links (Control, res://scripts/terminal/NetworkMapGraph.gd)

Enable clipping on the graph, set its mouse filter to Ignore and hide the grid, menu and minimap. Give `Links` full-rect anchors. Its `NetworkLinks` script draws the discovered nodes and route and handles pointer input.

### [`res://scenes/terminal/TerminalWindow.tscn`](../scenes/terminal/TerminalWindow.tscn)

    TerminalWindow (Control, res://scripts/terminal/TerminalWindow.gd)
      CommandParser (Node, res://scripts/terminal/CommandParser.gd)
      Field (Button)
      Save (Button)
      Load (Button)
      Log (RichTextLabel)
      Clear (Button)
      Shortcuts (HBoxContainer)
      Command (LineEdit)
      Run (Button)
      NetworkMapGraph (GraphEdit, instance of res://scenes/terminal/NetworkMapGraph.tscn)
      Objective (Label)
      Trace (Label)
      Job (ProgressBar)

Set the root to Full Rect with the bundled JetBrains Mono font at 16 px. Enable scroll following, text selection and the context menu on `Log`. Set `Command.max_length` to 256 and enable **Keep Editing on Text Submit**. Start `Job` hidden with maximum 1, step 0.001 and percentage display off. The root script, `TerminalOS`, positions the controls and creates five shortcut buttons. It hides `Field` when this scene runs alone.

Run **F5** and start a match to use the [Signal Desk](../FIELD-GUIDE.md#signal-desk). Press **6** or click **OPS**. The alternative is **T** followed by `ops` at the prompt. Standalone **F6** has no field simulation. Leave the following children to the terminal script. The names below are runtime references.

    Interface/Terminal (TerminalOS)
      desk (Control, res://scripts/terminal/SignalPanel.gd)
        keys[key] (Button, one per key)

`TerminalOS._ready()` adds the hidden [SignalPanel](../scripts/terminal/SignalPanel.gd) and connects the parser. The panel creates 17 buttons in order with keys `shell`, `pause`, `prev`, `next`, `tune 1`, `tune 2`, `tune 3`, `listen`, `jam`, `abort`, `guard`, `decoy`, `repair`, `watch`, `locate`, `authorize` and `skip`. The panel draws the tape, timers, report and intercept approval. The command line stays available. **Shell** restores the prompt view and **Escape** returns to the field.

### [`res://scenes/world/UnitBase.tscn`](../scenes/world/UnitBase.tscn)

    Unit (Node3D, res://scripts/world/UnitBase.gd)
      Agent (NavigationAgent3D)

Set the agent's radius to 1.4 m, path distance to 0.6 m and target distance to 0.8 m. The field controller builds the navigation mesh and computes routes. `UnitBase.configure()` installs the model and aligns it to the terrain.

### [`res://scenes/world/BuildingBase.tscn`](../scenes/world/BuildingBase.tscn)

    BuildingBase (StaticBody3D, res://scripts/world/BuildingBase.gd)
      CollisionShape3D (CollisionShape3D)

Leave the shape assignment to `BuildingBase._ready()`. It creates a `BoxShape3D` of 10 × 5 × 10 m for the core and 6 × 3.8 × 6 m for other buildings. `BuildingBase.refresh` applies wear to the model. `FieldHUD._structure_health` places screen-space bars for damaged buildings after reserving controls, units and active captures. `CommandBar` shows the selected building’s exact HP while damaged. Construction retains its gold progress strip. GridBuilder and RivalIndustry pass remaining time to RelayModels.construct. The four temporary meshes share the trim material. The complete model retains its original joints and replaces them on commissioning.

### [`res://scenes/world/TacticalWorld.tscn`](../scenes/world/TacticalWorld.tscn)

    RelayField (Node3D, res://scripts/world/RelayField.gd)
      Day (WorldEnvironment)
      Sun (DirectionalLight3D)
      Terrain (Node3D, res://scripts/world/KharosTerrain.gd)
      Sites (Node3D)
      Rover (Node3D, instance of res://scenes/world/UnitBase.tscn)
      Operations (Node3D, res://scripts/world/FieldOperations.gd)
      Navigation (NavigationRegion3D)
      Camera (Camera3D)
      Interface (CanvasLayer)
        HUD (Control, res://scripts/world/FieldHUD.gd)
        Terminal (Control, instance of res://scenes/terminal/TerminalWindow.tscn)

Use the scene's `Day` environment resource. Set the sun rotation to (−36°, −50°, 0°), energy to 0.72 and shadows on. Make `Camera` current with orthographic projection, initial size 29 and far distance 146 m. The controller applies the active zoom and rotation. Give `HUD` full-rect anchors and an Ignore mouse filter. Start `Terminal` hidden. Both views share the same running world. When the tactical scene is the entry point, its controller opens match setup before the first simulation tick. The game regenerates navigation, terrain, sites and fog after choosing a match or restoring a checkpoint.

### [`res://scenes/Main.tscn`](../scenes/Main.tscn)

    Main (Node3D, instance of res://scenes/world/TacticalWorld.tscn)

### [`res://scenes/world/RelayField.tscn`](../scenes/world/RelayField.tscn)

    RelayField (Node3D, instance of res://scenes/world/TacticalWorld.tscn)

Both entry scenes inherit the `RelayField.gd` script and the complete tactical tree. Use one entry scene per game. The second keeps the earlier field scene path available.

### [`res://relay/Server.tscn`](../relay/Server.tscn)

    Server (Node, res://relay/Server.gd)

Run this optional scene in a separate native process with `godot --headless --path . res://relay/Server.tscn`. The `RelayServer` class listens on loopback port 18743. It polls a `TCPServer` and each `WebSocketPeer` in `_process()` and closes them in `_exit_tree()`. These objects are held in memory. The server scene has no child nodes or signal connections. See [local relay setup](../relay/README.md) to pair two clients.

## Runtime children

Use the editor's **Remote** scene tree while playing to inspect these objects. The scripts create them automatically. Names in backticks such as `grid`, `hazard` and `battle` below identify GDScript fields when Godot assigns the node name.

| Parent | Children and creation rule |
| --- | --- |
| `LLMBridge` | An `HTTPRequest` child per active local model request, including a new child for a retry. The bridge releases each request after completion or cancellation. |
| `AudioSynth` | Two synchronized `AudioStreamPlayer` children loop the MP3 tracks under `res://assets/audio/`. Seven `AudioStreamPlayer2D` children play the spatial weapon, armor, impact and touchdown cues. Thirteen `AudioStreamPlayer` children play the other effects, including the offscreen alarm. The 20 WAV files are in `res://assets/audio/fx/`. |
| `Interface/MatchSetup` | [MatchSetup](../scripts/world/MatchSetup.gd) is a full-rect Control created by RelayField. Its 51 BaseButtons include Practice on original Kharos IV, Motion, Galaxy, Original/Frontier, two campaign paths, three factions, five sizes, eight bot counts, three difficulties, three formats, eight names, eight side selectors, the roster toggle, two preset arrows, Reroll, Load Save, Back and Make Landfall or Start Match. RelayField owns [AegisPresets](../scripts/world/AegisPresets.gd) and shares it with MatchSetup. FieldOperations samples automatic switches before plan execution. It saves the return settings, active condition, clear timer and hold state with the match. Skirmish uses the Kharos panorama. Campaign reads the selected cell from `res://assets/textures/landfalls.png`. |
| Kharos orders and practice | [FieldWheel](../scripts/world/FieldWheel.gd) attaches the FieldOrders BaseButton and selector to FieldHUD. [KharosLesson](../scripts/world/KharosLesson.gd) adds two BaseButtons to the HUD fold in Practice. The local selector and direct strip share command checks. |
| Kharos sound | [KharosSoundBank](../autoload/KharosMix.gd) limits the field mix to eight active voices using 18 WAV files in `res://assets/audio/kharos/`. The ordinary effects bank is restored on departure. |
| `Interface/Landing` | During Web generation of a different map, a temporary `MatchSetup.Landing` control displays the current terrain, routing and survey progress. It is removed before simulation starts. |
| `Interface/FrontierDispatch` | RelayField adds this [Control](../scripts/world/FrontierDispatch.gd) between MatchSetup and GalaxyMap, then calls `setup(self)`. Its three `FieldHUD.FieldKey` children handle the header and two replies. Only the card captures pointer input. |
| `Interface/GalaxyMap` | [GalaxyMap](../scripts/world/GalaxyMap.gd) is a full-rect Control created by RelayField. Its sky, draggable globe and six planets use eight ColorRects with the [galaxy shader](../scripts/world/Galaxy.gdshader). It reuses six planet BaseButtons across sectors and adds Original, Frontier, Scan, Back, Survey, Unlocks and the landing action. |
| `GameState.planets` | [PlanetRun](../scripts/world/PlanetRun.gd) is a RefCounted object. GameState loads its local career, starts the reserve and includes the current settlement in checkpoints. It has no scene node or signals. |
| `Operations` events | [PlanetEvents](../scripts/world/PlanetEvents.gd) is a Node3D added by FieldOperations. Its children are a Front (Node2D) for weather and a Node3D marker containing one RelayModels child when the mission requires it. KharosTerrain draws a 7 m perimeter for the visible survey site. FieldOperations calls advance_weather before movement and survey after movement. The front projects two wind layers using the field camera. A cosmetic clock slows at higher speeds. Rift pulse travel and the HUD phase timer use simulation time. |
| `HUD/PlanetAtlas` | [PlanetAtlas](../scripts/world/PlanetAtlas.gd) is a full-rect Control. Its TextureRect draws behind the parent with the [relief shader](../scripts/world/PlanetAtlas.gdshader), live survey and visibility mask. It adds 33 FieldKeys in order for field, galaxy, missions, standings, tech, locate, solo, allies, pool, conflict, next, pacts, raid, charter, cruise, depart, tasks, return, call, crew0 through crew5, radio, respond, older, newer, drop and star0 through star2. Each pressed signal binds its key to _press. FieldHUD connects stars_key.pressed to world.open. Opening Tech holds simulation and terminal timers until the player leaves that tab. |
| `Terrain` | `Dunes` and `Strata` are `MeshInstance3D` nodes. Each holds its first section and additional `MeshInstance3D` children for independent culling. An imported `BasaltMesa`, `BasaltPebble` or `AetherSilica` mesh gets a `MultiMeshInstance3D` batch named for the model. |
| `Sites` | `Sundial` and `Mesa` appear initially. `ColdStorage` and `PrecursorVault` appear on discovery. All four use `RelayModels`. |
| `Operations` | `grid` is a `Node3D` with `res://scripts/world/GridBuilder.gd`. `hazard` uses `res://scripts/world/SeismicLeviathan.gd` and `battle` uses `res://scripts/world/CombatUnitAI.gd`, both on `Node3D` nodes. |
| `Operations.history` | [FieldHistory](../scripts/world/FieldHistory.gd) is a RefCounted snapshot of construction, actual extraction, last observed mine depth and visible damage. The optional `history.drops` array stores `[x, visual age, z]` until touchdown. Three-value rows require live sight when restored. Only a confirmed player aircraft loss adds a fourth value, `true`, so the last sensor can finish falling in fog. Restore runs silently after sight is known and stays within the reaction limit. [RegolithHistory](../scripts/world/RegolithHistory.gd) updates a shared surface mask and signed height samples. The [terrain shader](../scripts/world/Regolith.gdshader) and [slab shader](../scripts/world/Paving.gdshader) share the mask. Only the terrain displaces. FieldOperations advances the wind clock for both the ground and the veil. |
| `Operations.orders` | [FieldOperations](../scripts/world/FieldOperations.gd) manages one paid queue of up to five robots across all friendly foundries. Deployed and queued robots count toward the 24-unit cap. Only the first order advances. It uses the chosen foundry or another completed one if the original is gone. Low power halves the rate. A foundry outage or lack of a completed foundry holds the order. The HUD reads `training_reason`, `training_hold`, `training_progress` and `training_eta` directly. |
| `Operations` signals and defense | `signals` holds [SignalDesk](../scripts/terminal/SignalDesk.gd) and `defense` holds [SignalDefense](../scripts/terminal/SignalDefense.gd). Both extend `RefCounted`. FieldOperations ticks, saves and restores them directly. The parser routes desk commands through `GameState.field.signals.command()`. FieldVision, RivalIndustry and CombatUnitAI read active effects. FieldOperations checks foundry outages before advancing queued units. PactChange cancels hostile effects on peace. |
| Signal automation | `signals.pilot` holds [SignalPilot](../scripts/terminal/SignalPilot.gd). SignalDesk ticks the pilot and records successful listens. CampaignPilot reads its raid scores and summaries. The pilot checks standing orders, pending raids and arriving units before using the shared tape. SignalDefense reads the cyber orders and credit reserve. Applying a preset or changing the Cyber order clears the Watch override. |
| Rival intelligence | `battle.rival_signals` holds [RivalSignals](../scripts/world/RivalSignals.gd). CombatUnitAI ticks each commander's station, reads its target score and requests sabotage as raiders approach. Each rival's `intel` dictionary saves the report and timers. Both signal pilots are `RefCounted` helpers with no scene nodes or extra connections. |
| `Operations` helpers | [ForwardBases](../scripts/world/ForwardBases.gd) manages player deployment, last sightings and occupation for all commanders. [FieldAdvisor](../scripts/world/FieldAdvisor.gd) manages upgrades, advice and optional orders. [OpeningPlan](../scripts/world/OpeningPlan.gd) schedules the assisted start and continuous expansion. FieldAdvisor owns [CampaignPilot](../scripts/world/CampaignPilot.gd), which manages the Ghost Trail, negotiations and raids during Full Auto. FieldAdvisor also owns [AegisPlans](../scripts/world/AegisPlans.gd), which stores the pending decisions and validates approval, redirection and cancellation. [AegisStandingOrders](../scripts/world/AegisStandingOrders.gd) stores limits, approval rules and per-site quotas on FieldAdvisor. [Garrisons](../scripts/world/Garrisons.gd) assigns the available fighters and rebuilds assignments after loading. FieldOperations drives these RefCounted helpers through method calls. They add no signals. Outposts use the existing SilicaRefinery scene with a paved foundation. |
| `Operations` vehicles | [`res://scripts/world/UnitRenderer.gd`](../scripts/world/UnitRenderer.gd) runs on a `Node3D` named by the `renderer` reference. One shadowless `MultiMeshInstance3D` draws the paired [wheel wakes](../scripts/world/WheelWake.gdshader) after the fog layer. The renderer checks sight for the vehicle and each puff center. History is capped at six pairs and shortens at strategic zoom. Motion Off clears it. Construction bedding and freight keep their own effects. Each visible rigid hull type and team has a shared `MultiMeshInstance3D`. Ground vehicles use [Vehicle.gdshader](../scripts/world/Vehicle.gdshader) with white instance colors and four custom channels for left and right wheel angle, lost health and paint variation. On destruction, `CombatUnitAI.react` retains the chassis code, paint team and heading. The renderer reuses one merged wreck mesh per chassis and paint team, with the same wear shader as the live hull. Visible ground parts and aircraft parts share 96 slots with small fragments. Three shadowless MultiMeshInstance3D children draw detached pods, rotors and tracking shadows. Only terrain relief and pending aircraft landings persist in checkpoints. The renderer also owns one unshadowed `OmniLight3D` named `WreckLight`. It follows the strongest visible destruction pulse, delayed until touchdown for air wrecks. Motion Off hides it. The field sends transforms once per rendered frame. FieldHistory groups destruction marks for the current simulation step and updates the ground before rendering. Ordinary hits and extraction keep the quarter-second update interval. Imported GLBs and drone rotors keep individual nodes. |
| `Operations` diplomacy | [AlliedOps](../scripts/world/AlliedOps.gd) coordinates guards, relief and joint raids. [Diplomacy](../scripts/world/Diplomacy.gd) tracks directional trust, prices, pending offers, timed agreements and licenses. [PactChange](../scripts/world/PactChange.gd) cancels conflicting orders on both sides. [Commanders](../scripts/world/Commanders.gd) checks whether each pair can fight. [FieldVision](../scripts/world/FieldVision.gd) reads live feeds and [Expedition](../scripts/world/Expedition.gd) uses shared sightings and licensed bonuses. HUD rows call `_contact` through the existing menu connection. No additional scene nodes or signal wiring are needed. |
| `Operations` discoveries | [Expedition](../scripts/world/Expedition.gd) is a runtime Node3D with 24 to 51 SurveyCache children using RelayModels. On a fresh Frontier landing, FieldOperations calls `place_drop` after navigation is ready. `tick` updates scouts before AEGIS. `resolve_pickups` compares each fighter’s first crossing after all crews move. The optional `expedition.drop` pair stores cache and ending indices. The existing owners list records the winner. |
| `Operations` sensors | `vision` is a `Node3D` with [`res://scripts/world/FieldVision.gd`](../scripts/world/FieldVision.gd). Its `Veil` child is a shadowless `MeshInstance3D` with a 2 × 2 QuadMesh and [`res://scripts/world/FieldVision.gdshader`](../scripts/world/FieldVision.gdshader). The HUD and the shader share one visibility pixel per tactical cell. The shader composites a control map with one pixel per meter on the same pass. |
| `Operations` freight | [ConvoyFleet](../scripts/world/ConvoyFleet.gd) is a RefCounted helper. Each shipment adds a [FreightConvoy](../scripts/world/FreightConvoy.gd) Node3D to Operations with a RelayModels child for `TradeConvoy` and a dust MultiMeshInstance3D. The procedural version adds a body MeshInstance3D under RelayModels, a wheel MultiMeshInstance3D and a beacon MeshInstance3D under FreightConvoy. FieldOperations ticks the fleet directly. Existing diplomacy rows dispatch orders through `HUD._contact`. No additional freight signals are needed. |
| `Operations` rival sites | `industry` is a `Node3D` with [`res://scripts/world/RivalIndustry.gd`](../scripts/world/RivalIndustry.gd). [Commanders](../scripts/world/Commanders.gd) maps each bot to a stable model color ID from 3 to 9, independent of alliances. Industry instantiates `RelayModels` for each SilicaRefinery, GeothermalTap, BotFoundry and PulseTurret. A [RivalSiting](../scripts/world/RivalSiting.gd) helper scores basalt sites for the base and one planned forward refinery and turret per rival. Additional captured sites have separate workers and guard assignments. [RaidPlan](../scripts/world/RaidPlan.gd) evaluates incoming attack routes. Both helpers extend RefCounted. Operations calls sensor and industry updates directly. Neither adds any signals. |
| `Operations` during play | A temporary `RelayModels` child named by the field `ghost` previews placement. Fresh campaigns spawn a second Vanguard and a Spectre here. Both and all subsequent units use `res://scenes/world/UnitBase.tscn`. The original `Rover` stays under the tactical root. |
| `grid` | A temporary `ConcreteSlab` model supplies the mesh for `Concrete` (`MultiMeshInstance3D`). The grid then frees the source model. Each structure is a `BuildingBase.tscn` instance, starting at the generated home cell. Classic maps use (27, 32). |
| Each building | A `RelayModels` child named for its code, one of `CommandCore`, `GeothermalTap`, `SilicaRefinery`, `RadarArray`, `BotFoundry` or `PulseTurret`. |
| `HUD` destruction | [FieldHUD](../scripts/world/FieldHUD.gd) projects windblown fire and spark arcs from the impact position. It reuses four regions of [the fire texture](../assets/textures/embers.png) and draws a fixed outlined X last. Motion Off retains the marker. |
| SkyCrane crew | `KharosTerrain.air_contact` uses nearby mesa tops cached during terrain generation. Flight, contact, targeting and restored falls share this height. [FieldOperations](../scripts/world/FieldOperations.gd) checks the current navigation grid at release and picks the last reachable point from the pickup side. Only a successful landing grants repairs. |
| Each unit | A `RelayModels` child referenced as `rig`. Friendly models use `VanguardRover`, `CrawlerHarvester`, `SpectreSaboteur` or `SkyCraneDrone`. Campaign rank 2 unlocks `KestrelScout` and rank 4 unlocks `BastionTank`. Rival rigs use `HostileRover` or a `CrawlerHarvester` in the same commander color. |
| `hazard` | `beast` is a `RelayModels` child using `SeismicLeviathan`. `ring` is a stationary Node3D warning anchor. The single perimeter is projected onto the terrain by FieldHUD. The procedural child Mandibles is a MultiMeshInstance3D for 14 hinged jaw sections. |
| `battle` | `relay` is a `Node` with `res://scripts/terminal/LiveRelay.gd`. Each revealed rival gets a `Node3D` containing two `RelayModels` children named `RivalCore` and `HostileTurret`. |
| `HUD` | `Catalog` is a transparent 480 × 288 SubViewport with its own world, orthographic Camera3D, DirectionalLight3D and fourteen RelayModels. One render supplies an atlas for the selection portrait, build and training menus, queue and six fleet BaseButtons in `FieldHUD.BOTS` order. Shift adds a class to the selection. Two more BaseButtons select all available combat robots and fold the mission and AEGIS orders panel. |
| `HUD.bar` | [CommandBar](../scripts/world/CommandBar.gd) is a `RefCounted` helper. Its 19 `Action` buttons extend `BaseButton` and belong directly to the HUD. One focuses the selection. Ten reusable slots show relevant orders, abilities or upgrades. Three open Build, Foundry / Train and Roster. Five show paid orders. The bar uses the catalog portraits and the existing [command](../assets/textures/command_marks.svg) and [survey](../assets/textures/survey_marks.svg) icons. |
| `HUD` controls | The runtime `FieldKey` controls extend `BaseButton`. Grid watch and Siege share an `uplink_key` that locates the broadcasting site. The Gold rush `cargo_key` follows the largest friendly load and disappears when the briefing is folded or a threat needs its space. The top bar covers match navigation, speed, pause and sound. `FieldHUD._layout` sizes the controls and their hit areas together on short touch displays. `FieldHUD._input` distinguishes touch from physical mouse movement so a tap cannot pin the launcher hint over a catalog. Ten reusable menu rows and a close key serve the catalogs and other menus. The remaining controls handle the signal tape, Resume Match, AEGIS automation, priorities, upgrades and the four opening build choices. |
| `HUD` planning controls | [PlanOverlay](../scripts/world/PlanOverlay.gd) owns the Plans key, four review tabs, three actions and seven commander choices. It draws world markers and chart routes through FieldHUD. RelayField forwards map clicks and the 2 key. [StandingPanel](../scripts/world/StandingPanel.gd) adds 25 keys for navigation, reserve, site selection, defenders, factions, approvals and cyber orders. RelayField forwards the 3 key and base picks. [PresetPanel](../scripts/world/PresetPanel.gd) owns 35 keys and the PresetName LineEdit. RelayField forwards 4 for presets and 5 for Auto-Switch and refreshes [AegisWarnings](../scripts/world/AegisWarnings.gd) every 0.6 seconds. |
| `Terminal/Shortcuts` | Five `Button` nodes. The terminal changes their labels and visibility with the active shell, screen width and job state. |

Every `RelayModels` node is a `Node3D` running [`res://scripts/world/RelayModels.gd`](../scripts/world/RelayModels.gd). It instantiates `res://assets/models/<model_name>.glb` when available. It looks up the imported `AnimationPlayer` and `TurretHead` when present. Otherwise it builds primitive `MeshInstance3D` parts and merges each rigid group. The core, tap, radar and foundry each have a moving `Node3D` pivot. Sundial adds a tilted dish mount beneath its pivot. The drone has two counter-rotating pivots. Each turret has a separate `TurretHead` pivot. See [model specifications](../scripts/world/MODELS.md) and [terrain geometry](../scripts/world/TERRAIN.md).

Four `RefCounted` helpers need no scene nodes or signal wiring. [`res://scripts/terminal/RiddleGenerator.gd`](../scripts/terminal/RiddleGenerator.gd) generates Ghost Trails, [`res://scripts/world/SquadOrders.gd`](../scripts/world/SquadOrders.gd) holds selection and formation state as `Operations.squad`, [`res://scripts/world/HarvesterAI.gd`](../scripts/world/HarvesterAI.gd) advances crawler states and [`res://scripts/world/Trim.gd`](../scripts/world/Trim.gd) provides the `SilicaTrim` material and mesh functions.

## Frontier campaign flow

1. **Chart a course.** In Campaign setup or Galaxy (**8** in the field), **F** switches between Original destinations 0–5 and Frontier destinations 6–11. [Frontier.chart](../scripts/world/Frontier.gd) generates each survey from the destination and sector, scaling ore stock by commander count. The six contracts rotate across biomes each sector. `RelayField._choose_destination` updates setup before launch, sets `PlanetRun.planned` during play or launches immediately after settlement.
2. **Make landfall.** `GameState.start_game` uses the chart seed, configures biome `id % 6`, starts PlanetRun and resets NetworkSim. The chart supplies the terrain tint and wind, weather hazard, ore rate and price, core power and training modifier. `campaign_changed` triggers `RelayField._reset` on launch or load. It rebuilds the field, resets the HUD, course and departure timer, then clears the transient dispatch UI with `refresh()`.
3. **Run the contract.** `FieldOperations.tick` advances `PlanetRun.tick` each simulation step. The HUD shows the goal, progress and remaining time. **7** opens Claim in the atlas. Gold rush tracks deliveries, Relic hunt combines the vault, expeditions and ore, and Observatory checks two expeditions, online radar and either five personal finds or Firebird. Convoy pact counts completed outbound shipments plus ore or a larger solo delivery. Grid watch and Siege accumulate powered outpost time with radar or two turrets respectively. In Siege, `CombatUnitAI._challenge` checks the same site, announces a single rival and sends funded patrols through `_advance_front`. If the first available patrol would arrive too late, it compares travel at nominal speed with the time a nearer base would need to train and travel. Any ready patrol can launch in the final training cycle. The optional `battle.muster` or `battle.challenge` checkpoint field preserves pending recruitment or the announced launch. Old saves with a partially charged uplink continue without a new challenge.
   On a new Observatory, `Expedition.chart_stars` selects three reachable caches after dead drop placement. The optional `stars` array records their indices. The saved owners, alliances and timed intel agreements supply the actual readings. A Firebird claim needs at least one personal star. `RelayField` cuts simulation steps at the earlier of the charter and ore deadlines, and at intel expiry for these landings. An exact tie counts. `PlanetRun.finish` stores the shared count in `frontier.shared_stars` for the ending while the atlas continues to show live deals.

   During Gold rush, `HarvesterAI.tick` and `RivalIndustry._haul` pass the unload time within the current step to `PlanetRun.deliver`. At step end, `_score_arrivals` sorts these offsets to the nearest microsecond. It counts every delivery up to and including the first quota hit or deadline. Scores use each crew’s own deliveries before sharing. During an active race, a loaded crawler at the dock can save `field.units[].unload` in seconds from 0 to 1.6. A checkpoint without that optional value uses the usual worker reassignment. The race has no offline rival turns.

4. **Answer transmissions.** RelayField calls `dispatch.advance(dt)` after each operations step. A seeded shuffle deals all eight stories over eight sectors. The first draw of each deck avoids the last story from the preceding deck. The two parts arrive at 40 and 145 simulated seconds. **9** opens the current message, **1** or **2** chooses a reply and **Esc** folds it. The first reply determines the follow-up. Rewards affect credits, ore, cache locations, repairs or trust. Full Auto waits 20 simulated seconds per decision. Reading the message or pausing AEGIS suspends its countdown. Opening the atlas hides a held decision and preserves it when you return. Claim → Flight Log reads `FrontierDispatch.receipt` using either the active landing or a scored record. Checking the log holds the departure timer even when a charter settles during review. Use Older or Newer, or press the left or right arrow. The archive replaces the clickable survey with the planet illustration and recorded messages. Live restores the current map.
5. **Call a crew.** The six seal keys preview available contacts. Call invokes `dispatch.call_crew` once per Frontier landing. Full Auto chooses an earned seal at 75 simulated seconds or later, outside the atlas and open dispatches. GameState includes Grid tech support in the power calculation.
6. **Depart.** The HUD opens the atlas on settlement. A fulfilled contract or secured cores earn a seal. A rival winning Gold rush, expiry or exhausted seams can end the attempt. `next_route()` honors a planned destination first, then weighs AEGIS priorities, missing seals and recent terrain. Fly To calls `next_planet` with the current match rules, speed and automation settings. Full Auto travels after 25 seconds when the career is saved and travel is enabled. Hold/Resume resets the countdown.

Version 4 checkpoints store `planned` and `cruise` under `planet`. Frontier adds `planet.frontier` with `sector`, `tape`, `elapsed`, `freight`, `uplink`, `crew` (−1 before a call), `replies` (actor, time and cache count) and `choices` (two bits per reply, 0 pending, 1 or 2 answered). Restore reconstructs the chart and validates its seed without replaying rewards. The career in `user://dustclaim.json` tracks `crossed`, `seals`, `chain`, `best` and `deck_shift` across landings. An older checkpoint without a tape ID reuses its original seed-based story, then carries a rotation of the new deck forward.

[Selection.gdshader](../scripts/world/Selection.gdshader) renders the selected owner’s procedural meshes in shadowless batches just after the fog layer. It discards pixels outside live survey coverage and pixels whose opaque surface lies below the combined roof. The hull and aimed gun use their live transforms.

Field checkpoints keep observed deposits in `history.mines` and actual removal separately in `history.removed`. The chart, minimap, crawler and AEGIS use `FieldOperations.known_ore`. A global shortage closes dispatch without excavating untouched ground. Optional `history.ruts` rows store paired wheel marks as described in [the terrain guide](../scripts/world/TERRAIN.md).

The optional career array `voyage` keeps up to eight Frontier results in scoring order. Each record stores `number`, `sector`, `biome`, `bots`, `price`, `result`, `award`, `elapsed` (whole seconds), `progress`, `crew`, `tape`, `choices` and `replies`. PlanetRun validates the bounded profile before allowing writes. Replaying a checkpoint pays no second award and leaves the original record intact. Original worlds keep the archive, and old careers with no records start empty.

## Signal connections

The tables use `Terminal` for the terminal root, `World` for the tactical root, and `Parser` for `Interface/Terminal/CommandParser`. The lowercase references match the runtime table. For a manual rebuild, add only the serialized connections in the editor. The scripts install the other connections.

### Serialized in `res://scenes/terminal/TerminalWindow.tscn`

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| `CommandParser.output` | `Terminal._output` | Text and tone |
| `CommandParser.changed` | `Terminal._refresh` | None |
| `CommandParser.progress` | `Terminal._progress` | Label and fraction |
| `CommandParser.cleared` | `Log.clear` | None |
| `Field.pressed` | `Terminal._return_to_field` | None |
| `Save.pressed` | `Terminal._submit` | Bind `"save"` |
| `Load.pressed` | `Terminal._submit` | Bind `"load"` |
| `Clear.pressed` | `Terminal._submit` | Bind `"clear"` |
| `Run.pressed` | `Terminal._run` | None |
| `Command.text_submitted` | `Terminal._submit` | Submitted line |

### Serialized in `res://scenes/world/TacticalWorld.tscn`

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| `Interface/Terminal.field_requested` | `World.field_view` | None |

### Connected by the terminal script

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| Each `Shortcuts` button's `pressed` | `Terminal._shortcut` | Bind the corresponding button |
| `Parser.desk_reply` | `Terminal._desk_reply` | Command verb and result text |
| Each `Terminal.desk.keys[key].pressed` | `Terminal.desk._press` | Bind the key string. Previous and Next submit a target. Pause and Locate act on the field directly. Other buttons submit the key as a command. |
| `NetworkMapGraph/Links.selected` | `Terminal._select` | Selected IP |
| `Terminal.visibility_changed` | `Terminal._focus_command` | None |
| `Command.focus_entered` | `Terminal.queue_redraw` | None |
| `Command.focus_exited` | `Terminal.queue_redraw` | None |
| `Terminal.resized` | `Terminal._layout` | None |

### Connected by the field, simulation and model bridge

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| `World.get_window().size_changed` | `World._resize` | None |
| `MatchSetup.requested` | `World._deploy` | Load flag, faction index, seed, size, bot count, difficulty, format ID, team assignments and pact masks |
| Motion button `pressed` | `MatchSetup._motion` | None |
| Setup sector toggle `pressed` | `MatchSetup._frontier` | None |
| Dispatch header `pressed` | `FrontierDispatch._toggle` | None |
| Dispatch reply buttons `pressed` | `FrontierDispatch.pick` | Bind 0 or 1 |
| Original and Frontier buttons `pressed` | `GalaxyMap._sector` | Bind false or true respectively |
| Scan toggle `pressed` | `GalaxyMap._scan` | Read button state |
| `HUD/PlanetAtlas.hidden` | `World._resume_field` | None |
| Setup Galaxy button `pressed` | `MatchSetup.galaxy_requested.emit` | None |
| `MatchSetup.galaxy_requested` | `World.open_galaxy` | None |
| Practice button `pressed` → `MatchSetup.practice_requested` | `World._practice` | Start a separate temporary landing |
| FieldOrders `pressed`, `draw`, `mouse_entered`, `mouse_exited` | `FieldWheel.open_at`, `_launcher`, `launcher.queue_redraw` on entry and exit | The button centre opens the selector |
| FieldWheel `chosen`, `dismissed` | `FieldWheel._choose`, `World.end_wheel_focus` | Sector index for a choice |
| `World.wheel_focus_ended` | `FieldWheel.close` and Practice `KharosLesson._orders` | None |
| Practice action `button_down`, action and skip `pressed` | Store the displayed action, then `KharosLesson._activate` (F2) or `_dismiss` (F3) | Current field operations |
| `FieldOperations.cargo_delivered` | Practice `KharosLesson._credit` | Receipt dictionary |
| `GridBuilder.ground_work` | `FieldHistory._committed` | Ground point and progress |
| `GalaxyMap.chosen` | `World._choose_destination` | Destination ID |
| `GalaxyMap.dismissed` | `World._resume_field` | None |
| Planet buttons `pressed` | `GalaxyMap._select` | Bind slot 0–5. `_confirm` emits the destination with the active sector offset. |
| Back, Survey, Unlocks and landing buttons `pressed` | `GalaxyMap._close`, `_page`, `_page` and `_confirm` respectively | Bind false for Survey and true for Unlocks |
| `GalaxyMap.resized` and every galaxy button's mouse and focus entry and exit signals | `GalaxyMap.queue_redraw` | None |
| `MatchSetup.cancelled` | `World._close_setup` | None |
| `MatchSetup.resized` and every button's mouse and focus entry and exit signals | `MatchSetup.queue_redraw` | None |
| Campaign and Skirmish buttons `pressed` | `MatchSetup._choose_path` | Bind 0 or 1. World reads `setup.campaign` on new game only. |
| Faction and rule buttons `pressed` | `MatchSetup._choose` | Row and choice index. Row −1 selects faction. |
| Format, commander name and side buttons `pressed` | `MatchSetup._format`, `MatchSetup._select` and `MatchSetup._assign` respectively | Format ID or commander index |
| Roster toggle `pressed` | `MatchSetup._roster` | None |
| Preset arrow keys `pressed` | `MatchSetup._cycle_preset` | Bind −1 or 1. World reads `preset_slot` on new game only. |
| Reroll and Back buttons `pressed` | `MatchSetup._roll` and `MatchSetup.cancelled.emit` respectively | None |
| Load Save and Make Landfall or Start Match buttons `pressed` | `MatchSetup._submit` | True to load, false for a fresh game |
| Setup, Galaxy, Terminal and PlanetAtlas `visibility_changed` | `World._field_visibility` | Suspend field rendering behind opaque screens after the initial Web warmup. |
| Animated field models’ `VisibleOnScreenNotifier3D.screen_entered` and `screen_exited` | `RelayModels._camera_active` | Bind true on entry and false on exit. |
| `GameState.campaign_changed` | `World._campaign_changed` | Resets immediately for external changes. Setup and planet transfers await `_land()` before enabling input. |
| `Parser.changed` | `World._sync` | None |
| `Parser.output` | `World._report` | Text and tone |
| `battle.core_breach` | `World.hud.report_core` | Cumulative credits and raw silica lost in the current attack. Two zeros record a defended core. |
| `grid.notify` | `Operations.alert` | Message |
| `grid.completed` | `Operations._completed` and `battle._fortified` | Completed building |
| `grid.destroyed` | `Operations.demolish` | Location and RelayModels instance. The active stage sets the strike height and supplies the falling housing. |
| `grid.layout_changed` | `Operations._refresh` | None |
| `LLMBridge.advice` | `battle._advice` | Advice text |
| `LLMBridge.decision` | `battle._decision` | Rival IP and action dictionary |
| `relay.notice` | `Operations.alert` | Message |
| `relay.disconnected` | `battle._clear_peer` | None |
| `relay.received` | `battle._peer_event` | Peer event dictionary |
| Each `HTTPRequest.request_completed` | `LLMBridge._complete` | Result, response code, headers and body. Append the bound request, IP, state and IPv4 flag. Connect with `CONNECT_ONE_SHOT`. |

`NetworkSim` and `AudioSynth` use direct method calls. Godot invokes lifecycle, input, drawing and processing callbacks automatically.

### Connected in res://scripts/world/FieldHUD.gd

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| `PlanetAtlas.resized` | `PlanetAtlas._layout` | None |
| Each `PlanetAtlas` key `pressed` | `PlanetAtlas._press` | Bind the key name in `PlanetAtlas._init` |
| `HUD.resized` | `HUD._layout` | None |
| `HUD.cargo_key.pressed` | `HUD.locate_cargo` | None |
| `HUD.uplink_key.pressed` | `HUD.locate_uplink` | Centers on the outpost without changing orders. |
| Diplomacy key `pressed` | `HUD.toggle` | Bind `"diplomacy"` |
| New Game key `pressed` | `World.open_setup` | None |
| Terminal key `pressed` | `World.terminal_view` | None |
| OPS key `pressed` | `World.signals_view` | None. The 6 shortcut calls the same method. |
| Fleet portrait `gui_input` | `HUD._portrait_input` | Read Shift on left press |
| Fleet portrait `pressed` | `HUD._pick_class` | Bind unit code |
| `HUD.army.pressed` | Lambda calls `Operations.select_army` | None |
| `HUD.damage_key.pressed` | `HUD.locate_damage` | The offscreen damage BaseButton prioritizes an active capture, then shows queued hits. It shares the mission area with the breach button. The comma key calls the same handler. |
| `HUD.breach_key.pressed` | `HUD.locate_breach` | Center the camera without replacing orders. The warning uses a BaseButton in the mission slot. |
| `HUD.fold.pressed` | Lambda toggles `HUD.folded` | None |
| AEGIS key `pressed` | `HUD.toggle` | Bind `"advisor"` |
| Presets key and warning `pressed` | `HUD.presets.toggle` and `HUD.presets._resolve` | None |
| Six preset slots `pressed` | `HUD.presets._select` | Bind index 0 through 5 |
| Preset navigation `pressed` | `HUD.presets._priorities` and `HUD.standing.toggle` | None |
| Standard `pressed` | `HUD.presets._use` | Bind −1 |
| Auto-Switch and active condition readout `pressed` | `HUD.presets.switches` | None |
| Back to Presets `pressed` | `HUD.presets.toggle` | None |
| Condition arrows and target `pressed` | `HUD.presets._cycle` | Bind base, outpost, power or credits and a step of −1 or 1. The target advances one slot. |
| Credit threshold steps `pressed` | `HUD.presets._threshold` | Bind −1000, −100, 100 or 1000 |
| Hold or resume switches and Revert & Hold `pressed` | `HUD.presets._hold` and `HUD.presets._revert` | None |
| Save Live, Apply Selected and Delete `pressed` | `HUD.presets._save`, `HUD.presets._apply` and `HUD.presets._delete` | None |
| `HUD/PresetName.text_submitted` and `text_changed` | `HUD.presets._submit` and `HUD.presets._changed` | Current name |
| Orders and back keys `pressed` | `HUD.standing.toggle`, `HUD.toggle` | No arguments for Orders. Back binds `"advisor"` |
| Reserve keys `pressed` | `HUD.standing._funds` | Bind -1000, -100, 100 or 1000 |
| Base arrows and name `pressed` | `HUD.standing._cycle`, `HUD.standing._locate` | Arrows bind -1 or 1. Name takes no arguments |
| Defender keys `pressed` | `HUD.standing._guards` | Bind -1 or 1 |
| Avoid and approval keys `pressed` | `HUD.standing._avoid`, `HUD.standing._require` | Bind a commander IP or an `AegisPlans.KINDS` entry respectively |
| Spy and Cyber keys `pressed` | `HUD.standing._spy`, `HUD.standing._cyber` | None. Cycle the policies in AegisStandingOrders. |
| Standing orders Plans key `pressed` | `HUD.plans.toggle` | None |
| AEGIS automation switches `pressed` | `HUD._toggle_aide` | Bind `"harvest"`, `"defense"`, `"scout"` or `"repair"` |
| Base Expansion key `pressed` | `Operations.advisor.toggle_expand` | Lambda |
| Priorities / Tasks key `pressed` | `HUD.page` | Lambda switches between 0 and 1 |
| Start Full Auto / Take Command key `pressed` | `HUD._toggle_autoplay` | None. Starting Full Auto also resumes field time. |
| Resume Match key `pressed` | Lambda sets `Operations.paused` to false | None. P toggles field time independently. |
| Sixteen priority keys `pressed` | `HUD._set_priority` | Bind expansion, defense, trade or aggression and level 0 through 3 |
| Plans key `pressed` | `HUD.plans.toggle` | None |
| Four plan tabs `pressed` | `HUD.plans.review` | Bind build, outpost, raid or trade |
| Approve, Redirect / Back and Cancel keys `pressed` | `HUD.plans._approve`, `HUD.plans._edit` and `HUD.plans._cancel` | None |
| Seven commander choices `pressed` | `HUD.plans._change` | Bind the commander's simulated address |
| Pause AI key `pressed` | Lambda calls `Operations.pause_assistance` | None |
| Planned structure keys `pressed` | `HUD._promote` | Queue index 0 to 3 |
| Later and Skip keys `pressed` | `HUD._revise` | True for Later, false for Skip |
| AEGIS panel Upgrade key `pressed` | `HUD._upgrade` | None |
| Decrease and Increase keys `pressed` | `World.tune` | Bind −1 and +1 respectively |
| Lock key `pressed` | `World.action` | None |
| World / Raids, Home logo, Speed, Pause and Mix keys `pressed` | `HUD._command` | Bind indices 2 through 6 in that order |
| Menu close key `pressed` | `HUD._close` | None |
| Each menu row `pressed` | `HUD._choose` | Bind the zero-based row index. Build calls `Operations.blueprint`, Train calls `Operations.train` and Roster selects and focuses the chosen robot or building. |

### Connected in res://scripts/world/CommandBar.gd

| Emitter and signal | Receiver and method | Argument |
| --- | --- | --- |
| Each `Action.pressed` | `HUD.bar._press` | Bind the button. Dispatch its current `op`. |
| Each queue slot's `button_down` | `HUD.bar._remember` | Bind the button to capture its exact order before release. |

`_profile` assigns actions for placement, a building, a robot, a group or no selection. `_press` forwards targeted orders to `HUD.arm`. Formation cycles through `HUD.cycle_formation`. AEGIS upgrades call `Operations.advisor.upgrade`. Tech opens the campaign atlas on the Tech tab. The Foundry button starts placement until a foundry is complete, then Train selects one and opens production.

The attack ring follows the shortest weapon cooldown among selected fighters. A turret reads its sentry timer. The queue ring tracks the first robot's progress. Clicking any paid order calls `Operations.cancel_training` for a full refund, even during production. If that order finished while the button was down, releasing it leaves the next order intact.

### Test scenes

The regular suite runs the standalone scenes and the two-client PairTest. Run `python3 .umpire/game.py test Arsenal Squad` for selection, cooldowns, upgrades, production and refunds. GalaxyTest, FrontierTest, SiegeTest, RushTest, HistoryTest, SentryTest, FireTest, ImpactTest, BiomeTest, ArsenalTest, PlanetTest, PlanetEventsTest and SurveyTest instance TacticalWorld. Run `python3 .umpire/game.py test Galaxy Frontier Siege Rush Biome Arsenal Planet PlanetEvents Survey` for contracts, dispatches, travel, settlement, progress, weather, missions and Full Auto exploration. Run `python3 .umpire/game.py test Signals Defense Espionage SignalPilot CyberOrders RivalSignals Opening` to check the desk, automation, sabotage, diplomatic consequences and field clock.

Each `res://tests/<Name>Test.tscn` has one `Node` root named `<Name>Test` attached to the corresponding `.gd` file. FieldTest instances RelayField. SignalsTest, DefenseTest, EspionageTest, SignalPilotTest, CyberOrdersTest, RivalSignalsTest, EconomyTest, CombatTest, IndustryTest, ExpansionTest, OpeningTest, ExpeditionTest, MatchTest, AllianceTest, PactTest, SupportTest, DiplomacyTest, CeasefireTest, IntelTest, TermsTest, ConvoyTest, StewardTest, PlansTest, PresetsTest, SwitchesTest, WarningsTest, StandingTest, GarrisonsTest, RestraintTest, EnvoyTest, AutoplayTest, AdvisorTest, OutpostTest and OrdersTest instance TacticalWorld. PairTest, SquadTest, VisionTest, FrontTest, TacticsTest, ConflictTest, RouteTest and RenderTest instance Main. These children retain the production wiring above. GridTest assembles terrain and grid at runtime and connects `grid.completed` to `_completed`. TerminalTest connects parser output and progress to local capture functions. BridgeTest connects `LLMBridge.advice` and `LLMBridge.decision` to local arrays and each client's `received` to the packet array. PairTest binds a 25-second scene timer's `timeout` to `SceneTree.quit(1)`. The standalone `res://tests/BattleBench.tscn` uses a `Node` named `BattleBench` with `res://tests/BattleBench.gd` and one `Main` instance. It adds no signal connections. The shipped Web export excludes the tests.
