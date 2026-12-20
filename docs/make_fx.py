from pathlib import Path
import wave

import numpy as np


RATE = 44100
OUT = Path(__file__).resolve().parents[1] / "assets/audio/fx"
STEP = 60 / 92 / 8
D = 440 * 2 ** (-7 / 12)


def samples(seconds):
    return round(seconds * RATE)


class Cue:
    def __init__(self, name, length):
        self.name = name
        self.rng = np.random.default_rng(int.from_bytes(name.encode(), "little"))
        self.mix = np.zeros(samples(length))

    def layer(self, at, attack, decay):
        out = self.mix[samples(at):samples(at + attack * 3 + decay * 7)]
        t = np.arange(out.size) / RATE
        shape = (1 - np.exp(-t / attack)) * np.exp(-t / decay)
        return out, t, shape / shape.max()

    def tone(self, at, pitch, volume, decay, attack=.002, bend=0, glide=.025, color=.18, flutter=0):
        out, t, shape = self.layer(at, attack, decay)
        phase = 2 * np.pi * (pitch * t + bend * glide * (1 - np.exp(-t / glide)))
        phase += .065 * np.sin(33 * t) + flutter * np.sin(151 * t + .7 * np.sin(47 * t))
        y = np.sin(phase)
        for harmonic, gain in [(2, .75), (3, .46), (4, .26), (5, .15), (7, .07)]:
            y += np.sin(phase * harmonic) * gain * color * np.exp(-t / (1.8 * decay))
        out += volume * shape * y

    def grit(self, at, center, width, volume, decay, attack=.001):
        out, t, shape = self.layer(at, attack, decay)
        n = 1 << (len(t) - 1).bit_length()
        frequencies = np.maximum(1, np.fft.rfftfreq(n, 1 / RATE))
        band = np.exp(-.5 * (np.log2(frequencies / center) / width) ** 2)
        noise = np.fft.irfft(np.fft.rfft(self.rng.normal(size=n)) * band)[:len(t)]
        out += volume * shape * noise / noise.std()

    def latch(self, at, pitch, gain):
        self.grit(at, 1780, .79, gain * .46, .006, .0003)
        self.tone(at, pitch, gain, .015, .0006, pitch * .48, .004, .63)
        self.tone(at + .002, pitch * 2.71, gain * .32, .012)
        self.grit(at + .012, 510, .63, gain * .26, .009)

    def key(self, at, pitch, gain, duration):
        for ratio, level, ring in [(1, 1, 1), (1.005, .42, .84), (2, .26, .6), (3.98, .13, .31)]:
            self.tone(at, pitch * ratio, gain * level, duration * ring, .004, pitch * .015, .016, .08)
        self.grit(at, 2400, .6, gain * .12, .009)

    def write(self, space=.12):
        mix = self.mix
        for dt, gain in [(.023, .6), (.047, -.5), (.071, .36), (STEP * 1.5, .53), (STEP * 3, .28)]:
            n = samples(dt)
            if n < len(mix):
                mix[n:] += space * gain * mix[:-n]
        mix = np.tanh(mix * 1.4)
        n = 1 << len(mix).bit_length()
        freq = np.fft.rfftfreq(n, 1 / RATE)
        filt = (1 - np.exp(-(freq / 37)**4)) * np.exp(-(freq / 8900)**3)
        mix = np.fft.irfft(np.fft.rfft(mix, n=n) * filt)[:len(mix)]
        mix[:44] *= np.linspace(0, 1, 44)
        tail = min(samples(.07), len(mix) // 4)
        mix[-tail:] *= np.linspace(1, 0, tail)**2
        mix *= 10 ** (-2 / 20) / np.max(np.abs(mix))
        pcm = np.rint(mix * 32767).astype("<i2")
        with wave.open(str(OUT / (self.name + ".wav")), "wb") as file:
            file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
            file.writeframes(pcm.tobytes())


def controls():
    c = Cue("select", .137)
    c.latch(0, 380, .56)
    c.tone(.009, D * 2, .29, .029, .003, -108, .011)
    c.latch(.025, 760, .13)
    c.write(.05)

    c = Cue("move", .202)
    c.latch(0, 320, .48)
    c.grit(.004, 740, .58, .14, .032, .011)
    c.tone(.003, D, .41, .049, .008, -176, .026, .66, .32)
    c.latch(.064, 485, .24)
    c.write(.07)

    c = Cue("place", .496)
    c.grit(0, 1300, .81, .17, .044, .014)
    c.latch(.012, 301, .53)
    c.latch(.078, 189, .77)
    c.tone(.079, D / 4, .64, .101, .003, 150, .015, .77)
    c.grit(.08, 191, .94, .31, .073)
    c.grit(.128, 1800, .64, .082, .09, .018)
    c.latch(.19, 359, .35)
    c.write()

    c = Cue("deposit", .625)
    for i, pitch in enumerate([D, 440, D * 2]):
        c.latch(i * STEP, pitch * 1.6, .16)
        c.key(i * STEP + .008, pitch, .31 - i * .041, .11)
    c.tone(.02, D * .5, .31, .106, .007)
    c.write(.19)

    c = Cue("ready", .676)
    c.grit(0, 790, .68, .14, .063, .006)
    c.latch(.025, 241, .48)
    for i, pitch in enumerate([D / 2, 220, D]):
        c.tone(.013 + i * STEP, pitch, .34, .111, .012, -23, .019, .56)
        c.key(.015 + i * STEP, pitch * 2, .089, .08)
    c.write(.16)

    c = Cue("hack", .543)
    for i, pitch in enumerate([440, 220, 349.23, D, 440, D * 2]):
        t = i * STEP / 2
        c.grit(t, 1750, .78, .08, .018)
        c.tone(t, pitch, .354, .029, .002, 80 - i * 19, .013, .72, .29)
    c.tone(STEP * 3, D / 2, .44, .069, bend=149, color=.55)
    c.write(.16)

    c = Cue("message", .441)
    c.grit(0, 1130, .51, .12, .041)
    c.key(.01, 440, .24, .061)
    c.key(.01 + STEP, 349.23, .24, .073)
    c.tone(.01 + STEP, 174.61, .22, .08)
    c.write(.16)


def sentry():
    c = Cue("sentry", .54)
    c.latch(0, 410, .14)
    for i, pitch in enumerate([D * 3, D * 2]):
        at = .016 + STEP * 1.55 * i
        c.tone(at, pitch, .32, .067 + .024 * i, .005, -36, .014, .26)
        c.tone(at, pitch / 2, .15, .076, .008, 18, .018, .08)
    c.write(.075)


def alerts():
    sentry()
    c = Cue("pact", 1.33)
    c.latch(0, 273, .52)
    c.grit(0, 2100, .84, .061, .31, .101)
    for i, pitch in enumerate([D / 2, 220, D, 349.23, 440, D * 2]):
        c.key(.03 + STEP * i, pitch, .25 / (1 + .21 * i), .231)
        c.tone(.03 + STEP * i, pitch * .997, .14, .197, .051, -pitch * .04, .061)
    c.write(.32)

    c = Cue("break", .97)
    c.grit(0, 1100, .7, .17, .073, .027)
    c.latch(.03, 191, .55)
    for i, pitch in enumerate([440, 349.23, D, D / 2]):
        c.tone(.012 + STEP * i, pitch * .69, .34, .091, .009, .31 * pitch, .12, .71, .35)
    c.grit(.251, 315, .99, .32, .13)
    c.tone(.252, D / 4, .55, .141, bend=80, color=.76)
    c.write(.22)

    c = Cue("danger", 1.06)
    for start in [0, STEP * 4]:
        c.grit(start, 745, .64, .15, .12)
        for ratio in [1, 1.008, 1.5]:
            c.tone(start, D / 2 * ratio, .25, .138, .023, -33, .045, 1.13, .14)
        c.tone(start + .014, 349.23, .19, .106, .019, -60, .058, .51)
        c.tone(start, D / 4, .38, .105, bend=101, color=.5)
    c.write(.21)

    c = Cue("low_power", 1.12)
    for i, pitch in enumerate([220, 174.61, D / 2]):
        t = STEP * 3 * i
        c.tone(t, pitch * .62, .46, .14, .018, pitch * .38, .161, .97, .44)
        c.grit(t, 650, .8, .075, .101, .012)
        c.latch(t, 242 - 36 * i, .23)
    c.write(.15)


def batteries():
    # Kestrel. A dry contact, a short pressure pulse and the breech spring catching.
    c = Cue("snap", .236)
    c.grit(0, 3180, .66, .32, .009, .0003)
    c.grit(.001, 1160, .87, .43, .021, .0005)
    c.tone(.001, 193, .68, .029, .0007, 432, .007, .73)
    c.grit(.004, 417, .54, .23, .037)
    c.tone(.007, 987, .14, .021, .0008, 193, .004, .22)
    c.latch(.042, 678, .31)
    c.grit(.049, 2030, .64, .09, .022)
    c.write(.065)

    # Bastion. Sustain a low shell around the initial blast, then vent and lock the slide.
    c = Cue("siege", 1.24)
    c.grit(0, 1540, .95, .34, .021, .0004)
    c.grit(.001, 475, .81, .46, .051, .0011)
    c.tone(.002, 87, .65, .072, .0014, 288, .012, .97)
    c.tone(.006, 46, .99, .178, .004, 116, .035, .82)
    c.grit(.016, 137, .87, .49, .151, .008)
    c.tone(.048, 72, .44, .111, .002, 81, .041, .54, .2)
    c.grit(.063, 68, .70, .31, .224, .028)
    c.grit(.106, 428, 1.06, .12, .159, .025)
    c.latch(.284, 149, .34)
    c.latch(.347, 222, .20)
    c.write(.33)


def touchdown():
    c = Cue("touchdown", .435)
    c.grit(0, 340, .94, .36, .035)
    c.tone(.002, 72, .71, .074, .001, 143, .016, .48)
    c.tone(.004, 133, .26, .048, .003, 74, .022, .58)
    c.grit(.019, 155, .8, .26, .091)
    for i, pitch in enumerate([478, 742, 1083]):
        c.tone(.009 + .003 * i, pitch, .17 / (1 + i), .094, .001, 24, .013)
    c.latch(.081, 272, .23)
    c.latch(.142, 392, .115)
    c.write(.115)


def armor():
    # A short dent followed by the separate modes of a bolted metal plate.
    c = Cue("armor", .168)
    c.grit(0, 2640, .7, .23, .005, .0003)
    c.grit(.001, 585, .73, .21, .016, .0005)
    c.tone(0, 233, .58, .022, .0006, 166, .004, .41)
    for pitch, level, ring in [(461, .32, .031), (1083, .24, .043), (1762, .14, .032), (2811, .075, .016)]:
        c.tone(.001, pitch, level, ring, .0006, 16, .006, .06)
    c.grit(.018, 1460, .51, .078, .008, .0006)
    c.write(.045)


def combat():
    batteries()
    armor()
    touchdown()
    c = Cue("cannon", .784)
    c.grit(0, 1770, .92, .37, .018, .0004)
    c.grit(.005, 213, .78, .46, .073)
    c.tone(.002, 61, .92, .101, .0025, 151, .023, .59)
    c.tone(.008, 105, .49, .063, .002, 310, .009, .66)
    c.grit(.048, 131, 1.01, .22, .165, .042)
    c.latch(.13, 283, .34)
    c.latch(.163, 425, .18)
    c.write(.27)

    c = Cue("impact", .462)
    c.grit(0, 1100, .94, .43, .033, .0005)
    c.tone(.001, 102, .55, .073, .001, 315, .009, .81)
    c.grit(.006, 293, .94, .28, .068)
    for i, pitch in enumerate([459, 818, 1317, 2170]):
        c.tone(.003, pitch, .16 / (1 + i), .055, .001, 43, .012)
    for _ in range(10):
        t = c.rng.uniform(.034, .25)
        c.latch(t, c.rng.uniform(530, 1280), .22 * np.exp(-t * 9))
    c.write(.16)

    c = Cue("pulse", .388)
    c.grit(0, 2070, .86, .18, .027)
    c.tone(.002, 148, .56, .046, .001, 620, .033, .56, .26)
    c.tone(.002, 89, .67, .063, .002, 173, .013, .38)
    c.grit(.014, 271, .94, .22, .075)
    c.write(.22)

    c = Cue("breach", 1.84)
    c.grit(0, 92, .83, .51, .49, .092)
    c.tone(.005, 52, .48, .39, .061, 68, .22, .88, .72)
    for t, pitch in [(.11, 155), (.42, 109), (.533, 84)]:
        c.grit(t, 385, 1.2, .32, .19)
        c.tone(t, pitch / 2, .48, .274, .034, pitch, .145, 1.23, 1.4)
    c.grit(.231, 1730, .83, .15, .328, .064)
    for _ in range(29):
        t = c.rng.uniform(.05, 1.42)
        c.latch(t, c.rng.uniform(144, 750), .43 * np.exp(-t * 1.46))
    c.write(.29)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    controls()
    alerts()
    combat()
