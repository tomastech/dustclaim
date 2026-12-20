# K33 · Frame pacing and control checks

**[C8 measurements](../K35/HUD/C8/README.md#frame-pacing)** cover the 0.1.0 command deck on desktop. Keep the physical device rows open.

**[C6 measurements](Restart/README.md)** cover the terminal reset, cross-seed restore, returning crews, 60 Hz openings and narrow Practice controls. Keep the results below attributed to C4.

[C5 follow-up](../K35/Web/README.md) isolates the first-loss stall on the normal Kharos startup path. The paired traces run at a different refresh rate. Keep this C4 record as the 60 Hz reference.

**Kharos IV C4 · engineering measurements, review open.** Three controlled desktop openings meet the two interval thresholds. A separate 40-vehicle battle has a repeatable hitch despite good percentiles. The terminal's explicit world reset also still takes about half a second. Neither of those costs is in the opening percentiles.

[Approved targets](../K05.md) · [Baseline and camera settings](../../baseline/K01/K01.md#device-and-frame-sheet) · [Raw run log](C4perf.log) · [HUD retest](../K35/HUD/README.md)

## Opening on the playable export

Web pack SHA-256 `c11045065d31b6513bb9a2d39bc6d7fdeda6f1d81ac62b8179576f31c28947e5`. Local Mac, Apple M1 Max, headless Chrome 159.0.8154.108, ANGLE Metal, WebGL 2, DPR 1. Kinetix, 192, Normal, two independent rivals, Kharos IV, default Assisted, 1×, Motion On, opening camera. Read each seed from the linked in-game status screen. Trailing and leading stills lie outside each 60 s window. Each has 3,599 frame intervals at approximately 60 Hz. No frame above 33.4 ms and no ≥50 ms long task **during** these four windows. Unit counts were not instrumented here.

| Trace · seed | CSS size | Navigation cold / reload | Median / p95 / p99 / max | Landfall / P | Terminal reset event / task | JS heap MiB |
|---|---:|---:|---:|---:|---:|---:|
| [A](C4a.json) · [173](C4a-status.png) | 1440 × 960 | 3471 / 2612 | 16.7 / 18.3 / 18.6 / 20.7 | 48 / 24 | 520 / 508 | 41.4 → 50.9 |
| [B](C4b.json) · [173](C4b-status.png) | 1440 × 960 | 3454 / 2616 | 16.7 / 18.3 / 18.6 / 22.6 | 48 / 32 | 520 / 509 | 38.1 → 51.0 |
| [C](C4c.json) · [173](C4c-status.png) | 1440 × 960 | 3560 / 2680 | 16.7 / 18.1 / 18.5 / 18.8 | 40 / 40 | 520 / 500 | 44.0 → 50.9 |
| [D](C4d.json) · [951060807](C4d-status.png) | 1920 × 1080 | 3448 / 2579 | 16.7 / 18.3 / 18.6 / 21.2 | 40 / 24 | 512 / 507 | 39.8 → 57.2 |

All times in ms. Repeat with the unmodified [K01 driver](../../baseline/K01/recipe/Chrome.cjs.txt) copied to an empty folder as Chrome.cjs. From the project root run Node with that absolute script path followed by a fresh run name, seed, width and 60000. Use the single local preview on 8078. The driver uses a new browser context, reloads, lands and uses `new 1 <seed> confirm` **in that isolated context**. Do not reset a player's save. It then pauses, resumes, checks status and closes the terminal. Use nearest-rank percentiles of the second item of each dt pair. Navigation stops at loader dismissal. Landfall uses pointer-up and P uses the first matching keydown. Chrome Event Timing rounds durations to presentation. This is a proxy for response, not time to playability or physical latency.

K01's three opening p95s were 18.2, 18.0 and 18.1. C4 is within 0.3 ms of those individually and below 20 ms, though two runs exceed the earlier high of 18.2. The single contrast run went from 17.4 to 18.3. Repeated reset tasks were 498–510 ms in K01. Cold and warm cache state, system load, display refresh and thermal state were uncontrolled. JS snapshots omit most engine and GPU memory. They cannot establish a leak or long-session stability.

## Separate battle and sound checks

Run `python3 .umpire/game.py battle`, add `--fast`, then `--fast --storm`, three cycles. Each creates its own isolated, muted benchmark export of the same source. The classic fixed combat fixture bypasses normal landfall and its covered material preparation. 1200 × 750, 20 versus 20, camera (12, 19), yaw zero, 24 warm frames then 150 measured frames. The storm layer uses the same movement as the clear test. Treat these as short stress controls. Median frame was 16.7 ms in every run.

| Condition | Three p95s | Three p99s | Worst frame per run | Step p95 | World calls p95 | Peak shots / survivors |
|---|---|---|---|---|---:|---:|
| 1×, 54 m | 17.5, 18.0, 17.9 | 18.9, 18.7, 18.8 | **760.2, 197.4, 191.9** | 4.1 | 45 | 10 / 38 |
| 4×, 34 m | 18.1, 17.8, 18.1 | 21.3, 20.0, 20.3 | **183.2, 183.1, 183.1** | 6.1–6.2 | 46 | 16 / 34 |
| 4× storm, 34 m | 18.6, 18.6, 18.0 | 20.2, 20.3, 20.2 | **182.6, 183.2, 184.0** | 6.2 | 46 | 16 / 34 |

Browser worklet checks on ordinary generated landfalls used `node .umpire/browser.mjs --hitches --1x` then `--hitches`. At 1× the worklet reported **5 ms** of missing data in 22.44 s. At 4× it reported zero in 22.91 s. Neither logged a browser long task in that interval. Both are below the harness threshold of 50 ms. Neither establishes sustained battle audio, an exact seed, or subjective sound quality. The [earlier commissioning investigation](../Performance/README.md) used different generated maps.

## Access and focus

- **Keyboard.** On [Practice](Access/deskTitle.png), backquote opened the [dial](Access/Focus1Dial.png), Right highlighted [Move](Access/Focus1Choice.png), Escape cancelled, Shift + backquote opened the [list](Access/Focus1List.png), and Escape [returned to the field](Access/Focus1Clear.png). All three trials logged 40 ms on opening and 32 ms on Right. Some short events had no matching Event Timing entry. These remain blank. [Focus receipts](Access/Focus.jsonl) · [Driver](Access/Focus.cjs.txt). This separate run took screenshots between actions. It did not time recognition, a physical keypress, or a hot battle.
- **Pointer and emulated touch.** [Desktop dial](Access/deskPick.png) · [390 × 844 phone](Access/phonePick.png) · [portrait](Access/SafePortrait.png) · [rotated](Access/SafeWide.png) · [refinery](Access/SafeRefinery.png) · [attack drag](Access/TouchAttackOrder.png) · [checks](Access/Browser.txt). Run the browser script with `--phone`, then `--safe`, and the game runner with `sentry`. Both finger lift orders, touch cancellation, dynamic insets, pinch, armed orders and a simultaneous breach and attack passed these scripted cases. The last fixture uses a separate export.
- **Boundaries.** No physical iPhone, Android or tablet result, Safari run, thermals, enlarged text or assistive technology observation. The [320-wide teaching controls](../K29/README.md) measured about 47 × 45 CSS pixels on the narrow test, below the proposed 48 px minimum. Keep the 36/50 ms mobile targets provisional. [Motion Off and high contrast comparisons](../K32/README.md) still require independent readers.
- **If a device runs hot**, first measure a cap on distant decorative particles in a private comparison. Preserve active threats, receipts, aim, formation, motion settings and full offscreen simulation. No automatic detail reduction has been enabled by this assessment.
