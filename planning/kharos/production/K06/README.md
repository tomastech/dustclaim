# K06 · One field clock

[Approval](../K05.md) · [Clock regression](../../../../tests/KharosClockTest.gd) · [Source](../../../../scripts/world/RelayField.gd)

**K19 interface** · A single live selector can call `begin_wheel_focus()` on the field. A false result means no focus. Call `end_wheel_focus()` on cancel or choice, and use `wheel_focus_ended` for cleanup. Closing twice is safe. The flag is transient and the selected speed stays intact. Only original Kharos IV campaign sessions with no live or connecting relay qualify. Setup, world panels, typing, tuning, result and load take precedence.

The field accumulates only the bounded steps actually executed. Unit movement, AI, production, projectiles, delivery, hazard timers and terrain continue off camera. Selection and camera input stay on wall time. The renderer consumes the sum, including the frame that ends the match. The existing 0.25 s hitch guard and 0.05 s maximum step still apply. The selected high-speed effect divisor is suspended while choosing. Active terminal jobs follow decision time during focus. Music, device I/O, network polling and transient UI easing stay independent.

| Seed 173, 192, Normal, two rivals | 300 frames at 60 Hz | 1.5 s hitch | 5 s paused | First 10 ms after release |
|---|---:|---:|---:|---:|
| 1× | 1.000 s | 0.050 s | 0 | 0.010 s |
| 2× | 1.000 s | 0.050 s | 0 | 0.020 s |
| 4× | 1.000 s | 0.050 s | 0 | 0.040 s |

Godot 4.8 headless, isolated saves, synthetic field input. Observed the battle clock, trace, exposure, weather and cooldown. A filled crawler with 23 ms left in the original campaign grace period scored 100 when due after 22 or 23 ms and zero at 24 ms at all three speeds. Before the clamp, original-campaign deliveries could advance past the final grace fraction. Post-result play cannot rewrite the recorded finish. The regression also exercises paused entry, focus loss, resize, reopening, terminal, panel, live connection flag, setup, save/load, another world and Frontier exclusion.

Run `python3 .umpire/game.py test KharosClock Rush Frontier Field Opening Planet Signals`. These checks exercise the clock API. K19 owns the full input gesture and browser matrix. No player preference or perceptual timing result follows from these synthetic timings.
