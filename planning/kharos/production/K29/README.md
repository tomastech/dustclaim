# K29 · First haul, first warning

[Play the 29.63 s field run](Practice.mp4) · [Player trial sheet](Trials.md) · [Route test](../../../../tests/KharosLessonTest.gd) · [Isolation test](../../../../tests/KharosPracticeTest.gd)

The player can earn 100 Share, then choose whether to face a scout. A direct Move out of its 10 m reach saves the crawler. Staying put demonstrates one actual hit and full recovery of that hit. Neither choice changes the player's career or their campaign checkpoint.

## Try it

1. Pick **Practice** on the original Kharos IV landing screen. AEGIS starts suspended. The match clock runs. Open the orders wheel with backquote and cancel with Esc, or tap the wheel and its center. Shift + backquote opens the list. Use the arrow keys and Enter to choose Build, or press B directly.
2. **Cost** shows the optional pad and refinery example. It spends nothing. In Build place the 180 CR pad beside HQ, then place the 600 CR refinery on it. The recorded site is one tile left and four down from HQ in grid coordinates, at (136, −18). On touch, pin each site then confirm Place. The bare refinery also works and starts with less integrity.
3. When the refinery opens, choose **Crawler**, then **Harvest**. The first automatic trip in this setup visits the seam at (132, −38) and unloads at (131, −24). The intake receipt and Share counter both change on transfer.
4. Choose **Drill** to invite a scout. Choose **Move**, or press V, then pick ground away from the scout. The filmed destination is (131, −33). The warning gives five seconds of ordinary play at both 1× and 4×. Pause freezes it. The wheel's focus slowdown gives extra time.
5. **Skip** dismisses teaching and restores the normal objective. A returning player can go straight through Build and Harvest. The first positive receipt still offers the optional Drill without instruction. Skipping that offer retires it for the rest of the landing. **New** exits to setup. Re-enter Practice for a fresh drill. F2 operates the displayed Cost, Back or Drill action. F3 skips.

## What changed on screen

The mission card carries one live cue. The wheel, build tray, planning screens, damage reports, a breach or visible contact take precedence. Closing one returns to the current step. The ordinary Sundial marker returns when guidance ends. The practice example uses the current grid prices. The drill requires a visible, open flank and a healthy worker. Only the player can launch it. The scout cannot fire at the core or a different unit. One ordinary hit can remove 14.4 HP here. The drill restores only that loss after 0.65 s.

| At 320 × 800 | Observed |
| --- | --- |
| [Previous wheel](Before.webp) and [revised wheel](Wheel.webp) | The unrelated Sundial objective disappeared while choosing an order. |
| [First plan](Cost.webp) and [optional example](Example.webp) | Cost and Skip remain separate. The 66 × 63 game units map to about 47 × 45 pixels here. The example returned with all 2,000 CR intact. |
| [Receipt](Offer.webp), [warning](Incoming.webp), [clear](Clear.webp) | The Move button and a ground press kept all 850 HP. |
| [Early Skip](Skip.webp), [direct offer](Direct.webp), [hit](Contact.webp), [recovery](Restored.webp) | F3 at entry and B bypassed the wheel. The same worker reached 835.6 HP then returned to 850. The prompt stayed out of the hit frame. |

### Playback

The native Godot 4.8 Compatibility movie has 1,778 frames at 60 fps, 1280 × 800. The scripted input opens the wheel at 2.32 s, closes it at 3.42 s, checks Cost at 4.35 s and opens the list at 5.42 s. The pad commits at 7.98 s and the refinery at 9.50 s. The clock switches to 4× at 10.22 s. Harvest begins at 16.38 s. The receipt is visible at 23.80 s. Drill starts at 25.22 s. Move arms at 26.53 s and the ground order commits at 27.17 s. The crawler clears the scout and finishes moving under the incoming storm. The recorded mix measures −34.3 dB mean and −9.8 dB peak. This fixed-rate render measures event timing. Live frame pacing needs a separate run.

An earlier take lost its placement preview when the capture pointer left the game. The final take keeps the preview on the same spot as the recorded clicks. A separate earlier shortcut check caught a keyboard activation that produced no pointer-down event. Both F2 and clicking now work. An initial Skip test caught the receipt offering the same drill again. The corrected test rejects that repeat and verifies re-entry.

## Verification

Local working copy, lesson source `4c6122da0a8c`, test `1195e5122a6d`. Scripted review on Apple M1 Max, Godot 4.8, fresh isolated profiles, original Kharos IV Practice, Kinetix, seed 173, 192, two rivals. The native narrow-window replay used injected touch for the wheel and pointer input for the buttons and ground. Its displayed controls were reviewed at actual size.

The test inserts a visible scout at each of 11 cue points, checks that the buttons disappear, withdraws it and checks the current cue. It exercises the optional cost, placement, crawler selection, outbound journey, loading, return, unloading and the receipt. Nine independently started practice runs each delivered 100 once. Delivery took 29.55 game seconds after Harvest at 1× or 29.60 at 4× with 50 ms display steps. Four repeat outcomes ran at each speed, with motion enabled at 1× and disabled at 4×.

| Response | Final state |
| --- | --- |
| Move clear | 850 HP, no shot |
| Stay put | 850 → 835.6 → 850 HP |
| Worker dropped to 80 HP during warning | Drill stopped at 80 HP |
| Vanguard moved into the line as nearer target | Covered, no retargeted shot |

No staged peer remained. No extra Share, career file or checkpoint appeared. The separate practice test retained an existing campaign's checkpoint and career byte for byte and verified the relay was unavailable. The 13 checks passed in a disposable copy.

```sh
python3 .umpire/game.py test KharosLesson KharosPractice FieldWheel CommandWheel WheelRescue KharosHUD KharosPlacement KharosClock KharosRecovery KharosDock KharosHaul KharosPressure Basin
```

**Disposition** · Scripted paths passed. Unassisted first use, assistive technology output, physical phones and live browser performance remain unverified in this evidence. The player sheet keeps human results separate from the scripted observations.
