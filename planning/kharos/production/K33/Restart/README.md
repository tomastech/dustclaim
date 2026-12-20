# Kharos IV C6 · Changing worlds and coming home

**The terminal now keeps drawing and feeding audio through a change of seed.** A returning crew gets the same preparation for its first combat losses as a new crew. On a 320 px screen the top and bottom of the Practice buttons now operate the lesson without sending the rover away.

Web pack `c224857a42a335a8426a920b20275f60dba5307785001e09bf5915360e98b5cb` · [C5 comparison](../../K35/Web/README.md) · [Approved targets](../../K05.md) · [Human review](../../K36/README.md)

[Watch the 31-second browser replay](Continuity.mp4) · [Input log](Commands/Video.log) · [Capture driver](Replays/Continuity.cjs.txt). The uncut recording shows landfall, two confirmed restarts, saving and reloading, then a return to the command wheel. At 17 s the driver clicks the covered Load position and presses Escape. The status command still reports 951060807 before the deliberate restore to 173. This is a separate, silent capture at 1440 × 960 and 25 fps, recorded during headless checks. Use the independent traces for pacing and audio.

All desktop results here use Godot 4.8 Compatibility, Chrome 159.0.8154.108 and WebGL 2 on the local Apple M1 Max. Each browser trial uses isolated storage. The host was back at 60 Hz. The older 30 Hz traces remain separate. Times are milliseconds. Physical phones, thermal endurance and human trials are outstanding.

## The pause on Enter

The old terminal installed the new world in a single frame. Even the audio buffer ran dry. Switching to the existing [landfall screen](Commands/FirstDuring.png) lets the engine advance setup a little at a time. Input to the old field is suspended until that work finishes. A separate capture tapped the covered Save position and sent Escape during the second setup. It still returned to the [new seed](Commands/Second.png). The next load recovered [the saved seed](Commands/Restore.png), accepted status and scan, then returned to [field control](Commands/Field.png).

| Action | C5 longest interval | C5 missing audio | C6 longest interval in each run | C6 worst p95 / p99 | C6 missing audio |
|---|---:|---:|---|---:|---:|
| Confirm new 173 | 520.9 | 485 | 19.6 / 20.9 / 21.6 | 17.7 / 20.1 | 0 |
| Save, then confirm new 951060807 | 507.3 | 469 | 22.4 / 22.4 / 23.9 | 17.6 / 21.1 | 0 |
| Restore 173 across seeds | 510.4 | 472 | 20.3 / 20.1 / 22.7 | 17.6 / 20.8 | 0 |
| Load 173 again | 30.5 | 0 | 22.6 / 21.0 / 22.7 | 17.6 / 19.5 | 0 |

One C5 sequence and three C6 sequences, 1440 × 960, 3.85 s per action. Medians 16.6–16.7. Long tasks at the first three C5 commands lasted 508, 502 and 498. None in the twelve C6 windows. The worklet counts missing samples. It cannot certify what a listener heard. [C5](Commands/5a.log) · [C6 first](Commands/6-1.log) · [second](Commands/6-2.log) · [third](Commands/6-3.log).

Recompute from the raw arrays with `python3 Check.py.txt` in this directory. The old logger began its interval pairs at the **first** callback after Enter, leaving the freeze out of its max column. The check includes the interval from start to that callback on both builds. A separate screenshot run can stall the renderer for 250 ms and is excluded.

The first fix alone left a 68–70 ms restore task. In an instrumented copy, world validation took 60.3 ms of a 64.2 ms load. Rival construction planning searched the whole map during validation. On a different generated Kharos map, validation now runs the same terrain and clearance tests on saved sites first. The live planner builds the complete index behind the cover before rival work resumes. Controls include current saves, classic layouts and invalid sites. The active campaign keeps its original data if validation fails. A malformed checkpoint is a correctness test only. Its rollback time is unmeasured.

## First losses on returning to Kharos

Previously, if the career suggested another planet, the first visible Kharos explosion still paid for a graphics program during combat. C6 prepares those materials under the cover at first actual Kharos entry. This costs some extra time before command control. The effect, unit count and simulation stay intact.

| Entry | C5 time behind cover | C6 time behind cover | C5 frame after first loss | C6 frame after first loss | C6 maximum anywhere in the 150 intervals |
|---|---:|---:|---:|---:|---:|
| Ordinary opening | 946.4 | 996.3–997.0 | 17.7 | 16.5–16.9 | 17.7 |
| Galaxy selection | 1028.8 | 1267.3–1290.0 | 160.7 | 16.1–16.8 | 17.7 |
| Kharos checkpoint | 895.8 | 1272.4–1284.4 | 163.3 | 16.4–16.8 | 17.7 |

These are **staged**, separate copies. One C5 trial and three C6 trials per path. The probe seeds career history in empty storage. For Load, a separate browser first writes a normal save. Each run checks the suggested planet and the deployed planet. It triggers visible losses at frames 60 and 120, after a 24-frame warmup, with a fixed 1/60 s simulation step. All 12 sequences had exactly 42 flash frames, no exposed temporary panels or light at handover, and one survivor. C6 median 16.7, p95 16.8–17.5, p99 17.3–17.7. [C5](Arrival5.log) · [C6](Arrival6.log).

## An ordinary minute of play

These are three separate processes on the unmodified C6 export. Each starts a campaign, confirms seed 173 in the terminal, checks Pause and resumes Assisted play at 1×. The status screens confirm the seed. Capture stops before the 60-second interval measurements begin. There were 10,799 intervals across the three windows and no browser long task in any of them.

| Trace and status | Cold / reload | Median / p95 / p99 / max | Landfall / new / Pause key | JS heap, MiB |
|---|---:|---:|---:|---:|
| [A](C6a.json) · [173](C6a-status.png) | 4078 / 3169 | 16.7 / 17.3 / 17.6 / 20.4 | 40 / 32 / 32 | 41.5 → 54.4 |
| [B](C6b.json) · [173](C6b-status.png) | 4090 / 3130 | 16.7 / 17.4 / 17.6 / 20.6 | 40 / 32 / 24 | 41.4 → 54.5 |
| [C](C6c.json) · [173](C6c-status.png) | 4031 / 3076 | 16.7 / 17.4 / 17.6 / 20.9 | 40 / 40 / 48 | 41.5 → 54.5 |

This clears the [desktop opening budget](../../K05.md) on this host. Event durations measure feedback to the first paint. These commands can take longer to finish. **Cold start remains a separate cost.** The reloads show 2763–2842 ms of engine work and another 162–168 ms task before first interaction. Cold navigation to loader dismissal was about 4 s here, slower than the older [C4 runs](../README.md). These separate runs cannot attribute that difference to one change. JS heap samples cover one minute and omit graphics memory and the engine's full working set.

## Forty rovers

These six [staged Kharos firefights](Crowd.log) replay [the C5 encounters](../../K35/Web/README.md#comparable-loss-and-firefight-checks) on C6 after normal landfall. The storm exercises the weather layer and keeps the travel rules fixed. Each row gives the worst of three p95s and p99s, plus all three maximum intervals.

| Scene | Median | p95 / p99 | Longest interval per run | Peak shots / survivors |
|---|---:|---:|---:|---:|
| 1× at 54 m | 16.7 | 17.5 / 17.7 | 17.6 / 18.8 / 17.8 | 13 / 40 |
| 4× storm at 34 m | 16.6–16.7 | 17.6 / 21.9 | 27.3 / 29.6 / 27.0 | 19 / 33 |

The flash indices, survivor and peak shot counts matched the earlier trials in every run. The separate [classic combat benchmark](Battle.log) skips the normal landing. At 1×, 4× and 4× storm its longest intervals were still **213.4, 210.8 and 215.3 ms** respectively. That path remains a known outlier. Neither short fixture establishes endurance.

## The missed taps

Chrome emulation at 320 × 800 CSS, DPR 2, coarse pointer. Open Practice, tap the wheel, then cancel. The following three taps happen in order at the same screen positions. On C5 the first miss folds the lesson, so the next two taps land where Back and Skip would have been. This tests the consequences of one miss. On C6 all three controls respond. The narrow Practice targets now measure approximately 49.8 × 49.1 CSS px.

| Tap | C5 | C6 |
|---|---|---|
| Cost at 169, 70 | [Folds Build](Practice/C5-Top.png) | [Shows 780 CR and Back](Practice/C6-Top.png) |
| Back at 168, 117 | [Sends a Move order](Practice/C5-Bottom.png) | [Returns to Cost, rover Ready](Practice/C6-Bottom.png) |
| Skip at 221, 70 | [Unfolds the prompt](Practice/C5-Skip.png) | [Sundial appears](Practice/C6-Skip.png) |

## Input and audio checks

- **Keys.** Three fresh Practice runs opened the [selector](Controls/Focus1Dial.png) with backquote, highlighted [Move](Controls/Focus1Choice.png) with Right, and closed it with Escape. Shift + backquote opened the [two-column list](Controls/Focus1List.png). Escape [returned to the strip](Controls/Focus1Clear.png). Opening took 40 ms on each measured keydown and the first highlight took 16, 24 and 24 ms. [Timing rows](Keys6.jsonl) include nulls for events with no matching entry. [Replay](Replays/Focus.cjs.txt).
- **Pointer and emulated touch.** [Desktop](Controls/deskPick.png) · [phone](Controls/phonePick.png) · [landscape inset](Controls/SafeWide.png) · [foundation](Controls/SafeRefinery.png) · [Attack after drag](Controls/TouchAttackOrder.png). The browser checks covered eight viewport states, cold launch, both pinch release orders, cancellation, placement and desktop hover. K14's [large-type sheets](../../K14/README.md) are component studies. The live wheel still requests 1× text. A live 200% control and real device results remain unverified.
- **Sound during ordinary play.** In separate [browser checks](Guard6.log), 1× lost 5 ms in 22.44 s and 4× lost 11 ms in 22.91 s. There were no long tasks in these two windows. These are small residual losses outside the twelve reset windows. The [native graphics replay](prime6.log) also checked immediate rig replacement and a hidden lead unit during preparation.

## Verification

[All 84 project checks](SiteChecks.log) passed, including bad-site rollback, fresh and stale rival planning, captured guards, fog, offscreen industry, delivery and settlement. [Large-map Full Auto](Large.log) passed separately. [Local archive and preview](Archive.txt) identify the exact pack. Changes to the game affect Kharos setup, validation and the narrow Practice row. No model or texture changed. The automated test scenes stay outside the Web export. The planning directory now has a Godot import exclusion so the editor skips evidence images, films and CSVs.

The 200% component study still needs an end-to-end live path. No physical iPhone or Android, sustained thermal session, five independent reader responses or eight first-time players are recorded. Keep the optional selector, direct commands and K36 human decision open.

## Reproduce privately

Use a fresh disposable copy below `/private/tmp` with the project dependencies and a matching Godot installation. Keep the existing preview running. Copy the following drivers to one separate directory, removing the final `.txt` from each file. Run from the copy root.

1. Export Web to `build/web`. Run `python3 /path/to/Serve.py TimingReset.cjs trial1` with the [local server](Replays/Serve.py.txt) and [terminal driver](Replays/TimingReset.cjs.txt). Give each run a fresh name. Add `--capture` only for the separate input interruption check. Substitute [TapLesson.cjs](Replays/TapLesson.cjs.txt) for the narrow touch trial.
2. In a **second** fresh project copy, run [StageReturn.py](Replays/StageReturn.py.txt) with the absolute path to the [original stage script](../../K35/Web/Stage.py.txt) as its sole argument. Export Web, then run `python3 /path/to/Serve.py Series.cjs ordinary galaxy resume resume ordinary galaxy galaxy resume ordinary` using [Series.cjs](Replays/Series.cjs.txt). The stage modifies only the disposable copy. Never ship this probe.
3. For the sustained opening, use [the K01 driver with a longer settle](Replays/exact6.cjs.txt). Replace its port with the disposable server's port. Run Node with arguments `C6a 173 1440 60000`, then repeat with fresh names. A rebuild can take roughly a second. Escape now waits 3 s instead of 0.8 s so it lands on the terminal. Verify the seed in each status capture before interpreting the trace.
