# K35 · Kharos IV recognition test

**Observer copy · C4 · 0 of 5 readers tested.** Give each fresh reader only [Glance.html](Glance.html) and its sibling `cards` folder. Keep the answer key, filenames of the original scenes and all prior reviews out of sight. Run this test after any unprompted play session to avoid teaching the player the cues.

## Run one session

1. Open the local page in a foreground desktop window at 100%, at least 960 × 800. Assign a different numbered slot to each reader. Give the observer a working copy of [Reads.csv](Reads.csv) and keep the original blank.
2. Read each question before showing the crop. Show it once for two seconds. Record the first response verbatim on the matching slot and sequence row. Withhold feedback. The page saves nothing.
3. Mark interrupted, resized, hidden or repeated exposures in `invalid_reason`. Replace spoiled trials with a fresh reader. Keep uncertain answers as valid misses.
4. After the last picture, ask when an escort can safely leave and which unit returns fire. Use the [manual](../Return.mp4) and [automatic](../Auto.mp4) runs for C4 context. Keep any discussion and full-speed motion observations separate from first-glance scores.

## Score after collection

Use the [private key](Key.csv). A shared frame name pairs K03 with C4. The four route controls at 52 m have only a C4 entry. Enter 1 for an accurate first reading, 0 for an incorrect or uncertain reading and leave unrelated fields blank.

| Score | Evidence to listen for |
|---|---|
| Geography | Landmark and headquarters relationship, or route length and surface together |
| Machine | Partly built refinery, extraction and tool direction, loaded return and destination, full transfer or empty departure. Tally wear and repair separately. |
| Transfer | Has the load already been accepted? Score independently of whether the reader recognised the truck. |
| Hit direction | Origin of the concentrated volley and the central rover taking it. Preserve the description of return fire. |
| Pad, cut, wreck | Three independent locations in that order. Record a separate score for each. |

Report each cue by source frame, bearing and series with the count out of five. **Each critical cue needs four correct reads.** Retain the response and source frame for each miss and assign an owner for any failure. Averages across scenes cannot clear a failed cue. The five-reader result, physical device experience and final human verdict remain open.

## What the crops test

The [K32 protocol](../../K32/README.md#blind-review-protocol) supplies five fixed shuffles, 34 prompts per reader and the original 170 blank rows. Fifteen K03 controls retain their original pixels. K03 used `8ed8c78505eb`. The C2 deck at `7a36d1766706` remains intact for comparison. [Sources.csv](Sources.csv) identifies every source and crop by SHA-256. [Key.csv](Key.csv) records the rectangle in pixels of the 1200 × 750 native view. All crops use grayscale at the original scale.

The six scenes use a sparse worksite and a staged 12-unit volley, with reverse views and scripted storms. Two forced flank positions lie in solid cells. [The legal approach](../Views/README.md) stops short of them. Use the central volley to judge fire direction. These stills cannot establish readability of a moving crowd, sound, touch input, frame pacing or the visibility of the full HUD. [The older K32 motion comparison](../../K32/README.md#timing-and-weight) belongs to C2.

## C4 capture and checks

The frozen C4 web pack SHA-256 was `c11045065d31b6513bb9a2d39bc6d7fdeda6f1d81ac62b8179576f31c28947e5`. All 19 C4 cards came from fresh native renders of a disposable copy of that source. Godot 4.8 Compatibility ran on an Apple M1 Max with separate empty profiles, muted audio, Kinetix, seed 173, map 192, Normal and two rivals. The [stills driver](../../K32/Capture.gd.txt) ran without movie arguments. The [route driver](../../K15/Light.gd.txt) supplied the four 52 m crops at 94 cargo with Motion Off. Both used yaw 0.37 and its opposite. FFmpeg cropped each source using the key rectangle, then converted it to grayscale without rescaling.

The truck started unloading 100 at step 1450 and emptied at step 1498, when delivered ore rose to 100. At 30 simulation steps per second that leaves a 1.6 s service interval. The staged third-frame volley had ten shots, 324 HP on the central rover and 934.8 on the tank.

Seventeen of the 19 full C4 sources matched the [C2 frames](../../K32/frames/) byte for byte. The other two were [R16 in the reversed storm](../Views/fire-11-34.png), byte-identical to the C3 header fix, and [R04 on return](arc.png). Eighteen grayscale cards matched C2 exactly. [R04 in C4](cards/R04.png) differs from [R04 in C2](../../K32/cards/R04.png) at 219 pixels confined to the thin line at crop x 308–448, y 158–160. The truck still carries the load.

In [local headless Chrome 159](Reader.png) at 1200 × 840 all 170 image references decoded. Slot 5 advanced from R19 by keyboard to R29 by click. The visible DOM intervals measured 2,003.3 and 2,002.5 ms. A separate scripted walkthrough matched every slot to the blank CSV and exercised retry and completion. These are delivery checks only. **No human responses were collected.**
