# Dustclaim terrain

Attach `res://scripts/world/KharosTerrain.gd` to an identity `Node3D`. At startup it builds `Dunes` and `Strata` (both `MeshInstance3D`), a shared `AetherSilica` batch and one `MultiMeshInstance3D` for each imported rock model. There are no signal connections. The indexed ground uses [Regolith.gdshader](Regolith.gdshader). The ground and fallback rock batches are grouped into 96 m sections with independent camera culling. Edge vertices sample the same global elevation and normal field. Four skirts continue the map edges and a 0.7 m margin covers relief displacement. The mineral spires share one instanced prism so individual shards can shrink and darken during extraction. All these props use the trim material.

The ground stores distance to the plateau edge in UV.x and shading from nearby rocks and surface curvature in UV.y. Two seamless 256 × 256 noise textures with mipmaps are generated once and reused across maps. The shader projects the current planet's section of [orbital.png](../../assets/textures/orbital.png) at two different scales and angles, varying the crop and fading both projections near their edges. The orbital colors become stronger at long range. Up close, the dark buildable plateaus, ore, and local rock detail stand out. The same ground mesh receives drifting cloud shadows, wind ripples on Kharos, glowing lava seams on Ember, blue ice cracks on Nacre, mineral bands on Meridian, pulsing fault lines on Vesper and advancing foam on Glasswater.

The map seed drives broad slopes and runoff that bend smaller folds in the terrain. On Vesper, each ravine varies in depth and width and can branch into smaller channels. Rock formations vary in taper, crown and side spurs without changing collision discs. The terrain mesh and ground picking still use the same heights. Previously saved settlements adopt the new relief when reopened. Their horizontal positions, buildable cells, obstacle discs and ore indices are unchanged. Keep the earlier placement calculation in `_ore_score` independent of the visible terrain so changes to the mesh cannot change the random sequence that populated a checkpoint.

The first crawler load starts with a small scuff. FieldHistory advances the cut every five units removed through the first hundred, then every 25. Depth reaches 0.62 m at 900. The cache refreshes at most four times a second and only uploads changed work. Hidden mines retain the last observed surface until scouted. Exhausting the planet-wide quota does not excavate untouched ore.

Select the map size and seed before deploying. Travel stops 2 m inside the boundary. Building centers stay at least 6 m inside it. Each tactical tile measures 2 m along both axes. The world origin remains at tile (32, 32).

| Map width | Half width | Tiles per side | Tile coordinates | Travel limit | Building limit | Rival limit | Deposits at capacity |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 288 m | 144 m | 144 | −40 to 103 | ±142 m | ±138 m | 2 | 35 |
| 384 m | 192 m | 192 | −64 to 127 | ±190 m | ±186 m | 4 | 47 |
| 480 m | 240 m | 240 | −88 to 151 | ±238 m | ±234 m | 6 | 59 |
| 576 m | 288 m | 288 | −112 to 175 | ±286 m | ±282 m | 7 | 81 |
| 672 m | 336 m | 336 | −136 to 199 | ±334 m | ±330 m | 7 | 97 |

## Reproducing a map

Call `KharosTerrain.configure_map(seed_value, extent, locations, bases, generated, biome_id)` before validating the field. Supply the half width in meters, a list of world positions beginning with the player core and followed by the four relays, and the active rivals keyed by their simulated addresses. Set the combat map to the same positions. On successful validation call `terrain.rebuild()` before resetting units and buildings. For a rejected save, restore the previous configuration. The terrain and siting caches detect a map change before the new meshes appear.

Use `biome_id` 0 through 5 for Kharos IV, Ember Reach, Nacre, Old Meridian, Vesper Rift and Glasswater in that order. The biome changes elevation, plateau outlines, deposits and rock formations. For exact replay, restore the saved terrain ID independently of career progress. Older maps use terrain 0.

Frontier landings keep the biome geometry. When the terrain rebuilds, the expedition's seed sets the wind direction and scale, its tint colors exposed mineral belts, and its hazard selects the surface effect. Wind blows dust across dune crests, heat lights up deep seams, and cold adds glints to ice. Faults reveal bands in the rock, rift pulses travel through fractures, and brine leaves luminous tide lines. All six effects reuse the ground's existing shader samples and draw call. In both modes `terrain.wind` is a world XZ velocity in metres per second. The simulation calls `terrain.advance(delta)` to advance `terrain.exposure`. Pausing or reducing motion stops the clock. Returning to a charted world clears the frontier climate even when the map seed and mesh are reused.

## Outpost captures

`KharosTerrain._capture_lines` sends the occupied positions in current sight to `Regolith.gdshader`. The player's order has priority among up to eight active circles. The shader measures the 9 m radius on the world XZ plane and uses the ground gradient to maintain a thin stroke across slopes and zoom levels. Geometry in front of the surface covers it. The 12 m territory edge still comes from FieldVision. Defenders can contest from there. Capture progress and health are separate bars in FieldHUD.

## Surface history

After rebuilding the terrain, pass the latest observed state to `terrain.update_history(worksites, mines, scars, ruts)`. Supply typed `Array[Vector3]` snapshots. The last argument defaults to an empty array. X and Z locate each mark in metres. Y is the completed fraction of a building, the extracted fraction of a deposit, or the radius of a burn in metres. [FieldHistory.gd](FieldHistory.gd) owns these records and the visibility checks. An unseen rival's current mining and building state must stay out of the snapshots. A second landing clears the marks even when it reuses the same mesh.

[RegolithHistory.gd](RegolithHistory.gd) packs up to 256 pads, 100 mines and 128 scars into a single RGBA8 texture at up to 1.5 samples per metre, capped at 768 pixels per side. Red stores the graded shoulders, green the pit rings, blue the asymmetric blast pattern and alpha the paired wheel ruts. `UnitBase.advance` samples a loaded crawler every 0.5 m of ground travel on the way back to a refinery. `FieldHistory.track` keeps up to 4,096 distinct samples within 12 m of the seam. X and Z hold the center to the nearest eighth of a meter. Y encodes travel direction as a fraction of a half turn in 64 steps. Each stamp places two wheels at the model’s actual track width. Rival marks require a visible seam, visible vehicle and on-screen contact. New samples stop at the cap, preserving older paths. Earlier saves without `ruts` start with an empty track channel. The texture updates only on a changed snapshot. At capacity, the oldest minor mark retires first. With 128 wrecks, minor hits leave no new marks and a new wreck replaces the oldest. Adding a burn to a full list clears the retired footprint and restores overlapping burns without rebuilding the other channels.

A second R8 texture stores a signed height change per existing terrain vertex in 5 mm increments. The shader and `height_at` share these values and the original triangle diagonal. Excavation can lower a vertex by 0.62 m and raise the outer rim by 0.18 m. Basalt retains its level construction surface. Dark scuffs and fractured edges remain visible there. Navigation discs, resource indices and buildability stay fixed. For a visual check, inspect the same vein at 0%, 45% and 100% extraction, rotate the camera through 90 degrees over a cooled impact, then clear the snapshots and compare the deposit heights and shard positions with the original landing.

Generated campaigns reserve the opening construction area and vary the positions of five nearby deposits. Every active rival receives a plateau with two nearby deposits. The generator pairs deposits farther away with basalt shelves, then places mesas and mineral spires in the open desert. Each map starts with 35 deposits. Each rival after the second adds six. The 576 m map adds 16 more and the 672 m map adds 32. Use `KharosTerrain.vein_count(extent, bots)` for the expected count or read `KharosTerrain.VEINS.size()` after configuration. Deposit order stays fixed for a given configuration, so a saved quantity returns to the same field. Legacy campaigns retain their original 384 m layout, including the first 11 deposit indices and former core plateaus.

Terrain samples are 1.5 m apart on maps up to 480 m wide. The two largest maps sample terrain every 2 m to keep the surface mesh small. Sample `height_at(x, z)` after the node enters the tree. It follows the same triangle diagonal as the visible sand. In each `obstacles()` entry, X and Z locate a prop and Y stores its radius in meters. Add vehicle clearance when routing.

For comparison images, run a graphical editor with `godot --path . --resolution 1200x750 --audio-driver Dummy res://tests/BiomeTest.tscn -- --capture --overview` using a disposable home. The test prints its directory and the layout hash for each planet. It uses seed 173, a 288 m field and two rivals. The six `biome0.png` through `biome5.png` images show the opening settlement at zoom 42. The corresponding `overview` images center the camera at the world origin at maximum zoom 144 and hide fog and the HUD for inspection. Run `python3 .umpire/game.py test Biome` for the elevation repetition check and the full set of generated layouts.

[RivalSiting.gd](RivalSiting.gd) scores locations using clearances, access, mineral reserves and exposure. [RivalIndustry.gd](RivalIndustry.gd) preserves old pad positions for saved games. Construction and destruction update the shared navigation grid. The [fog shader](FieldVision.gdshader) reconstructs the world position from each pixel’s depth and samples the survey map. Targeting uses exact distances.

## Rival construction

Each commander funds construction from its own treasury. A bilateral pact applies only to its two participants. Rival builders avoid deposits claimed by an allied outpost and place defenses toward opposing forces.

| Commander | Industrial choices on generated maps |
| --- | --- |
| East | Opens with a refinery, then a forward-facing foundry before the power tap. |
| West | Builds the defense turret before the foundry and prefers nearby expansion sites. |
| Flint | Prioritizes a second refinery after power and values rich, contested deposits. |
| Vesper | Favors a flank for both the foundry and the mining outpost. |
| Sol | Advances the foundry toward enemy structures and prefers distant outposts. |
| Frost | Looks toward opposing mining facilities when choosing deployment lanes. |
| Moss | Establishes a distant outpost before completing the core defenses. |

## Blender replacements

Use meters at unit scale 1, flat shading and a ground-centered origin. The [Kenney Nature Kit](https://kenney.nl/assets/nature-kit) includes CC0 rocks suitable for reshaping into the boulder silhouettes. The procedural meshes are original. Keep one visible mesh per GLB. Join the pieces, apply all transforms, triangulate and recalculate outward normals. Name each mesh after its file stem.

| Export path | Construction at unit scale | Triangle limit |
| --- | --- | --- |
| `res://assets/models/BasaltMesa.glb` | Use a nine-sided cylinder. Extrude successive rings at the radius and Z pairs below. Leave the underside open. Cap the summit with a nine-triangle fan. | 180 |
| `res://assets/models/BasaltPebble.glb` | Use five sides. Scale the ring at Z −0.32 to radius 1 and the ring at Z 0.75 to radius 0.57. Fan the top into a point at Z 1. Offset alternate rim vertices radially by −0.12 m. | 24 |
| `res://assets/models/AetherSilica.glb` | Join nine five-sided prisms. For prism index i from 0 to 8, place the base at radius 0.085i and angle 137.5°i, Z −0.1. Use height h = 1.38 − 0.115i and radius 0.15h. Place the shoulder at 0.74h and taper to a single tip. Lean outward by 0.09i meters per meter of rise. | 180 |

Use these mesa rings from bottom to top, in meters.

| Radius | 1 | 0.94 | 0.78 | 0.76 | 0.68 | 0.59 | 0.66 | 0.58 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Z | −0.5 | 0.18 | 0.24 | 0.43 | 0.49 | 0.81 | 0.85 | 1 |

For each mesa column, vary the radius by up to 15% and the height by up to 0.07 m. Keep the same offsets through the stack to preserve ledges. Collapse each face's UVs to the center of a swatch on `res://assets/textures/trim_palette.png`, with U = (swatch + 0.5) / 16 and V = 0.5. Use swatches 12, 13, 6, 14, 12, 1, 6 and 13 from foot to summit, 12 and 13 for pebbles, 9 and 10 for crystal sides, and 5 for glints.

Export selected objects as glTF Binary with +Y up, UVs and normals. These are static props. The runtime generates collision discs and uses the first visible mesh with a shared material. If a separate editor collision hull is needed, name the duplicate with the `-colonly` suffix and keep it outside the visible mesh. After Godot imports each file, restart the scene and verify the bases sit below the sand and the painted ledges face outward.
