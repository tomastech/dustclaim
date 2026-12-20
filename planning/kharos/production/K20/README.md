# K20 · Inspect a site before spending

On original campaign Kharos IV, tap terrain to pin a footprint. Tap **Place** to pay or **Cancel** to leave. Pick another tile to compare it. Desktop retains its pointer preview and single placement click. Opening Build from the wheel spends nothing.

[Chrome with safe insets](SafeWide.png) · [2,000 CR pinned](SafeSite.png) · [1,400 CR after Place](SafeRefinery.png)

## Read the ground

| Decision | Narrow | Wide |
|---|---|---|
| An occupied core blocks the order | [320 × 800](320x800/Occupied.webp) | [1200 × 750](1200x750/Occupied.webp) |
| Compare a bare forward refinery | [320 × 800](320x800/Forward.webp) | [1200 × 750](1200x750/Forward.webp) |
| Inspect a tap at +200 MW projected | [320 × 800](320x800/Power.webp) | [1200 × 750](1200x750/Power.webp) |
| Check a 3×3 foundation before paying | [320 × 800](320x800/Grade.webp) | [1200 × 750](1200x750/Grade.webp) |
| Rotate around the same pin | [320 × 800](320x800/Turned.webp) | [1200 × 750](1200x750/Turned.webp) |
| Spend elsewhere while holding Place | [320 × 800](320x800/Shortfall.webp) | [1200 × 750](1200x750/Shortfall.webp) |
| Use a paid pad with an open approach | [320 × 800](320x800/Paved.webp) | [1200 × 750](1200x750/Paved.webp) |
| Surround the apron with four scouts | [320 × 800](320x800/Apron.webp) | [1200 × 750](1200x750/Apron.webp) |
| A turret would take the grid to −5 MW | [320 × 800](320x800/Low.webp) | [1200 × 750](1200x750/Low.webp) |
| Try a 1.06 m rise outside the basalt | [320 × 800](320x800/Slope.webp) | [1200 × 750](1200x750/Slope.webp) |

A crossed footprint and the first reason identify a rejected site. Paving, grade and power are separate. The number in metres is the height range sampled every metre over the footprint. A valid basalt surface can be flat. The preview uses current power and this machine's contribution if completed now. Other pending work can still change that margin.

A chevron and two rails mark a visible approach from 8 to 5 metres out. It checks the local navigation cells, visible units and sensor coverage. A tight lane or negative output is a warning. A crew can move, a generator can come online and neither condition changes the existing building rules. The approach is local advice, without promising an entire route. Buildings retain the game's fixed axes. Rotating the view leaves the site on the same tiles.

## Transaction replay

Each successful purchase emitted one `GridBuilder.construction_started(code, cell, price)` on Kharos. Preview, cancellation, stale input, occupied ground and repair emitted none. Repair and completed works continue to use existing ground history. An actual manual building also reconciles the opening plan so a matching queued order no longer counts down over construction.

| Step | Debit | Remaining |
|---|---|---|
| Start | 0 | 2,000 |
| 3×3 foundation | 180 | 1,820 |
| Refinery on those nine tiles | 600 | 1,220 |
| Repair after 960 damage | 180 | 1,040 |
| Geothermal tap | 300 | 740 |
| Single slab | 20 | 720 |

[15 checks passed](Checks.txt). [KharosPlacementTest](../../../../tests/KharosPlacementTest.gd) also pins, turns, cancels and reselects. It checks a changed balance and a unit moving onto the tile between press and release. A rejected preview kept the terrain mask byte-identical. The competing-spend case temporarily sets 179 CR then restores the test budget. The table traces only committed purchases. The independent camera check also caught a stale offscreen confirmation in the fixture. The test now actually moves the camera to the new site before paying.

Run `python3 .umpire/game.py test History Industry Field Opening Economy KharosPlacement KharosHistory KharosHUD`. For native frames use `Godot --resolution 320x800 res://tests/KharosPlacementTest.tscn -- --capture` in a disposable copy with private HOME. Repeat at 1200×750. Both passed on Godot 4.8 Compatibility, Apple M1 Max, muted, Motion Off, seed 173, Kinetix, 192, Normal, two rivals.

The [safe-area replay](../../../../.umpire/browser.mjs) passed twice on a private local Web export. The temporary server and browser check used an ephemeral loopback port. The active preview was left alone. Emulated Chrome DPR 2 covered a cold start, rotation, inset changes, zoom, canceled movement, issued Attack and the separate inspection and payment taps. Live hardware, screen readers and human comprehension remain untested.
