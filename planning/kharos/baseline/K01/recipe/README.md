# Replaying the K01 baseline

[Timing sheet](../K01.md) · [Native event log](../traces/Native-events.txt) · [Still frames](../stills/frame-index.json) · [Evidence inventory](../../Evidence.csv)

Use the checkout paired with Web pack `8ed8c78505eb`. The text files here are records of external probes. They are outside the game's project scenes and export. **Use an empty temporary HOME for every native run.** The recorder copies a checkpoint into the active profile and writes a save. Never aim it at a player's profile.

## Browser

Run from the checkout with the existing preview on 127.0.0.1 port 8078. `python3 .umpire/game.py preview` must report a match. If it differs, stop the comparison. The script starts its own disposable Chrome process. It leaves the existing match alone.

Copy [Chrome.cjs.txt](Chrome.cjs.txt) to a temporary directory as `Chrome.cjs`. Run `node "$tmp/Chrome.cjs" A 173 1440 60000` and repeat with identifiers B and C. Use `D 951060807 1920 60000` for the contrast case. It uses the checkout's existing Playwright installation. Compare the status screenshots, browser version and actual renderer before comparing numbers. The named JSON and images are written beside the copy. The archived copies carry a Chrome- prefix.

- `cold` and `warm` are elapsed document times to hidden loading status, in ms. `marks` contains inputs, `nt` contains Event Timing rows and `lag` contains long tasks. Use `start` and `end` to separate the warm window from seed reset.
- `dt` holds previous animation callback time and elapsed milliseconds. Sort the second value and take one-based rank ceil(p × count). The heap endpoints are bytes.
- For the crowded controls use `python3 .umpire/game.py battle`, then add `--fast`, then `--fast --storm`. These use isolated benchmark exports. Keep them separate from the live preview timings.

## Native

1. Make a scratch project with copies of project.godot, scenes, scripts, assets, data, autoload and tests. Set `g` to the Godot 4.8 binary and `p` to this scratch path. In the copy only, drop the .txt suffix from [Plan.gd](Plan.gd.txt), [Plan.tscn](Plan.tscn.txt), [Late.gd](Late.gd.txt) and [Stopped.gd](Stopped.gd.txt). Duplicate the scene as Late.tscn and Stopped.tscn, replacing its Plan.gd reference with the matching script each time. Run `HOME="$(mktemp -d)" "$g" --headless --path "$p" --import` to populate the copy's import cache.
2. Run `HOME="$(mktemp -d)" "$g" --headless --path "$p" res://Late.tscn` twice, keeping the home paths and console logs. The run chooses the original generated campaign, enables Full Auto and samples every 0.25 simulated seconds. Compare the final two checkpoint pairs by world payload, excluding only the battle save timestamp. Use [crowd](../saves/crowd.json) and [final](../saves/final.json) as controls. The scene uses the final checkpoint for the reel. The [173](../saves/173.json) and [951060807](../saves/951060807.json) opening saves are separate references. Plan starts afresh for haul and drill.
3. Set `saves` to the absolute path of this brief's saves directory. With a fresh `take=$(mktemp -d)` run `HOME="$take" CHECK="$saves" MODE=haul "$g" --path "$p" --resolution 1280x800 --audio-driver Dummy --fixed-fps 60 --disable-vsync --write-movie "$take/haul.avi" res://Plan.tscn`. Repeat in new directories for drill and end, changing the filename and MODE. Keep the viewport uncovered. No camera movement or input is needed.
4. Repeat all three modes without the movie flag or output filename, using Stopped.tscn. It stops playback after the final sample and waits 20 frames. These are the clean traces. The supplementary quiet traces use Plan with the initial AudioSynth.muted set to true and no movie. Do not mix in teardown frames.
5. The edit uses half-open source frame ranges haul [0,3900), drill [0,780), haul [3900,4050), end [0,594). Keep matching sound and discard recorder tails. The editorial strip is outside the viewport. The output is 5,424 frames, 90.4 seconds. The drill resets twice, so use source frame and branch together.

Each native samples.csv has a zero-based frame number, process start time and game step in microseconds, simulated seconds, node/object counts, memory bytes, visible and total draw counters, and the gameplay counters. Draw counters can refer to the prior render. Compute wall intervals by differencing adjacent start times. Exclude the initial 24 samples for percentile comparisons. Check units, credits, raw, standing, reserve and shots on equal frame numbers before comparing renderer overhead. Neither a fixed simulation step nor the encoded movie measures physical input latency.
