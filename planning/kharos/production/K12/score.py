from pathlib import Path
import csv
import wave
import numpy as np

HERE = Path(__file__).resolve().parent
BANK = HERE.parents[3] / "assets/audio/kharos"
RATE = 48000
rng = np.random.default_rng(173)
TAU = np.pi * 2
voices = {}
envelopes = {}


def write(file, samples):
    assert np.isfinite(samples).all() and np.abs(samples).max() < 0.96
    with wave.open(str(file), "wb") as stream:
        stream.setparams((1 if samples.ndim == 1 else samples.shape[1], 2, RATE, 0, "NONE", ""))
        stream.writeframes(np.rint(samples * 32767).astype("<i2").tobytes())


def tone(t, freq, fall=0):
    return np.sin(TAU * (freq * t + fall * 0.026 * (1 - np.exp(-t / 0.026))))


def air(t, lo, hi):
    frequencies = np.fft.rfftfreq(len(t), 1 / RATE)
    bins = np.fft.rfft(rng.normal(size=len(t)))
    band = (frequencies / hi) ** 4 + (lo / (frequencies + 1)) ** 4
    noise = np.fft.irfft(bins / (1 + band), n=len(t))
    return noise / noise.std()


def sound(name, duration, gain, gap, components):
    t = np.arange(round(duration * RATE)) / RATE
    x = np.zeros_like(t)
    for start, freq, sweep, decay, level in components:
        age = t - start
        q = age[age >= 0]
        source = tone(q, freq, sweep) if freq > 0 else air(q, -freq, sweep)
        x[age >= 0] += source * level * np.exp(-q / decay) * np.minimum(1, q * 1000)
    x *= np.minimum(1, (t[-1] - t) / 0.014)
    save(name, x, gain, gap)


def save(name, x, gain, gap):
    voices[name] = x * 0.83 / np.abs(x).max()
    envelopes[name] = (gain, gap)
    write(BANK / (name + ".wav"), voices[name])


def bank():
    t = np.arange(2 * RATE) / RATE
    for name, f, hz in [("idle", 78, 16), ("laden", 60, 12)]:
        whirr = np.sin(TAU * f * t + 0.36 * tone(t, 2)) + 0.64 * tone(t, 2 * f)
        shaft = np.maximum(0, tone(t, hz)) ** 4
        x = whirr * (0.66 + 0.32 * shaft) + 0.27 * tone(t, f * 5 + 2)
        x += air(t, 195, 1150) * (shaft * 0.24 + 0.075)
        save(name, x, -18, 2000)
    save("bed", 0.36 * tone(t, 124) + air(t, 180, 680) * (0.35 + 0.14 * tone(t, 0.5)), -31, 2000)
    spool = 65 * t + 338 * (t + 0.39 * (np.exp(-t / 0.39) - 1))
    turbine = np.sin(TAU * spool) + 0.52 * np.sin(TAU * spool * 2.01) + 0.34 * air(t, 120, 970)
    save("power", turbine * np.minimum(t * 3, 1) * np.minimum(1, 1.6 * (t[-1] - t)), -18, 2200)
    for suffix, k in [("", 1), ("_b", 0.91)]:
        sound("bite" + suffix, 0.46, -15, 350, [
            (0, 149 * k, 120, 0.07, 0.9), (0, -180, 2600, 0.053, 0.49),
            (0.06, 1352 * k, -66, 0.049, 0.32), (0.08, -1800, 5600, 0.106, 0.22),
            (0.146, 2074 * k, 40, 0.077, 0.26), (0.186, 2570 * k, -67, 0.051, 0.23)])
        sound("deposit" + suffix, 0.81, -8, 450, [
            (0, 118 * k, 208, 0.085, 0.99), (0, -390, 3200, 0.031, 0.45),
            (0.021, 443 * k, -54, 0.09, 0.58), (0.128, -185, 1900, 0.028, 0.51),
            (0.129, 663, 44, 0.13, 0.8), (0.13, 1328, 0, 0.072, 0.3),
            (0.218, 991, 0, 0.14, 0.67), (0.22, 1991, 0, 0.089, 0.28)])
        sound("received" + suffix, 0.41, -9, 235, [
            (0, 159 * k, 405, 0.086, 1.1), (0, -550, 3700, 0.029, 0.48),
            (0.008, 408 * k, 89, 0.098, 0.52), (0.016, 859 * k, 370, 0.062, 0.44),
            (0.041, 117 * k, 89, 0.053, 0.53)])
        sound("confirmed" + suffix, 0.18, -15, 170, [
            (0, -980, 4900, 0.012, 0.39), (0, 1487 * k, 71, 0.037, 0.87),
            (0.014, 2255 * k, -72, 0.039, 0.49), (0.024, 3037 * k, 0, 0.029, 0.28)])
    sound("collapse", 1.45, -8, 850, [
        (0, -390, 3900, 0.038, 0.54), (0, 49, 249, 0.31, 1.51),
        (0.024, -40, 319, 0.34, 0.65), (0.074, 108, 48, 0.23, 0.66),
        (0.155, -530, 2110, 0.22, 0.23), (0.302, 328, 117, 0.137, 0.41),
        (0.5, 644, 170, 0.059, 0.22), (0.724, -190, 860, 0.065, 0.157)])
    sound("warning", 0.75, -6, 2400, [
        (start, f * n, 80, 0.082, amp)
        for start, f in [(0, 745), (0.153, 1118), (0.345, 745)]
        for n, amp in [(1, 0.84), (1.5, 0.36), (2, 0.3)]])
    sound("open", 0.23, -20, 230, [(0, 360, -245, 0.056, 1), (0.047, 731, -92, 0.04, 0.37)])
    sound("focus", 0.064, -24, 108, [(0, 1128, 182, 0.009, 1), (0, -800, 3500, 0.006, 0.23)])
    sound("disabled", 0.21, -19, 275, [(0, 243, 145, 0.042, 0.93), (0.074, 176, 76, 0.042, 0.72)])
    sound("cancel", 0.20, -21, 200, [(0, 231, 301, 0.05, 1), (0.041, -160, 1370, 0.03, 0.24)])
    with (HERE / "bank.csv").open("w") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["cue", "duration_ms", "gain_dB", "min_interval_ms"])
        for name, samples in voices.items():
            writer.writerow([name, round(len(samples) / RATE * 1000), *envelopes[name]])


def db(ratio):
    return round(20 * np.log10(max(1e-10, ratio)), 1)


def audition():
    order = [name + suffix for name in ("received", "confirmed", "deposit") for suffix in ("", "_b")]
    order += ["collapse", "warning", "bite", "power", "cancel", "disabled"]
    np.random.default_rng(951060807).shuffle(order)
    blind = np.zeros(len(order) * RATE * 2)
    for i, name in enumerate(order):
        start = i * RATE * 2
        blind[start:start + len(voices[name])] = voices[name] * 0.55
    write(HERE / "Blind.wav", blind)
    (HERE / "Answer-key.txt").write_text("".join(f"{i * 2:02} s   {key}\n" for i, key in enumerate(order)))
    assert len(set(order)) == 12
    assert len({voices[name].tobytes() for name in order}) == 12

def mix():
    events = [(i * 2000, "bed", 0) for i in range(7)]
    events += [(0, "power", -0.5), (1100, "idle", 0.4), (3100, "laden", 0.3),
               (1640, "bite", 0.6), (2380, "bite", 0.6), (2920, "bite", 0.6),
               (4360, "deposit", -0.55), (5160, "open", 0), (6000, "disabled", 0),
               (6410, "cancel", 0), (6500, "laden", 0.4), (8490, "deposit", -0.55),
               (9570, "collapse", 0.38), (9810, "collapse", -0.3), (11680, "deposit", -0.3)]
    events += [(m, "focus", 0) for m in range(5250, 5960, 55)]
    events += [(m, "warning", 0) for m in range(5650, 9300, 250)]
    events += [(m, "confirmed", -0.61) for m in range(5430, 10300, 57)]
    events += [(m, "received", 0.52) for m in range(5590, 10100, 94)]
    scheduled = []
    next_play = {}
    counts = {}
    collapse_guard = []
    with (HERE / "events.csv").open("w") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["wall_ms", "event", "voice", "pan", "decision"])
        for ms, event, pan in sorted(events):
            if ms < next_play.get(event, 0):
                writer.writerow([ms, event, "", pan, "cooldown"])
                continue
            if event in ("received", "confirmed") and any(0 <= ms - kill < 470 for kill in collapse_guard):
                writer.writerow([ms, event, "", pan, "collapse"])
                continue
            if event == "collapse":
                collapse_guard.append(ms)
            count = counts.get(event, 0)
            voice = event + "_b" if count % 2 and event + "_b" in voices else event
            gain, gap = envelopes[voice]
            counts[event] = count + 1
            next_play[event] = ms + gap
            scheduled.append((ms, event, voice, pan, gain))
            writer.writerow([ms, event, voice, pan, "play"])
    buses = np.zeros((3, 14 * RATE, 2))
    t = np.arange(buses.shape[1]) / (RATE / 1000)
    active = np.zeros(len(t))
    duck = np.zeros((2, len(t)))
    for ms, event, voice, pan, gain in scheduled:
        priority = 2 if event == "warning" else int(event in ("received", "collapse"))
        mono = voices[voice]
        if priority:
            d = t - ms
            env = np.clip(np.minimum(1 + d / 22, 1 + (len(mono) / 48 - d) / 130), 0, 1)
            duck[0] = np.maximum(duck[0], env * (12 if priority == 2 else 4))
            if priority == 2:
                duck[1] = np.maximum(duck[1], env * 6)
        left = round(ms * RATE / 1000)
        section = slice(left, left + len(mono))
        buses[priority, section] += mono[:, None] * np.sqrt(np.array([1 - pan, 1 + pan]) / 2) * 10 ** (gain / 20)
        active[section] += 1
    buses[:2] *= 10 ** (-duck[:, :, None] / 20)
    output = buses.sum(axis=0)
    write(HERE / "Crossing.wav", output)
    data = output.mean(axis=1)
    frequencies = np.fft.rfftfreq(len(data), 1 / RATE)
    speaker = np.fft.irfft(np.fft.rfft(data) / (1 + (300 / (frequencies + 1)) ** 4 + (frequencies / 5100) ** 4))
    write(HERE / "Quiet-mono.wav", speaker * 0.25)
    rect = slice(5650 * 48, 6200 * 48)
    lead = db(np.linalg.norm(buses[2, rect]) / np.linalg.norm(buses[:2, rect].sum(axis=0)))
    assert counts["warning"] == 2 and counts["collapse"] == 1
    assert counts["received"] < 20 and counts["confirmed"] < 34 and lead > 6 and active.max() <= 8
    print(len(events), "requests,", len(scheduled), "voices,", int(active.max()), "peak concurrent")
    print("sample peak", db(np.abs(output).max()), "dBFS, warning advantage", lead, "dB")
    print(counts)


if __name__ == "__main__":
    bank()
    audition()
    mix()

