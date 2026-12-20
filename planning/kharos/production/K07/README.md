# K07 · One order path for Kharos IV

A held command keeps the crew and variant the player chose. Releasing it against a different crew stops the order. The wheel exposes the same field actions as the strip. Its independent input and slow-time host belongs to K19.

## Commands in clockwise order

The [strip and descriptors](../../../../scripts/world/CommandBar.gd) take availability from [operations](../../../../scripts/world/FieldOperations.gd), [squad](../../../../scripts/world/SquadOrders.gd) and the existing grid. Crew means living, visible, player-owned units that are neither being carried nor carrying a passenger. A fighter must also belong to the game's fighter set. Selecting a structure uses the player's grid.

| Compass and ID | With this selection | On acceptance | Cost and recovery |
|---|---|---|---|
| N · `MOVE` | Crew | Arm a destination. Drag sets facing | Free. Select units first |
| NE · `ATTACK` | At least one fighter | Arm attack move or focus a visible enemy. Preserve Siege and Scramble | Free. Pick a fighter or choose a visible enemy |
| E · `stop` | Crew | Confirm Hold. Stop the selected crew | Free. Select units first |
| SE · `PATROL` | Fighters | Mark points then start the circuit with the existing controls | Free. Finish or cancel an open route first |
| S · `build` | Any | Open the build tray | Opening costs nothing. Grid checks price, clearance and funds at placement |
| SW · `train` | A completed, online foundry | Select the plant and open Train | Opening costs nothing. Training checks the live unit price and prerequisites. An outage locks new orders. The strip still offers a missing foundry blueprint |
| W · `work` | One crawler, one unladen aircraft or a damaged building | Target Harvest on a known seam. Confirm Unload, Rescue or Repair | Free except Repair, priced by the grid. A mixed squad, full health, missing refinery or shortfall explains the lock |
| NW · `locate` | Any | Focus breach, capture or damage report, selection or home in that order | Free. No unit order |

Direct buttons retain one-press actions, including automatic seam choice. Explicit Harvest asks for a known deposit. Existing handlers still decide route availability, target visibility, payment and queue identity. Invalid routes can therefore fail after a valid choice.

## Host contract

1. Call `bar.wheel_actions()` once on opening. An empty array keeps other planets out. Keep these dictionaries in their original order. Each records ID, operation, label and glyph, intent, live detail, price, disabled reason, crew IDs, building and destination, menu, armed order and preview.
2. Call `bar.release_action(entry)` once. False rejects the gesture. A successful focus, tray or targeting intent has already gone to the common dispatcher. A successful `confirm` intent has issued nothing.
3. For that pending choice call `bar.confirm_action(entry)` on a separate acceptance. This checks live context again and consumes the entry. Call `bar.cancel_action(entry)` instead on dismissal. Canceling a newly armed target restores a saved build preview and cursor if the same crew is still selected.
4. Discard all snapshots at close. Never retry another slot on failure. Armed map commits check crew identity again. Picker eligibility cannot grant sight.

## Isolated replay

[Raw comparisons](Orders.txt) show state, Hold flag, route, selection identifiers, menu, selected building and credit delta. The first identifier scopes the squad instance. The others identify its members. Selecting the foundry replaces the unit selection. IDs vary between runs. The test compares direct and selector values in one run before printing a matched row.

All eight matched. Move, attack move and patrol began at the same waypoint. The full crawler returned to the refinery. Locate focused the actor. Opening either tray spent zero credits. Training with one credit missing queued nothing. At the exact price one Vanguard entered the queue and consumed that amount. Repair declined insufficient funds and a changed quote, then consumed exactly the fresh quote once.

[FieldCommandsTest](../../../../tests/FieldCommandsTest.gd) also checks an empty selection, a mixed squad, an empty crawler sent to seam 1, cargo changing between decisions, preview cancellation, selection loss before release and after arming, Rescue, a passenger attaching, a drone destroyed mid-gesture, a target in fog, an offline plant, repeated acceptance and a planet change. These checks use real game handlers with staged state and direct button signals. They do not measure browser gesture recognition or human timing.

[Eight checks passed](Checks.txt) in a private Godot 4.8 copy with isolated save data, original Kharos IV, Kinetix, seed 173, 192, Normal, two rivals. Reproduce with `python3 .umpire/game.py test FieldCommands CommandWheel Match Galaxy Squad Field Opening Arsenal`. See [K14](../K14/README.md) for the selector input checks. Live focus, multi-pointer handoff, field cancellation and hardware trials remain with integration.
