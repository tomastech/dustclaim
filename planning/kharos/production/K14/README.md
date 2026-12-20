# K14 · A brass selector at play size

Follow the mint command marks to the gold notch. A solid rim means ready. Broken segments mean unavailable. Focus still reaches a locked choice so its hub can say why. The center cancels. Confirmation replaces the dial with two distinct targets. No wash covers the rest of the map.

## Actual-size native views

Open the PNGs at 100%. The game is paused, sound muted and Motion Off. The crawler carries 72 ore. The mixed crew adds the command rover. The foundry has a real outage. Destroying the chosen crawler invalidates the dial.

| Display | Loaded | Confirm | Mixed | Offline | No selection | Lost | 200% type |
|---|---|---|---|---|---|---|---|
| 1440 × 960 | [Loaded](1440x960/Loaded.png) | [Confirm](1440x960/Confirm.png) | [Mixed](1440x960/Mixed.png) | [Offline](1440x960/Offline.png) | [Empty](1440x960/Empty.png) | [Lost](1440x960/Lost.png) | [List](1440x960/List.png) |
| 320 × 800 | [Loaded](320x800/Loaded.png) | [Confirm](320x800/Confirm.png) | [Mixed](320x800/Mixed.png) | [Offline](320x800/Offline.png) | [Empty](320x800/Empty.png) | [Lost](320x800/Lost.png) | [List](320x800/List.png) |
| 844 × 390 | [Loaded](844x390/Loaded.png) | [Confirm](844x390/Confirm.png) | [Mixed](844x390/Mixed.png) | [Offline](844x390/Offline.png) | [Empty](844x390/Empty.png) | [Lost](844x390/Lost.png) | [List](844x390/List.png) |
| 450 × 760 | [Loaded](450x760/Loaded.png) | [Confirm](450x760/Confirm.png) | [Mixed](450x760/Mixed.png) | [Offline](450x760/Offline.png) | [Empty](450x760/Empty.png) | [Lost](450x760/Lost.png) | [List](450x760/List.png) |

## Reach and contrast

The [component test](../../../../tests/CommandWheelTest.gd) clamps the selector from a corner and probes a 48 px diameter circle at every command center. Across four safe rectangles, two type scales, eight slots and 24 directions, all 1,536 perimeter samples picked their intended slot. Dimensions are local display pixels. The controls use the same positions and cues with Motion Off.

| Available area | Center to mark | Ring depth | 200% two-column target |
|---|---|---|---|
| 1440 × 960 | 134.26 | 119.56 | 245 × 73.6 |
| 320 × 719 after top 47 and bottom 34 | 104.12 | 92.72 | 160 × 73.6 |
| 750 × 369 after 47 either side and bottom 21 | 108.23 | 96.38 | 245 × 73.6 |
| 450 × 760 | 108.23 | 96.38 | 225 × 73.6 |

Text is 18 px on the large ring and 15 px on compact rings. Above 108% type, below 146 px radius or by explicit request, the two-column layout reads left to right then down. At 200% it uses 32 px action text. Allow at least 240 px usable height for five rows with 48 px targets. Confirmation has 56 px targets.

Computed relative luminance ratios from the solid sRGB fills in [CommandWheel.gd](../../../../scripts/world/CommandWheel.gd) are 11.75 to 1 for pale lettering on slate, 12.33 to 1 for dark lettering on focused gold, 9.15 to 1 for muted lettering on the disabled ring, 7.01 to 1 on disabled list cells and 8.69 to 1 for mint glyphs on slate. These are design colors, before antialiasing. [Two grayscale crops](Gray.png) retain the notch, light sector and rim gaps.

## Same battlefield, opposite bearings

These are layout studies. The native component sits over the matching K03 reference frames at zoom 34. Its selection comes from a staged field, independent of the recorded scene. Compare each pair for obstruction and silhouette.

| Scene | First bearing | Opposite |
|---|---|---|
| Ridge | [View](matched/ridge-00-34.jpg) | [Reverse](matched/ridge-10-34.jpg) |
| Construction | [View](matched/plant-00-34.jpg) | [Reverse](matched/plant-10-34.jpg) |
| Extraction | [View](matched/bite-00-34.jpg) | [Reverse](matched/bite-10-34.jpg) |
| Delivery | [View](matched/dock-00-34.jpg) | [Reverse](matched/dock-10-34.jpg) |
| Volley | [View](matched/fire-00-34.jpg) | [Reverse](matched/fire-10-34.jpg) |
| Aftermath | [View](matched/after-00-34.jpg) | [Reverse](matched/after-10-34.jpg) |

[Muted sweep](Sweep.mp4) runs six seconds at 1200 × 750 and 30 fps. First come two seconds of reverse-view 1× footage with clockwise keyboard focus, then a scripted circular pointer sweep over 4× footage, then the same path with Motion Off. Focus changes immediately. These composites show occlusion and legibility. They cannot establish live frame pacing, finger comfort or first-use success.

## Integration

Attach a [CommandWheel](../../../../scripts/world/CommandWheel.gd) to a full-screen layer first. Set size in display pixels and scale by logical viewport size divided by display size. Call `present(entries, safe, anchor, text_scale, as_list)` with the [K07](../K07/README.md) snapshot and local coordinates. `hit(local_point)` returns a slot or −1. The host can preview a held direction with `_focus(index)`.

Right and Down step clockwise from Move. Left and Up reverse. Enter or Space chooses. Escape, the hub and a release outside cancel. The list header cancels. Accessible focus follows the label and reason. Listen for `chosen(index)` and `dismissed`. After a successful release requiring confirmation, call `confirm(index)`. The next choice while `confirming` asks the host to commit. Use `invalidate("Unit lost")` on loss. The host hides the control on completion and owns field input, time and focus restoration.

Run `python3 .umpire/game.py test CommandWheel FieldCommands`. For native frames run `Godot --resolution 320x800 res://tests/CommandWheelTest.tscn -- --capture --still` in an isolated project with private HOME. Repeat at the sizes above. Tested on Godot 4.8 Compatibility, Apple M1 Max. Keyboard and pointer events were synthesized. Physical touch, screen readers, browser mapping, multi-touch cancellation and playtest recognition await K19 and subsequent trials.
