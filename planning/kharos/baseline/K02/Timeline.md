# K02 · Walkthrough timeline

[Ranked decisions](K02.md) · [Blank trial sheet](Trial.md)

**Capture conditions** · Local Web preview on port 8078, served index.pck SHA-256 `8ed8c78505eb54d963c8a5af9010ace704f1334109cf854ca941a8edafb21e9e`. Headless Chrome 159.0.8154.108 on macOS, Playwright, Motion On, browser audio muted. Desktop 1200×750 CSS at DPR 1. Emulated phone 450×760 CSS at DPR 2. Annotated screens retain the CSS dimensions of the field. The frames on this page inherit these conditions.

**Replay** · In disposable storage only, choose original Campaign, Kharos IV, Kinetix, Standard 384×384 m, two rivals, Normal, Independent, Standard AEGIS. Land, press T, run `new 1 173 confirm`, then `status`, Escape and P. The command discards the temporary match. [Desktop status](t173.png) and [compact status](term.png) confirm Kinetix and seed. Both standings show East and West and the 8,100 pool. The [terminal restart](../../../../scripts/terminal/CommandParser.gd#L241) carries the chosen settings. Separate clean desktop profiles per seed. The isolated phone context ran a short random opening first, then restarted through the terminal. No checkpoint restored. Keyboard used for fixture setup on phone, touch only for the measured path.

**Camera** · Default landfall throughout, no pan or zoom. [Reset](../../../../scripts/world/RelayField.gd#L370) uses home plus (5.8, −2.0) at spawn, yaw 0.37 radians, zoom 34. [Projection](../../../../scripts/world/RelayField.gd#L702) uses −42° pitch and orthographic size 34 desktop or about 70.06 portrait. These are source defaults, without browser transform telemetry. World is a separate chart.

**Clock** · All table times are wall seconds relative to the first Build input in each profile. Input timestamps precede dispatch. Image timestamps mark the screenshot request. They include scripted waits, pauses and operator inspection. They describe the sequence, with no estimate of reaction time or input latency. Coordinates are CSS pixels from top left. The in-game forecast gives an independent check on elapsed simulation. No human first-action time, forgotten intent, perception or error rate was measured.

## D · Manual, desktop, seed 173

| Wall s | Event | Readback |
| --- | --- | --- |
| −0.23 → 0.00 | Match paused at 1×. Suspend AEGIS with 0. Press B. | Vanguard selected. First task action opens Build. |
| 0.42 → 0.89 | Click Refinery (465,603), attempt HQ (470,340) at 0.65. | [Occupied-site reason visible](desktop.png), 2,000 CR. |
| 1.09 → 1.78 | Move to (292,249), Escape at 1.54. | Decay warning, then Vanguard Ready. No debit or armed preview. |
| 17.89 → 19.06 | Reopen Build, pick Refinery, inspect [suggested site](recommended.png), commit (316,284) at 18.83. | First paid action. 1,400 CR, 20 s build, incomplete foundation and FIX 120. Selection switched to refinery. |
| 19.26 → 26.15 | Cycle speed twice, P at 19.72, P at 25.91. | [Online](wsite.png), 4× paused. Power +10 MW, 881/1600 HP, FIX 135. Forecast now 50 s, down from 74. |
| 26.35 → 27.01 | Click crawler portrait (1156,628), seam (722,266) at 26.78. | Ready → Seek. First haul order 0.43 s after pick in this script. |
| 27.22 → 34.58 | Resume, inspect Mine 84% at 32.45. Pause at 34.35. | [Unloading 100%](wreturn.png), still 1,400 CR, RAW 0. |
| 34.79 → 37.46 | Resume, pause at 37.22. | [Ready 0%](receipt.png), 1,700 CR. Pact 76 s, storm in 11 s. |
| 37.64 → 38.11 | 7 then Standings (941,134). | [100 hauled, 100 share](wledger.png), East and West 144 each. 7,646 of 8,100 remain. Live race only. |
| 44.77 → 46.31 | Return with 7. Try C on crawler, pick Vanguard (577,474), C then Escape. | “Select a fighter to attack.” The next C armed Attack. Escape restored Ready. |
| 46.50 → 46.97 | C, then ground (809,323). | [Attack Move](commit.png). One intended ground order, no hostile contact. |

Three selection changes after the opening Vanguard. Two Build visits and one World visit with one tab switch. Two deliberate refusals, one placement cancellation and one aim cancellation. No unexpected charge or wrong actor visible in these samples. No memory of a preview can be inferred from automation.

## N · Assisted, compact, seed 173

| Wall s | Event | Readback |
| --- | --- | --- |
| 0.00 → 0.58 | With match paused at 1×, tap Build (289,654), Refinery (168,489). | [Preview](np.png), 600 CR. Vanguard was selected. |
| 0.67 → 1.92 | Tap HQ (140,369). | [After 1.25 s](nb.png) the two PNG files match, SHA-256 `d437d48560de8f5b8e1b4d44cd368e95be4a3a9f3d889caf637093ca7c90f4b1`. No intervening frames sampled. |
| 2.00 → 2.25 | Tap Cancel (180,711). | [Reason visible](touch.png), Vanguard Ready and 2,000 CR. |
| 2.34 → 14.40 | Resume, tap speed twice, pause at 13.59. Tap World and Standings. | AEGIS has built a refinery, turret work underway. 310 CR and +160 MW. [Zero hauled, rivals 96 each](nl.png). |
| 18.23 → 23.35 | Field, resume at 18.48, pause at 22.53, World → Standings again. | 640 CR, storm in 15 s, pact 80 s. [100 hauled, 100 share](nl2.png), rivals 144 each. |

One Build visit, two World visits and two Standings taps. One deliberately blocked attempt, one cancellation. No manual unit change or seam order. Automated work credited the load. The runs use different builds of the base and pause intervals. Do not compare their completion times as a measure of control efficiency.

## Checks and boundaries

- **Second seed** · [951060807 verified](t951.png) on original Kharos. Same desktop inputs through cancellation. [Blocked](xb.png) at +0.88 s, [restored](xc.png) at +1.75 s, 2,000 CR. No second delivery test.
- **Exploratory openings** · Before pinning seeds, desktop roll 106416158 showed 58 RAW and 1,526 CR with 100 share. Clicking SETTLEMENT did not open the table. 7 → Standings did. A deliberate seam click with the Spectre yielded “Assign a crawler.” On compact roll 121125301 the blocked-site reason also appeared after Cancel. These checks are outside the paired run.
- **Threat reference** · Sampled the existing [native staged clip](../../../../build/Dustclaim-Locate.mp4) every 0.5 s, 1280×800 at 60 fps. At 0–2 s, Under Fire and Build are open with Vanguard selected at 4×. By 2.5 s the camera shows the crawler, with tray and original actor retained. At 3.5 s Crawler is selected and the tray closed. By 4.5 s the crawler is moving away. The [simultaneous warning](../../../../build/Sentry-alerts.png) and [located view](../../../../build/Sentry-crawler.png) show that the other incident remains available. These are prior staged references with no verified Web build match. Their timings do not measure a person choosing Locate.
- **Open** · No live browser alert during an armed build, actual retaliation, defensive recovery, settlement screen, Motion Off or sound evaluation. No physical phone, Safari, Android, safe-area rotation, large text, tablet or keyboard-only journey. No causal claim about the viewport or a newcomer. Review these gaps with the interaction designer.
