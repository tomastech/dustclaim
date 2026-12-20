# DUSTCLAIM relay field models

[RelayModels.gd](RelayModels.gd) builds twenty-two models in Godot. Each can be replaced individually. Match the root name, file name, ground origin and silhouette so selection, terrain contact and route clearance stay aligned.

## Blender setup

1. Set metric units with scale 1. A tile is 2 × 2 m. Center a root Empty at ground level. Apply mesh scale and rotation before rigging. Keep the root at unit scale.
2. Dimensions in this guide are width × depth × height. Positions in parentheses are Godot X, Y, Z in meters. Enter them in Blender as X, −Z, Y with the standard glTF +Y up conversion. The rover travels toward Blender +Y, which becomes Godot −Z.
3. Assign one shared material named SilicaTrim. Connect [trim_palette.png](../../assets/textures/trim_palette.png) to Base Color with Closest interpolation, metallic 0 and roughness 1. Flat-shade faces. Collapse each face's UVs onto the center of its stripe at U = (index + 0.5) / 16 and V = 0.5. Indices 0–3 are ink, graphite, steel and light steel. Use 4–5 for enamel, 6–8 for rust, safety orange and gold, 9–10 for teal and mint, 11 for brake lights.
4. Join static meshes. Keep moving mechanisms separate with local origins at the pivots specified below. Use a single segment for beveled corners. Use eight sides for drums unless specified. Triangulate before checking the budget. The counts below are the procedural meshes, excluding collision.
5. Name each static collision guide `<Root>-colonly`. Center it at half its height and keep it outside moving hierarchies. Export the guide when a standalone static scene needs collision. For the tactical field, [BuildingBase.gd](BuildingBase.gd) already supplies the 10 × 10 × 5 m core collider and 6 × 6 × 3.8 m utility building colliders. Exclude duplicate collision on those exports. Use only authoring guides for mobile units. A 3.0 × 3.8 × 1.25 m box fits the rover chassis.
6. Assign swatch 7 to faction paint. The procedural models substitute orange for Kinetix Corp, teal for Cipher-Vane Collective, gold for Aether-Dynamics and red for hostiles. Hostile units also use darker steel armor and red lights. Imported models use their authored materials.

| Root / .glb basename | Render size (m) | Collision box (m) | Fallback triangles | Maximum |
| --- | --- | --- | ---: | ---: |
| CommandCore | 10 × 8 × 7.935 | 10 × 10 × 5 | 1,948 | 2,400 |
| Sundial | 7 × 6 × 7.007 | 7 × 6 × 1.4 | 1,076 | 1,450 |
| ColdStorage | 6 × 6 × 4.82 | 5.8 × 5.8 × 4.5 | 1,084 | 2,499 |
| PrecursorVault | 6 × 6 × 4.83 | 5.8 × 5.8 × 4.6 | 636 | 2,499 |
| Mesa | 6 × 6 × 5.098 | 5.8 × 5.8 × 2.2 | 544 | 2,499 |
| VanguardRover | 3.241 × 4.7 × 2.4 | chassis guide only | 1,344 | 1,400 |
| KestrelScout | 3 × 3.53 × 2.906 | chassis guide only | 868 | 960 |
| BastionTank | 4.231 × 6.195 × 2.765 | chassis guide only | 1,228 | 1,440 |

| Root / .glb basename | Render size (m) | Mesh groups | Fallback triangles | Maximum |
| --- | --- | ---: | ---: | ---: |
| ConcreteSlab | 2 × 2 × 0.1 | 1 | 12 | 12 |
| GeothermalTap | 5.6 × 5.6 × 5.72 | 2 | 1,024 | 1,400 |
| SilicaRefinery | 5.6 × 5.6 × 5.69 | 1 | 1,185 | 2,200 |
| RadarArray | 5.6 × 5.6 × 5.945 | 2 | 948 | 1,450 |
| BotFoundry | 5.6 × 5.6 × 5.30 | 2 | 916 | 2,300 |
| PulseTurret | 5.6 × 5.6 × 4.04 | 2 | 572 | 1,050 |
| CrawlerHarvester | 3.241 × 4 × 2.225 empty | 3 | 847 | 1,150 |
| SpectreSaboteur | 3.27 × 3.61 × 1.81 | 1 | 606 | 1,260 |
| SkyCraneDrone | 7.17 × 3.75 × 2.135 with rotor clearance | 3 | 712 | 1,440 |
| SeismicLeviathan | 6.18 × 6.03 × 4.905 | 1 | 1,064 | 2,499 |
| RivalCore | 8 × 8 × 7.485 | 1 | 880 | 2,400 |
| HostileRover | 3.241 × 4.7 × 2.4 | 2 | 1,344 | 1,400 |
| HostileTurret | 5.6 × 5.6 × 4.04 | 2 | 572 | 1,050 |

## Vehicle motion and wear

Vehicle counts cover the assembled field meshes. The crawler has a 688-triangle hull, an 84-triangle scoop and up to five 15-triangle cargo crystals. The catalog uses a fixed load. Field hulls and moving gun decks each use one shared batch per model and livery.

- Align every axle with local X. Place one contrasting radial marker on each outer hub face, centered 0.43 radii from the axle. Use a length of 0.56 radii, width of 0.34 radii and thickness of 0.025 m. Stagger the markers by rotating around X by 1.76 radians per metre of axle Z. Use gold on steel and ink on gold.
- The procedural mesh stores each wheel's local Y and Z pivot in UV2. Static surfaces use zero. [Vehicle.gdshader](Vehicle.gdshader) rotates the tire, hub, marker and normals together. All wheels stay in the hull draw call. For a replacement GLB, animate the corresponding groups in the authored `Move` clip.
- The left and right running gear each accumulate turns from actual travel. A positive yaw change subtracts half the track spacing times the turn angle from left travel and adds it to right travel. Divide by the wheel circumference. Pauses, airlifts, respawns and reduced motion never advance the wheels by a position jump.
- The field renderer passes left and right turns, lost health fraction and a stable pattern offset in the four instance channels. Local surface grain breaks the paint into dark scorch marks and chipped metal. Repairs clear wear as health returns. Lights and rolling parts keep their original finish.

## Construction

Each building shares a graphite plinth. Cut 0.68 m diagonals across the footprint corners, raise the base 0.38 m and inset its top by 0.12 m. Add a 0.20 m steel deck inset 0.175 m. Place four 1.13 × 1.10 × 0.72 m footings 0.79 m in from the sides and 0.70 m in from the ends. Cap them with colored enamel pads and ink recesses.

The five deployable structures use rigid modules. Match the plinth, lower housing, industrial equipment and upper assembly to the dimensions below. Start the lifts at 20%, 50% and 78% of build time. Lower each 0.56 m over 6.5% of the build time with acceleration into contact. Leave the lamps, working crystals and motors off until commissioning. At 100% the game replaces the procedural modules with the finished model, including a supplied GLB if present.

### CommandCore

- Build the sloped main block 8.7 × 6.05 × 1.4 at (0, 1.23, −0.13). Center the front shutter on +Z. Flank it with orange service shoulders, paired pipe rails, two diagonal braces and mint running lights.
- Extrude the tower 4.09 × 3.65 × 2.15 at (−1.72, 3.04, −0.92). Inset the upper edge 0.44 m. Overhang a flared ink bridge with a five-pane mint visor and a white 4.86 × 4.15 × 0.30 roof. Stripe the roof in orange. Set the flagpole at X −3.71 and Z −2.04.
- On the right-hand annex center two 10-sided orange exhaust stacks of radius 0.60 m at X 1.62 and 2.91, Z −1.62. Place the antenna pivot at (−1.72, 6.94, −1.35). Spin the 2.62 m aerial uniformly through 360° every 14.28 s. Use quarter-turn rotation keys and linear interpolation.

### Sundial

- Stack a 5.35 × 4.65 × 0.80 sloped base, 12-sided turntable rings of radius 1.86 and 1.57 m, and a 0.90 m radius stem. Brace both sides in gold. Put the yaw pivot at (0, 3.34, 0), then offset the dish center 0.96 m upward and pitch the reflector 36° about local X.
- Spin this radial section through 20 segments. The radius and elevation pairs are (0, −0.50), (1.50, −0.06), (2.92, 0.75), (2.92, 1.02), (2.68, 1.02), (1.63, 0.36), (0, 0.05). Use swatches 1, 2, 8, 8, 4 and 5 in order. Merge coincident poles and recalculate outward normals.
- Run four 0.105 m square arms from radius 2.74 m and elevation 1 m at 45°, 135°, 225° and 315° to the feed center 2.48 m above the dish origin. Add a gold receiver with a mint cap. Sweep yaw from −20° to +8.6°, back through −20° to −48.7° and return over 14.28 s. Ease through the turning points.

### ColdStorage

- Cut three sockets into the teal shoulder deck at X −1.57, 0 and +1.57, Z −0.25. Set the drum centers at Y 3.45. Build ten-sided radius 0.75 m cylinders 2.17 m tall. Wrap them in 0.26 m teal collars at Y 2.67 and 4.13.
- Cap the drums in graphite and mint. Bend 0.31 m square coolant lines out to Z 1.52 at Y 3.79 and down to Y 2.39. Align three lit access panels underneath.

### PrecursorVault

- Raise paired beveled platforms to Y 1.655. Add a 12-sided circular seal of radius 2.31 m with concentric teal and ink insets. Distribute four 0.73 × 1.33 × 3.28 m pillars at radius 2.02 m. Face the mint slots outward and cap each pillar in gold.
- Balance a 1.45 m mint cube at (0, 3.49, 0) above a gold socket. In Godot axes rotate 45° around X and 35.264° around Z so the lower vertex meets its support.

### Mesa

- Raise a 5.1 × 4.9 × 1.38 m white podium with a rust band and front grille. Mount two fork posts at X ±1.45, Z −0.86. Set a 4.4 × 0.38 × 1.65 m graphite frame at (0, 4.17, −0.86), pitched −23° around X.
- Inset seven teal fins of width 0.49 m spaced 0.60 m apart. Cap the upper edge in gold and add a gold status slit on each front service hatch.

### VanguardRover

- Center the armored hull on Z 0.42. Set tracks at X ±1.21 and Z 0.38. Fit four octagonal road wheels per side with radius 0.41 m and spacing 0.89 m. Put the first axle at Z −0.96. Fit enamel fenders with orange bands at Z −0.91 and +1.61.
- Set the turret bearing at (0, 1.48, 0.06). Taper the orange 1.95 × 1.76 × 0.50 m turret inward by 0.16 m. Mount twin forward guns at X ±0.39 and Y 1.76. Use radius 0.143 m barrels with 0.42 × 0.45 × 0.41 m graphite muzzle brakes. Add a right-side optical head, left marker, forward mint lamps and rear red lamps.
- Keep the root stationary in every action. Use `Idle` for sensor movement, `Move` for rolling wheels and `Attack` for staggered barrel recoil. The field controller supplies translation and steering. The loader starts `Idle` and can switch between `Move` and `Idle` through `activity(active)`. Author `Attack` and `Harvest` as separate actions without root motion.

### KestrelScout

- Fit a 1.42 × 3.2 × 0.54 m belly at Y 0.79 and a 1.6 × 3.1 × 0.43 m orange shell at Y 1.17. Center a cab with a mint visor at (0, 1.5, −0.46).
- Set the four ten-sided wheels at X ±1.22, Y 0.49 and Z ±1.19. Use radius 0.49 m and width 0.41 m. Place the twelve-sided sensor disc at (0, 2.38, 0.92) with radius 0.93 m. Place the optical head pivot at (0, 2.68, 0.92) and point its emitter toward −Z.
- Keep the disc level, rotate the head around Y in `Idle`, spin the wheels around X in `Move` and recoil the emitter toward +Z in `Attack`.

### BastionTank

- Place the 3.42 × 4.12 × 0.79 m base at (0, 0.78, 0.28) and fit a 3.22 × 4.24 × 0.61 m orange hull at Y 1.24. Center 0.83 × 4.61 × 1.11 m tracks at (±1.57, 0.57, 0.27). Add five radius 0.41 m rollers per side, starting at Z −1.4 with 0.84 m spacing.
- Center the radius 1.26 m turret bearing at (0, 1.63, 0.15). Fit a 2.81 × 2.7 × 0.85 m turret at Y 2.06. Mount an eight-sided radius 0.26 m barrel 1.78 m long at (0, 2.1, −2.05) and a brake at Z −3.08.
- Yaw the bearing around Y in `Idle`, spin the rollers around X in `Move` and recoil the barrel and brake together toward +Z in `Attack`.

### ConcreteSlab

Use one unmodified cube with steel swatch 3. Set dimensions to 2 × 2 × 0.1 m and apply transforms with the local origin on the bottom face. The grid instances the first visible mesh with a MultiMesh. Bake all offsets into its vertices.

### GeothermalTap

1. Center a 12-sided turbine stack on the common plinth. The radius and center height pairs from bottom to top are (2.26, 1.08), (2.05, 1.75), (1.63, 2.30), (1.54, 2.86), (1.81, 3.50), (1.96, 4.12) and (1.63, 4.28). Use ink, faction paint, graphite, mint, bone, faction paint and ink.
2. Place the exhausts at X ±2.15, Z −0.96. Extend each radius 0.47 m shaft 4.75 m from the deck and add a broad enamel rim. Bend two 0.44 m square heat pipes from the turbine face out to Z 2.12 and down to Y 0.59.
3. Pivot the fan at (0, 4.4, 0). Space six 1.17 × 0.39 × 0.09 m blades at 60° intervals with 21° pitch. Loop a full turn every 2.04 seconds. Use a mint center cap.

### SilicaRefinery

1. Extrude a 4.87 × 4.65 × 1.66 m white body. Inset the upper perimeter by 0.2 m. Cut a 2.57 m wide intake on +Z. Add five steel rollers at 0.25 m intervals and a horizontal mint light.
2. Put 10-sided tanks at X ±1.76, Z −1.21. Give each a 0.61 m radius and 3.05 m height centered on Y 3.81. Add two painted collars, white lids and mint pressure indicators. Connect both tanks with 0.32 m square pipes behind the hopper.
3. Build the hopper around (0, 3.55, 0.41). Flare a 1.77 m square tray to 2.77 m over 1.33 m height. Inset a dark opening and arrange seven five-sided crystal tips inside, alternating teal and mint.

### RadarArray

1. Use a 4.39 × 4.39 × 1 m tapered base with a 0.86 m radius mast. Add twin braces and a mint ring at Y 3.76.
2. Pivot the rotating head at (0, 4.11, 0). Stand a 4.75 × 0.51 × 1.79 m graphite panel above it. On each face distribute eight 0.43 m wide teal plates at 0.55 m intervals. Place a mint slit across every plate and add painted end stops. Loop one turn every 7.14 seconds.

### BotFoundry

1. Build two 1.23 × 4.82 × 2.71 m enamel side walls at X ±1.99. Add vents and painted caps. Lay eight dark conveyor rollers 0.45 m apart along Z between the walls.
2. Span the posts with a 4.86 × 0.77 × 0.47 m beam at (0, 5, 0.78). Add six recessed slanted ink bands. Place the carriage origin at (0, 4.59, 0.78). Hang a piston, mint nozzle and two graphite grippers beneath it.
3. Slide the carriage between X −1.24 and +1.24 m in a 3.57 s round trip with eased reversals.

### PulseTurret and HostileTurret

1. Taper a 4.31 m square pedestal upward by 0.58 m over its 1.23 m height. Mount a 10-sided painted bearing of radius 1.51 m below a 1.35 m ink ring.
2. Parent all moving parts to an Empty named `TurretHead` centered on the vertical axis. The script aims this node in local radians. Face both barrels down Godot −Z, centered at X ±0.93, Y 2.87. Set muzzle ends at Z −2.66 and add two lit apertures.
3. Fit an enamel cover at Y 3.53 with a raised optical block. For the hostile version, substitute swatches 2, 3 and 11 for 4, 5 and 7. Replace mint sight lights with red.

### CrawlerHarvester

1. Fit a 2.66 × 3.48 × 0.89 m chassis between track assemblies at X ±1.23. Use three radius 0.5 m road wheels per side spaced 1.07 m apart. Build a white cab at (0, 1.53, −1.02), an ink windscreen with a mint slit and an overhead grille.
2. Add six gold teeth below the front scoop, spaced 0.51 m apart. For `Harvest`, pitch the scoop down 12° and back over 0.8 s, pivoting from the rear of the scoop.
3. Fit a 2.45 × 1.99 m dark bed at Y 1.28 with outward-angled 12° flanks. Set the tailgate at Z 1.88. Keep the five crystal tips below Y 2.27.

### SpectreSaboteur

1. Cut a narrow faceted graphite shell from a 1.49 × 3.38 × 0.79 m box, centered at Y 0.78. Add a shorter armored cover, an orange stripe and a mint sight.
2. Mirror each landing leg across X and Z. Connect the hull to the knee at (±1.11, 1.07, ±0.83), then to the runner at (±1.43, 0.16, ±1.32). Fit angular faction plates to the knees.
3. Mount twin teal canisters lengthwise at (±0.46, 1.49, 0.51) with 0.29 m radius, dark straps and mint nozzles. Angle the two rear fins toward X ±1.11, Y 1.77, Z 1.92. For `Attack`, pull both canisters rearward 0.1 m then return over 0.3 s.

### SkyCraneDrone

1. Taper a 1.55 × 3.42 × 0.93 m enamel fuselage centered at Y 0.96. Add an ink cockpit, front mint sight, twin skids and a lift magnet centered at (0, 0.14, 0.13). Keep the lift magnet clear of the skids.
2. Use two diagonal spars per side to support nacelles at (±1.94, 1.24, 0). Center the rotors at Y 1.95. Give each three 1.33 × 0.26 × 0.10 m blades with 9° pitch. Gold tips extend to a radius of 1.635 m.
3. Spin the rotors in opposite directions with linear quarter-turn keys and a 0.621 s period. Maintain rotation while hovering. Keep altitude and airlift travel on the game controller.

The detached pod keeps the dark motor casing, a buckled orange collar and a torn spar. The broken rotor has one intact gold tip, a bent blade and a splintered stub. Each piece shares the trim material and turns around its own vertical shaft. With Y up, place the pod pivot 0.54 m above the ground and the rotor pivot 0.20 m above it. The cached meshes contain 226 and 190 triangles respectively.

### SeismicLeviathan

1. Build a faceted 14-sided throat of radius 2.64 m from Y −0.655 to +0.755. Recess concentric rust, red and ink bands around the mouth. The game raises the entire mesh during a breach.
2. Repeat a mineral jaw sector 14 times around the vertical axis. Put the roots at radius 2.2 m, height 0.49 m. Alternate outward spikes ending at radius 3.09 m and heights 2.83 or 3.81 m. Aim the inner ivory teeth toward radius 1.22 m at heights 3.40 and 4.25 m. Cant the shorter amber teeth in to radius 0.61 m.
3. Place each hinge on the tangent at the jaw root. Splay the teeth at −0.24 radians, close to 0.32 from 0.34 to 0.51 seconds, then relax to 0.18 at 0.81 seconds. Motion Off holds 0.14 radians. The field supplies breach timing, position and damage.

### RivalCore and HostileRover

For the RivalCore, start with an 8 m square deck. Extrude a dark 7.21 × 6.72 × 1.58 m bunker and tiered central keep at Z −0.65. Mirror two towers at X ±2.58 with capped exhausts at Z −1.25. Set banner poles at Z 1.78 and hang red 1.33 × 2.53 m standards with nested black and gold diamonds. Use inward-slanted red lights on the central visor. For the HostileRover retain the VanguardRover rig and use the HostileTurret color substitutions.

### SurveyCache

Export `res://assets/models/SurveyCache.glb` with a ground-centered root. Keep the case under 300 triangles.

1. Bevel the vertical corners of a 2.6 × 1.72 × 0.88 m steel box by 0.23 m and place its center at Y 0.44. Fit a 2.65 × 1.76 × 0.28 m orange lid at Y 1.0 with a 0.22 m corner cut.
2. Place two light steel retaining bands at X ±0.82, Y 0.72. Each measures 0.23 × 1.8 × 0.97 m. Add a mint 0.86 × 0.08 × 0.33 m catch at (0, 0.7, 0.89).
3. Make the beacon from two octagonal cylinders with radii 0.38 and 0.16 m, heights 0.36 and 0.52 m, centered at Y 1.31 and 1.73. Use enamel and mint. Join the pieces as one static mesh. Keep the pickup passable. The simulation tests the 4 m radius directly.

## Export and verify

Export selected objects as glTF Binary with +Y up, UVs, normals and named animation tracks. Place each file at `res://assets/models/<Root>.glb`. Name looping clips `Idle` and `Move` and enable loop mode on import. Use `Attack` only for weapons and reserve `Harvest` for harvesting equipment. Check that the importer names the playback node `AnimationPlayer`. Share the same imported palette material across replacements. Run the field and verify ground contact, heading, dish clearance and silhouette from above.

The [Kenney dish](https://poly.pizza/m/IDRrztoAMB) and [Quaternius rover](https://poly.pizza/m/WRd1piJOfh) are visual references. The fallback geometry is built locally from primitives and profile sections. Additional CC0 reference models include Kenney’s [Double Turret](https://poly.pizza/m/wMb4gh6STL) for barrel proportions, the [Quaternius Modular Sci-Fi Megakit](https://quaternius.com/packs/modularscifimegakit.html) for industrial panels, the [Sci-Fi Essentials Kit](https://quaternius.com/packs/scifiessentialskit) for robot silhouettes and [iPoly3D’s Crystal](https://poly.pizza/m/dxCmHfpqc5) for mineral facets.
