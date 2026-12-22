# DUSTCLAIM

**[Play DUSTCLAIM](https://tomastech.github.io/dustclaim/)** · [Building DUSTCLAIM](https://tomas.tech/lab/dustclaim) · [0.1.0 pre-release](https://github.com/tomastech/dustclaim/releases/tag/v0.1.0) · [Field guide](FIELD-GUIDE.md) · [Controls](FIELD-GUIDE.md#your-first-six-minutes) · [Release notes](CHANGELOG.md)

![A Vanguard guards the basalt landing pad on Kharos IV. Its reload, health and field orders appear beside the minimap.](media/kharos.png)

Your crawler is carrying a full load of silica. A rival patrol is closing in. Do you send the Vanguard to cover the crossing or pull the crawler back and lose a delivery? The ore only counts when it reaches the refinery.

DUSTCLAIM is a 3D real-time strategy game built with Godot. Stake a claim on Kharos IV, explore the Frontier or start a skirmish against up to seven rivals. Build on basalt, scout deposits, trade with other crews and intercept their signals. Give individual orders or let AEGIS run the base while you lead a patrol.

## Play

**Web download.** Extract `Dustclaim-Web.zip`. In the extracted folder, run `python3 -m http.server 8000 --bind 127.0.0.1` and open [the game](http://127.0.0.1:8000/). Use a browser with WebGL 2 and WebAssembly. Opening the HTML file directly skips the server the game needs.

**Godot.** Import [project.godot](project.godot) in Godot 4.8 and press **F5**. No account, external model or game server is required for solo play.

**Your first delivery.** Choose **Campaign → Kharos IV → Practice**. Try a blocked site at headquarters, then place a pad and refinery on clear ground. Choose a crawler, select **Harvest** and pick a crystal. Follow the return trip and watch the hauled total change at the intake. Practice leaves career progress and the existing checkpoint alone.

## Command the field

| Action | Controls |
| --- | --- |
| Move the camera | WASD or arrows, Q and E to rotate, wheel to zoom |
| Select and follow | Click or drag over units, then press Space or select the large portrait |
| Issue an order | Right-click the field, or choose Move (V), Attack (C) or Patrol (J) and pick a target |
| Inspect the map | Tab or the minimap header. Select the logo to return home |
| Construct and produce | B opens Build. Foundry becomes Train when production is available. U opens Roster |
| Find trouble | Comma locates a hit. Period locates a breach |
| Manage AEGIS | I opens the panel. Zero pauses or resumes assistance |
| Pause the match or mute | P pauses the simulation. M toggles sound |
| Review the claim | 7 opens World. 8 opens the galaxy |

On touchscreens, tap an order and drag from the destination to set facing. Use two fingers to pan and pinch. On original Kharos IV, try the optional dial or press **Shift + backquote** for the large command list. Escape cancels a pending order.

![Construction prices and projected grid power beside a selected Vanguard](media/build.png)

The bottom deck follows your selection. Read health, cargo, reloads and active orders beside the portrait. The map traces the lead unit’s route and marks the reported victim under fire. The construction grid shows **power after placement**. Train shows time at the current power level. On Kharos IV, open **Queue** to reclaim credits from stalled orders if you lose the last foundry.

## Saves and local features

Browser progress stays in local browser storage. Keep the same browser profile and origin, including the port, to return to a checkpoint. Clearing site data removes those saves. The native game uses separate storage.

The [optional model integration and two-player relay](relay/README.md) run locally. GitHub Pages serves the solo game. It does not host either service.

## Build and verify

Use Python 3.10 or newer and the official Godot 4.8 stable editor with its matching Web export templates. Set `GODOT` to the editor executable if it is outside your PATH and the standard macOS app location.

```sh
python3 .umpire/game.py all
python3 .umpire/game.py web
python3 preview.py
```

Open the printed address. The automated checks use temporary profiles. The paired test needs loopback port 18743. For a smaller check, run `python3 .umpire/game.py test KharosHUD Arsenal History Sentry`.

For browser checks and release packages, use Node.js 24 and Google Chrome. The [release guide](RELEASE.md) covers clean builds, checksums and manual GitHub Pages deployment.

[Scene assembly](docs/Assembly.md) · [Terrain](scripts/world/TERRAIN.md) · [Models](scripts/world/MODELS.md) · [Trade routes](docs/Freight.md)

## Credits

DUSTCLAIM uses [Godot Engine](https://godotengine.org/license/) and includes its [copyright and third-party notices](licenses/Godot-COPYRIGHT.txt). [JetBrains Mono](assets/textures/JetBrainsMono-OFL.txt) and [Chakra Petch](assets/textures/ChakraPetch-OFL.txt) use the SIL Open Font License. These notices cover their respective components. No separate license is granted here for the original game code, art or music.
