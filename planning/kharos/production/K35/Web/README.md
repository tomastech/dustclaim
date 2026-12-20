# Kharos IV · First losses in Chrome

[C6 handoff and retest](../../K33/Restart/README.md) includes Galaxy selection, checkpoint recovery and new measurements at 60 Hz. The evidence below describes C5.

[Live local check](Live.txt) · The same cold-launch, late callback, rotation, placement and attack sequence passed on the active preview on 8078. The local ZIP matched 849 files after that run.

**C5 web pack** `dac0500b592ec0dc3d80fc5e81b2f6e1a25a55ee8cae25e55a554002daf23d7c` · [Archive receipt](Archive.txt) · [C4 outcomes](../README.md) · [K33 measurements](../../K33/README.md) · [Open review](../../K36/README.md)

## Why the first explosion stalled

The [classic battle](../../K33/README.md#separate-battle-and-sound-checks) skips landfall. It exposed a bad worst frame even when its percentiles looked fine. We reproduced a stall on Kharos IV through the real setup screen, then changed one thing at a time in disposable copies. At roughly 60 Hz the worst frames of [two test runs](lightA.log) were 416.6 and 155.8 ms. Suppressing the light in the test copy brought those to 18.4 and 18.2 ms. Preparing the light alone still left 58.9 and 59.4 ms. Preparing both the light and affected surfaces gave [18.5, 18.6 and 18.5 ms](lightD.log). Those last three were experiments before integration.

C5 draws the lit and ordinary materials under the opaque setup art on the default Kharos web start. This shifts work to setup. The light, fragments and impact effects are still drawn in play. The renderer checks whether its temporary coupler survived an immediate change of rover before releasing it. No battle, harvesting, AI, fog or offscreen simulation steps were removed. The changes to renderer startup and its test are in [RelayField](../../../../../scripts/world/RelayField.gd), [UnitRenderer](../../../../../scripts/world/UnitRenderer.gd) and [the contact test](../../../../../tests/KharosStrikeTest.gd).

A separate load error happened twice while collecting the [first three browser traces](Launch.log). The final progress callback could try to write the percentage after the loader had removed its elements. Calling the callback directly after removal reproduced the same exception in both the template and its export. The [landing page](../../../../../assets/web/landing.html) now ignores callbacks after removal. The [browser check](../../../../../.umpire/browser.mjs) repeats that late callback on the real page during a cold launch. The game pack is identical across the loader correction.

## Comparable loss and firefight checks

An isolated staging script on each revision made the ordinary main scene play the same short sequence after landfall. **The host changed cadence.** These paired runs were around 30 Hz on the desktop after display sleep. Compare the first-loss outlier within this set. These measurements cannot establish the [60 Hz requirement](../../K05.md).

| Sequence | C4 max | C5 p95 | C5 p99 | C5 max | Flash frames · peak shots · survivors |
|---|---:|---|---|---|---|
| Two visible losses | **169.5** | 33.8 / 34.2 / 33.9 | 34.4 / 34.3 / 34.0 | **34.4 / 34.4 / 34.1** | 42 · 0 · 1 |
| 40 rovers, 1× at 54 m | 34.4 | 34.2 / 33.9 / 33.9 | 34.3 / 34.3 / 34.0 | 34.4 / 34.4 / 34.0 | 0 · 13 · 40 |
| 40 rovers, 4× storm at 34 m | **166.2** | 34.2 / 33.5 / 33.8 | 34.4 / 33.7 / 34.1 | **34.4 / 33.9 / 34.3** | 49 · 19 · 33 |

All medians were 33.3 ms. In C4, the frame following the first flash took 169.5 ms in the two-loss test and 166.2 ms in the storm. All nine C5 runs reproduced their respective flash indices, survivor counts and peak shot counts. No C5 frame in these samples exceeded 34.4 ms. This result rules out the large repeated outlier for the measured path. It leaves the desktop frame budget open.

On the same Apple M1 Max, use a separate source copy of each revision. Put [Stage.py](Stage.py.txt) and [Field.cjs](Field.cjs.txt) outside the copy under their executable names. From the copy root run the stage script once, export the Web preset to build/web, then run Node with the field script and `ordinary crowd crowd-fast-storm`. The driver uses its own files via browser request interception. The local preview stays unchanged. Use Chrome with a fresh profile at 1440 × 960 per case. Confirm the logs start with the actual Kharos flag set to true.

- **Two losses.** Seed 173, standard landing with AEGIS suspended. Trigger a visible loss at steps 60 and 120. Measure frame intervals including those immediately after both losses.
- **Firefight.** Enable conflict in the disposable run. Use the existing 20 versus 20 rover placement near (41, 42), yaw 0, with fixed steps of 1/30 s at 1× and 1/60 s at 4×. The latter includes the storm graphic without changing travel. Combat determines casualties. The 1× control has shots but no kills in the sample.
- Each sample discards 24 frames, then measures 150. A LIGHT row gives case, Kharos flag, maximum interval, frames over 33 ms with preceding step time, indices of lit frames, survivors, peak shots, median, p95 and p99. All times are in ms. [C4](field4.log) · [C5](field5.log). These are staged measurements. The original classic benchmark can still encounter unprepared materials because it starts in a separate scene.

## Live engine without the staging script

[Chrome recipe](../../../baseline/K01/recipe/Chrome.cjs.txt) · [First run log](Launch.log) · [Corrected shell and checks](Guard5.log)

The same 1440 × 960 Chrome 159.0.8154.108 and ANGLE Metal renderer ran four fresh profiles. Each opened the menu, reloaded, made landfall, set the seed through the terminal in that disposable profile, checked the field status, then measured 60 seconds of Assisted play. Links on seeds open the status capture. The durations below are in ms. The two event measurements use Chrome's rounded presentation estimate. Heap snapshots are only the JavaScript heap in MiB.

| Trace · seed | Cold / reload | Median / p95 / p99 / max | Landfall / P | Terminal reset event / task | Heap |
|---|---:|---|---:|---:|---:|
| [A](C5a.json) · [173](C5a-status.png) | 3753 / 2853 | 33.3 / 34.0 / 34.3 / 35.6 | 40 / 56 | 544 / 514 | 72.7 → 54.0 |
| [B](C5b.json) · [173](C5b-status.png) | 3742 / 2878 | 33.3 / 34.2 / 34.3 / 43.1 | 40 / 64 | 512 / 510 | 72.7 → 54.0 |
| [C](C5c.json) · [173](C5c-status.png) | 3738 / 2841 | 33.3 / 34.1 / 34.3 / 35.6 | 40 / 40 | 504 / 492 | 72.8 → 54.0 |
| [D, corrected shell](C5d.json) · [173](C5d-status.png) | 3746 / 2940 | 33.3 / 34.1 / 34.4 / 36.7 | 40 / 56 | 520 / 519 | 72.7 → 53.9 |

There were 1,800, 1,800, 1,799 and 1,799 intervals. None of the four windows had a browser long task over 50 ms. The times to loader dismissal include engine startup, which still shows a long task of 2.55–2.65 s on reload. These are separate from the 40 ms initial response to the Landfall click. No physical input latency or memory stability claim follows from these numbers.

A–C used the original shell. B and C recorded the late callback. After the third trace the worklet runner refused to start because its preview check pointed at the existing C4 service instead of the temporary C5 service. No result from that attempt counts. The rerun used the same port for the isolated preview check and browser, with the corrected HTML shell (SHA-256 `790b3d92d2f456b510651ef855b10b4b810d032e162a9083e360ac62a017befd`). All other web files matched the preceding export byte for byte.

The 30 Hz measurements exceed the desktop thresholds. Keep the [C4 60 Hz runs](../../K33/README.md#opening-on-the-playable-export) separate. The cold and reload times here are longer. Display cadence and system load differed, so the cost of the new preparation cannot be isolated from this pair. The terminal's explicit `new 1 173 confirm` reset is a separate, repeated main-thread stall before each timed window. Keep the eventual command output and the rebuilt routes synchronized when pacing it.

## Controls and audio

[After 60 seconds](C5d-end.png) · [Practice on desktop](deskPick.png) · [Emulated phone](phonePick.png) · [Placement after rotation](SafeReturn.png) · [Landscape](SafeWide.png) · [Attack command](TouchAttackOrder.png) · [Key timing](Keys5.jsonl)

The separate Web Audio worklet runs on generated landfalls reported **11 ms** of missing data in 22.44 s at 1× and **0 ms** in 22.95 s at 4×. Neither logged a browser long task in that interval. Both passed the 50 ms harness threshold. This leaves a small measurable shortfall at 1×. It does not test the sound mix in the staged storm.

The [keyboard sequence](../../K33/Access/Focus.cjs.txt) showed the wheel on all three launches at 56 ms each. Right recorded 32 ms, no sample, then 24 ms. Shift + backquote recorded 32 ms, no sample, then 32 ms. Run two still reached [Move](Focus2Choice.png) and the [list](Focus2List.png). Missing telemetry contributes no score. The safe-area and phone checks passed in Chrome emulation across rotation, pinch, cancellation, placement and combat orders. Both the direct strip and wheel remained available at 0.20× focus speed. The screenshots also show how much of the battlefield the wheel covers on a narrow phone. It stays optional.

## Regression evidence and limits

- **While starting.** [Press Enter](instant-Enter.png) or [click Landfall](instant-click.png) immediately on loader dismissal. Both reached a pausable field [without a console error](instant.log). The [browser driver](Instant.cjs.txt) checks the first opportunity after loader dismissal. The [native check](prime5.log) forces replacement during preparation and then exercises hit effects at both speeds, including Motion Off, air targets and fog.
- **Returning crews.** The independent source review confirmed the coupler guard. It also found that preparation depends on which planet setup suggests at boot. Selecting Kharos later or resuming a Kharos save from another suggested planet can miss this warm-up. Retest both from an existing career and inspect the first uncovered frame for stray sample geometry. The two early-input captures show the settled field only.
- **Regression suite.** [The first run](FirstAttempt.txt) failed on Sentry teardown after its gameplay assertions passed. Godot reported seven leaked instances and three resources in use. [Three isolated verbose repeats](Repeat.txt) and the [complete rerun](Checks.txt) were clean on unchanged code. All 84 checks and the separate Large run passed on that rerun. Keep the intermittent teardown finding open if it recurs.
- **Film audit.** C5 reproduced one delivery of 100 at 64.9 s and the same 4× settlement as C4. The display slept during the two capture attempts. Godot reported just 1,832 and 805 rendered frames for files containing 2,120 and 3,715. Both images froze before the end. [Counts and simulation results](FilmAudit.txt). Both takes were excluded. The [manual return](../Return.mp4) and [4× settlement](../Auto.mp4) are the verified **C4 native films**. Do not count them as a C5 web recording.
- **Review status.** Repeat on an active 60 Hz display, measure sustained play and recheck the separate terminal reset. The narrow Practice targets at 320 CSS px still need work. Physical iPhone and Android, thermal load, enlarged text, five independent readers and eight fresh players are unverified. Keep K33 and final acceptance open. The [study](../../K34/README.md) contains blank records only.
