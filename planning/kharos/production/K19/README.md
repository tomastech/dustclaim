# K19 · Put a decision between sighting and contact

On original campaign Kharos IV, tap **backquote** or the brass ring above the right edge of the command bar. Move with the arrows and choose with Enter, or click a sector. Hold backquote and flick to choose on release. Flicking back to the middle cancels. Shift + backquote opens the list. A long stationary launcher press opens that list on touch. Escape or a tap outside dismisses it. The direct strip remains available in normal play.

The 0.20× cap ends on release. A separate Confirm is at normal selected speed and the state is checked again. Pause stays paused. Losing the selected unit, loading a game or a second finger can cancel the gesture. Remapping uses the Godot input action `field_wheel`. There is no new in-game binding editor.

[Chrome choice](deskPick.png) → [Move armed](deskArmed.png) · [Keyboard list](deskList.png) · [Flick](deskHold.png) → [Attack armed](deskAttack.png) · [Touch](phonePick.png) → [Move armed](phoneArmed.png)

These are local Chrome WebGL captures on a disposable export, 1200 × 750 and emulated 390 × 844 at DPR 2. A native test accepted the shifted backquote. On the first browser run that key skipped the list and the next Escape cleared selection. Accepting the tilde variant fixed the observed sequence. Compact layouts still cover part of the battlefield while choosing.

## Rescue comparison

At first live sight of the [K11 attacker](../K11/README.md), send the 90 HP crawler back with the strip, cancel the selector immediately and use the strip, or hold the selector for 300 display steps at 60 Hz before choosing and confirming Unload. The script confirms in the same step. The game runs at 4× outside the wheel. The table shows simulated seconds to a receipt.

| Route | Direct | Cancel → direct | Five real seconds choosing |
|---|---:|---:|---:|
| [173 crossing](173-0.png) | 3.93 | 3.93 | 4.93 |
| [173 shelf](173-4.png) | 12.13 | 12.13 | 13.13 |
| [951060807 crossing](951060807-0.png) | 4.20 | 4.20 | 5.20 |
| [951060807 shelf](951060807-4.png) | 12.73 | 12.73 | 13.73 |

All 12 staged trips credited 100 once, with 90 HP remaining. [WheelRescue](../../../../tests/WheelRescueTest.gd) compares the actual commands and clock. [FieldWheel](../../../../tests/FieldWheelTest.gd) separately sends native input events through the viewport while paused and at 1×, 2× and 4×. It checks a deliberate second commit, a stale cargo refusal, no spend, restoration of the pinned site, interruption by second finger, resize and loss of focus, shortcuts, a changed squad and the edge between Move and Attack.

Run `python3 .umpire/game.py test FieldWheel WheelRescue KharosClock FieldCommands CommandWheel Rush Frontier Field Opening Planet Match KharosHUD`. For screenshots run the two new scenes in a disposable HOME with PLATES set to an empty absolute path. Use 1200 × 750, 60 Hz and the Dummy audio driver. No player preference, screen-reader support, physical touch, load performance or actual human reaction time has been established.
