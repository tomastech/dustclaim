# DUSTCLAIM 0.1.0 · Kharos IV C8

**Can I tell which unit I control, give an order, and recover from an interruption without spending by mistake?** Select the Vanguard. Watch the reload end. Press C to aim, then Esc. Select another unit by its portrait. Open Build and read the projected MW before pinning a site.

[Orders replay](Orders.mp4) · [Browser sizes](Browser/) · [Recognition trial](Readers/Glance.html) · [Observer notes](Trials.md) · [Human decision](../../../K36/README.md)

## Candidate

- Web pack SHA-256 `db3f8c2faf2f546be16277e0712532aa344f981686899b702bbe5028d51e027c`. The [checksums](Checks/SHA256SUMS) bind the two downloads. The private evidence, observer fixtures and validation records stay outside both ZIPs.
- Public Git tree `f340776270c7566a73aef06ea3d3b0f6d1bdf8f1`. [Archive check](Checks/verified-bundles.log) covers every source blob, internal link, Web file and Godot pack entry. The 277 pack entries contain assets, autoloads, data, scenes, scripts, project settings and imported resources.
- [Chrome and package checks](Checks/Package.txt) loaded the unpacked Web archive on the loopback host at `/dustclaim/` with WebAssembly served as `application/wasm`. Landing, pause, construction and cancellation passed without an external service. Both workflows passed actionlint 1.7.12. Hosted CI and live Pages still need a public destination and a manual deployment.

## At command distance

Native Godot 4.8 Compatibility, Kinetix, original Kharos IV campaign, seed 173, 192, Normal, two rivals. Open matching images at their original dimensions. The camera, selected unit, 1.1 s cooldown and motion setting match. The [C7 reference](../C7/README.md) already separated orders from production. C8 puts reload time and segmented health next to the rover, labels hotkeys on the keys themselves, gives Train and Build distinct active states, and puts the current route on the map.

| Canvas | C7 | C8 | C8 recovery |
|---|---|---|---|
| 1200 × 750 | [Vanguard](Desktop/C7.png) | [Vanguard](Desktop/Selection.png) | [Queue](Desktop/Refund.png) |
| 390 × 844 | [Vanguard](Phone/C7.png) | [Vanguard](Phone/Selection.png) | [Queue](Phone/Refund.png) |
| 320 × 800 | — | [Vanguard](320x800/Selection.png) | [Queue](320x800/Refund.png) |
| 450 × 760 | — | [Vanguard](450x760/Selection.png) | [Queue](450x760/Refund.png) |
| 750 × 370 | — | [Vanguard](750x370/Selection.png) | [Queue](750x370/Refund.png) |
| 768 × 1024 | — | [Vanguard](768x1024/Selection.png) | [Queue](768x1024/Refund.png) |
| 1440 × 960 | — | [Vanguard](1440x960/Selection.png) | [Queue](1440x960/Refund.png) |

## Interrupted orders

| What could go wrong | What to check on C8 |
|---|---|
| A closed Train menu traps credits after losing the last foundry. | [Outage](Phone/Outage.png) still offers Queue. [Refund](Phone/Refund.png) returns 350 CR for only the tapped rover and keeps the original head order. Purchases stay disabled. |
| A lone outpost capture has no Locate target. | [Losing post](Phone/Outpost.png) gets a full target. [Next](Phone/NextThreat.png) selects the scout. Releasing on a changed target leaves the camera still. |
| Closing Train changes whether the post is visible during the same draw. | [Transition](Desktop/ClosedQueue.png) uses one target for the card, counter and minimap. [Next frame](Desktop/VisiblePost.png) drops the warning. The old implementation indexed element zero of an empty report list. |
| A pin sits behind the chart or deck. | Open the chart between press and release. Place stays disabled while covered. The pin and credits survive. A second press on a visible legal site is required. |
| A turret implies coverage during a power shortage. | With −5 MW the ring and guard stay offline. The same predicate controls firing, the selection panel and coverage on every world. A powered turret comes online at +145 MW unless signals disable it. |
| A wide crystal sends a worker past the visible ore. | On Nacre and Vesper Rift the projected center prism now uses the same facet test as Kharos. [Before](Checks/pickbefore.log) missed 17 of 11,303 interior samples. [After](Checks/pickfacets.log) missed zero, with no false pick on the former tip. [Fixture](Checks/PickInterior.gd.txt) uses 18, 36 and 68 m, four bearings and 900, 450, 25 and 0 ore remaining. The optional replacement model was absent. |

## Checks

The clean source run passed [84 native checks](Checks/verified-suite.log), including both relay roles. The [seven-rival simulation](Checks/verified-large.log) and [eight successive charters](Checks/verified-voyage.log) passed. The final change after the native run only refreshed the browser test's order stripe and fleet positions. The shipped game files match the tested Web files byte for byte.

[Seven rendered layouts](Checks/Layouts.txt) · [Motion and fleet](Checks/rc-motion3.log) · [AEGIS](Checks/rc-aegis2.log) · [Phone](Checks/rc-phone.log) · [Cutouts and rotation](Checks/rc-safe.log) · [Frontier](Checks/rc-field.log) · [World chart](Checks/rc-planet.log) · [Signals](Checks/rc-signals.log) · [Paused ground and fog](Checks/rc-still.log)

Two stale test positions originally missed the amber order stripe and clicked the dial instead of the rover portrait. The updated Chrome checks verify the active stripe appears and disappears, Shift-select combines the two rovers and saboteur, and the result matches Army. AEGIS takeover, reload and overrides passed. The no-motion check compares frozen scenes before turning motion back on.

Chrome also completed a [settlement, transfer, flight-log reload and dead-drop pickup](Checks/rc-flight.log). Separate runs covered [Galaxy and Vesper Rift](Checks/rc-galaxy.log), [Full Auto and intercept approval](Checks/rc-pilot.log), [a compact Heart order](Checks/rc-stars.log), [Frontier radio decisions](Checks/rc-frontier.log) and [Siege Locate and Claim](Checks/rc-siege.log).

## Browser input and restores

[Chrome](Checks/Browser.txt) confirmed CSS viewport, canvas and PNG dimensions at DPR 1. In a paused field, opening Build changed the lower 40% of each image. After Esc, zero pixels in that region differed by more than 72 summed RGB levels. These checks cover keyboard navigation in a desktop browser at responsive widths.

| CSS viewport | Orders | Build |
|---|---|---|
| 320 × 800 | [Orders](Browser/320x800-Orders.png) | [Build](Browser/320x800-Build.png) |
| 768 × 1024 | [Orders](Browser/768x1024-Orders.png) | [Build](Browser/768x1024-Build.png) |
| 1440 × 960 | [Orders](Browser/1440x960-Orders.png) | [Build](Browser/1440x960-Build.png) |
| 1920 × 1080 | [Orders](Browser/1920x1080-Orders.png) | [Build](Browser/1920x1080-Build.png) |

On the [320 × 800 touch emulation](Checks/narrow.log) at DPR 2, cancelling the [dial](Access/Dial.png) returned to [instructions](Access/Cost.png). The high and low taps swapped [Cost](Access/Top.png) and [Back](Access/Bottom.png), and [Skip](Access/Skip.png) closed the lesson. The [large list](Checks/Orders.txt) opened at [359](Access/Large359.png), [360](Access/Large360.png), [390](Access/Large390.png) and [750](Access/Large750.png) CSS pixels. The isolated [Sentry](Checks/rc-sentry.log) export exercised a tap, comma, breach and retained orders while Build was open.

[Two seed changes and two restores](Checks/reset.log) each recorded 231 intervals without a long task or worklet gap in their measured windows. The longest interval was 31.1 ms. The [separate staged loss check](Checks/restore.log) recorded 18.6, 18.5 and 17.3 ms peak intervals in one ordinary, galaxy and resume trial respectively. Two visible losses fired in each. See the [disposable fixture instructions](../../../K33/Restart/README.md) for reproduction.

## Outcomes and known limits

The [24-row comparison](Outcomes.csv) combines both seeds, two routes, three control modes and two pressure settings. Every [150-second opening](Outcomes/Matrix.log) and every settlement in [run 1](Outcomes/Follow0.log), [2](Outcomes/Follow1.log), [3](Outcomes/Follow2.log) and [4](Outcomes/Follow3.log) matched the [C4 records](../../Replay/). Each opening reconciled to zero unexplained player credits. Combined shares matched delivered ore at both checkpoints. In calm conditions the crossing paid at 35 s and the shelf at 42.8 or 43.9 s.

The pressure fixture restricts expansion. All 24 runs finished third and 14 made no further delivery after 150 s. In the [six ordinary controls](Outcomes/Live.log), Full Auto won on both seeds with 3,912 and 3,367 delivered. Assisted placed first on 173 and third on 951060807. These are scripted outcomes. Only independent trials can establish whether players understand the tradeoff.

All [eight deadline cases](Outcomes/Race.log) had empty reload and subsequent difference records. [Natural fighting](Outcomes/Organic.log) retained the same combat and economic results with an inactive timer difference. In eight blind planning tests no unseen plant was listed or targeted exactly. [Synthetic and legacy saves](Outcomes/Save.log) still have six later differences across the two injected combat, two alternate-planet and two legacy cases. An old save missing the dock fields can delay its receipt by 0.9 s. Delivery totals and shares agreed in these observations. Keep the timing and synthetic combat differences open for systems review.

[K31 reproduction](../../../K31/README.md#reproduce-from-a-disposable-c2-source-copy) used the source ZIP and the existing [K35 constructor update](../../README.md#where-the-opening-wins-or-fails) in the private probe. [Branch](Outcomes/Branch.log) · [Audit](Outcomes/Audit.log) · [Reconciliation](Checks/economy.log).

## Frame pacing

Apple M1 Max, Chrome 159.0.8154.108 with ANGLE Metal and WebGL 2. Three fresh 1440 × 960 Chrome processes used the [longer-settle driver](../../../K33/Restart/Replays/exact6.cjs.txt) for one minute each. The 173 status text matched in all three captures. No video ran during sampling. Each row has 3,599 frame intervals, zero over 33.4 ms and zero long tasks during the measured minute.

| Run | Cold / reload ms | Median / p95 / p99 / maximum ms | Land / reset / pause ms |
|---|---|---|---|
| [A](Checks/open1.json) · [status](Checks/open1-status.png) | 3922 / 2986 | 16.7 / 18.1 / 18.5 / 21.1 | 40 / 24 / 32 |
| [B](Checks/open2.json) · [status](Checks/open2-status.png) | 3936 / 2945 | 16.7 / 17.8 / 18.4 / 22.4 | 40 / 24 / 32 |
| [C](Checks/open3.json) · [status](Checks/open3-status.png) | 3880 / 2935 | 16.7 / 18.3 / 18.6 / 23.3 | 48 / 24 / 16 |

All three openings meet the [K05 desktop budgets](../../../K05.md). The p95s are higher than [C6](../../../K33/Restart/README.md#an-ordinary-minute-of-play), and C exceeds the earlier K01 high of 18.2 ms by 0.1 ms. The input columns time feedback through the next paint. The reported cold times measure loader dismissal.

| Separate 40-rover condition | Three p95s in ms | Highest p99 in ms | Worst interval in ms |
|---|---|---|---|
| After Kharos landing, 1× at 54 m | 16.8, 18.5, 18.3 | 18.6 | 18.7 |
| After Kharos landing, 4× at 34 m | 18.2, 18.4, 17.7 | 20.3 | 27.9 |
| After Kharos landing, 4× storm | 18.2, 17.9, 16.8 | 20.7 | 27.9 |
| Classic fixture, 1× at 54 m | 17.9, 16.8, 16.8 | 20.3 | 198.2 |
| Classic fixture, 4× at 34 m | 17.3, 18.5, 17.6 | 22.8 | 199.1 |
| Classic fixture, 4× storm | 18.0, 18.3, 17.2 | 22.9 | 195.6 |

[Staged landfalls](Checks/Crowd.log) use the existing [Kharos probe](../../Web/Stage.py.txt) in a disposable copy with [this driver](Checks/Crowd.cjs). [Classic](Checks/Classic.log) uses the project battle command and skips normal landing. Each run discards 24 frames and measures 150. The scenes have different ground, survivor counts and lighting. The isolated 192–199 ms slow frame remains a risk in the classic fixture. Keep it separate from the Kharos readings.

[Audio and timing summary](Checks/Stats.txt) records 5 ms of missing worklet data in 22.44 s at 1× and 13 ms in 22.95 s at 4×, with no browser long task in either measurement. These are desktop observations. Physical-device heat, OS scaling, assistive technology and listening tests remain open.
