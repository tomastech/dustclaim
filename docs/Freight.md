# TradeConvoy · Blender blueprint

[FreightConvoy.gd](../scripts/world/FreightConvoy.gd) uses the loader in [RelayModels.gd](../scripts/world/RelayModels.gd). The procedural truck uses the existing trim sheet and eight copies of a shared wheel mesh. Its two amber bins carry silica. The dark cassette with mint reels carries a technology license. The two versions measure roughly 3.28 × 5.61 × 2.56 m and use 1,092 and 1,188 triangles respectively, including wheels and beacon. Keep each visible version below 1,200 triangles.

The [Quaternius armored truck](https://poly.pizza/m/VvX8nmoCN5) is a cab and body reference. The in-game chassis and cases are built locally.

## Assembly

Follow the [shared Blender setup](../scripts/world/MODELS.md). One Blender unit equals one meter. Coordinates and dimensions below use Godot X, Y, Z in meters. Enter positions as X, −Z, Y in Blender and dimensions as X, Z, Y. The nose points toward Blender +Y. Use flat faces and nearest filtering on [trim_palette.png](../assets/textures/trim_palette.png). Place each face's UVs at U = (swatch + 0.5) / 16 and V = 0.5.

1. Center a root Empty named `TradeConvoy` on the ground between the axles. Cut 0.26 m diagonals across the plan corners of a graphite box measuring 2.42 × 0.74 × 5.46 at (0, 0.8, 0). Add a 3.12 × 0.23 × 5.45 faction-colored deck at Y 1.21. Give it the same corner cuts. Use swatches 1 and 7. The procedural truck substitutes the seller's faction paint on the deck and roof. An imported GLB uses the authored paint.
2. Shape an enamel cab at (0, 1.53, −1.70) measuring 2.62 × 0.56 × 1.96. Fit an ink visor measuring 2.53 × 0.46 × 1.82 at (0, 1.96, −1.64). Inset its top edges 0.17 m. Add a mint windshield strip measuring 1.75 × 0.22 × 0.06 at (0, 1.97, −2.48), pitched −20° around Godot X. Cap the cab with a 2.43 × 0.16 × 1.64 roof at (0, 2.24, −1.61). Use swatches 4, 0, 10 and 7.
3. Center the steel bumper at (0, 0.86, −2.70), sized 2.88 × 0.44 × 0.27. Place twin 0.44 × 0.19 × 0.13 headlamps at (±1.01, 1.47, −2.68) and 0.34 × 0.18 × 0.09 tail lamps at (±1.11, 1.16, 2.73). Add steel rails measuring 0.23 × 0.21 × 3.19 at (±1.36, 1.43, 1.01).
4. Make eight ten-sided tires of radius 0.56 and thickness 0.59, each turning on X. Put their centers at X ±1.27, Y 0.56 and Z −2.04, −0.68, 0.68 and 2.04. Add an eight-sided steel hub of radius 0.32 and thickness 0.07 on each outward face, offset 0.31 m along its axle. Put a short ivory spoke on the hub to show rotation. Link duplicates before animation.
5. Group the two ore bins under an Empty named `Silica`. Each gold bin measures 2.47 × 1.01 × 1.54 and sits at Y 1.83 with centers at Z 0.19 and 1.86. Chamfer corners by 0.17 m and inset the top 0.08 m. Fit an orange 1.96 × 0.10 × 1.12 lid at Y 2.35. Add graphite straps measuring 0.16 × 1.12 × 1.59 at X ±0.73 and Y 1.90. Use swatches 8, 7 and 1.
6. Under a sibling Empty named `Tech`, place a teal 2.48 × 0.92 × 3.17 cartridge at (0, 1.79, 1.04) and an ink lid of the same footprint and thickness 0.17 at Y 2.27. Chamfer corners by 0.26 m. Put mint ten-sided reels of radius 0.55 and height 0.07 at Y 2.385 and Z 0.39 and 1.69. Inset graphite hubs of radius 0.30. Add two mint side strips at (±1.24, 1.92, 1.04). Use swatches 9, 0, 10 and 1. Keep both cargo groups in the GLB so the loader can show the right one.
7. Place a radius 0.31 beacon base at (0, 2.35, −1.61) and a 0.51 × 0.17 × 0.19 light bar at Y 2.47. Anchor its pivot on the vertical axis through its center. For the mobile footprint, use a 3.2 × 1.25 × 5.6 guide named `TradeConvoy-colonly`. Exclude the guide from the game export. The simulation computes paths and impacts directly.

## Motion and export

Keep the root fixed. Bake looping `Idle` and `Move` actions with linear quarter-turn keys. The beacon turns at 4 radians per second. During `Move`, the wheels rotate toward the nose at 5.4 / 0.56 radians per second, one revolution per 0.652 seconds. The procedural wheels use actual distance traveled during acceleration and braking. Godot supplies ground alignment, steering and dust for both versions.

Export the selected hierarchy and actions with glTF +Y up, applying all mesh transforms before rigging. Save as `res://assets/models/TradeConvoy.glb`. Check one ore shipment and one technology shipment to verify the correct group appears, all eight tires meet the ground and the cab leads on turns.
