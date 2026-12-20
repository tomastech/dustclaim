# Kharos IV C7 · Give an order without leaving the field

[Play locally](http://127.0.0.1:8078/) · [Watch the 16-second replay](Orders.mp4) · [C6 handoff](../../../K33/Restart/README.md) · [Human review](../../../K36/README.md)

**Web pack** `84bea8292aa14073125b8155e33df9505f8d7dd4f591c705369b5005be03dda8`. Original Kharos IV campaign and Practice. The [delivery check](Checks/ship.txt) covers the existing preview, the staged export and all 849 files in the local archive.

## Try it

Select a rover. The mint panel follows that selection. **Hold** and **Retask** move beside its portrait when nine commands would crowd a phone row. The brass group stays put. Open **Build** and inspect a refinery. The highlight follows the open tool and its tooltip clears the wheel. The top strip handles the match. The icon artwork and command deck height are unchanged.

Use **Shift + backquote** or hold the dial still for at least 300 ms and release. The list requests double-size text, fitting long labels to their cells. The ordinary dial, direct orders and pause remain available. **Locate** inside the list goes to the leading threat. A tap outside the open selector dismisses it. Tap the alert again to act.

| Same Vanguard and cooldown | C6 | C7 |
|---|---|---|
| 320 × 800 | [Before](320x800/C6.png) | [After](320x800/C7.png) |
| 390 × 844 | [Before](390x844/C6.png) | [After](390x844/C7.png) |
| 450 × 760 | [Before](450x760/C6.png) | [After](450x760/C7.png) |
| 768 × 1024 | [Before](768x1024/C6.png) | [After](768x1024/C7.png) |
| 1440 × 960 | [Before](1440x960/C6.png) | [After](1440x960/C7.png) |

Godot 4.8 Compatibility, Apple M1 Max, private profiles, seed 173, Kinetix, 192, Normal, two rivals. The native fixture holds the clock and stages a delivery, cooldown and attack. Motion is off. For 320 and 450 the OS pointer changed the zoom controls between runs. Both sides were recaptured with the [same touch flag](Checks/Matched.gd.txt). The middle 50% of width by 40% of height [matched exactly](Checks/Field.txt) at all five sizes. A separate [Ember Reach control](Checks/parity.txt) matched whole selection and Build frames at 390 × 844 and 1200 × 750 after restoring the old active rule on other planets.

## Recovery checks

- [Two patrol marks](390x844/Patrol.png) stay legible. [Five credits short](390x844/Shortage.png) shows what can be bought. [Damage in Build](320x800/BuildAlert.png) keeps Locate available.
- [Five paid orders](390x844/Production.png) → cancel the tail for 350 CR → [four pending](390x844/Queued.png) with the same first order → [temporary outage](390x844/Outage.png). Inspect [desktop production](1440x960/Production.png) and the [closed queue](1440x960/Queued.png). The closed badge cannot cancel an order.
- Compare [damage with an open list](320x800/AlertList.png), [landscape](Touch/AlertList.png) and [breach with cargo at risk](Touch/Breach.png). The selector reserves the live height of the warning. Native macOS rounded the 750 × 369 request to 750 × 370. [Browser touch](Touch/Large750.png) used 750 × 369 CSS pixels.

## Evidence and limits

[Chrome 159 replay](Orders.mp4) shows [AEGIS](Desktop/Advisor.png), [manual](Desktop/Manual.png), [assisted](Desktop/Assisted.png), [Build hover](Desktop/BuildHover.png), [the catalog](Desktop/Inspect.png), [large orders](Desktop/List.png) and [Move](Desktop/Issued.png). Original speed, 1200 × 750, silent, trimmed at the start. [Driver](Checks/Walk.cjs.txt) and [input log](Checks/take.txt). This random landing is separate from the seed 173 stills. Long presses also opened the list at [359](Touch/Large359.png), [360](Touch/Large360.png) and [390](Touch/Large390.png) CSS pixels.

Run `python3 .umpire/game.py all` and `python3 .umpire/game.py large` in the project. [84 checks](Checks/all.txt) and [Large](Checks/large.txt) passed during development. The final landscape and header adjustments received [13 focused checks](Checks/repeat.txt). One [earlier focused run](Checks/finalcheck.txt) reproduced the [intermittent Sentry shutdown warning](../../Web/README.md) after gameplay passed. [Three more isolated runs](Checks/Sentry.txt) were clean. Keep that finding open. Run `res://tests/KharosHUDTest.tscn -- --capture` with a fresh HOME at each [rendered size](Checks/ready.txt). This enables geometry and refund assertions skipped by headless play.

The final desktop hover guard was exercised in Chrome. Both [phone](Checks/livePhone.txt) and [safe-area](Checks/liveSafe.txt) checks passed against 8078. Run `node .umpire/browser.mjs` separately with `--phone`, `--safe`, `--hitches --1x` and `--hitches`. Two [staged pack traces](Checks/timing.txt) each measured 5 ms missing audio and no browser long tasks in about 22 seconds. These short desktop measurements cannot establish sustained mobile performance.

Phone results use emulation. Physical iPhone, Android, thermal load, OS text scaling, independent readers and new players remain unverified. K36 stays open for human review.
