"""Makes every sound and piece of music of the game from scratch (numpy), no recordings used.

    python tools/make_sounds.py          all of it, needs ffmpeg on the PATH
    python tools/make_sounds.py boss     only names containing "boss"
"""
import os, subprocess, sys, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "sounds")
rng = np.random.default_rng(7)


def t(seconds): return np.arange(int(SR * seconds)) / SR
def noise(seconds): return rng.uniform(-1, 1, int(SR * seconds))
def fade(x, attack=0.004, release=0.02):
    x = x.copy(); a = min(max(int(SR * attack), 1), len(x) // 2); r = min(max(int(SR * release), 1), len(x) // 2)
    x[:a] *= np.linspace(0, 1, a); x[-r:] *= np.linspace(1, 0, r); return x
def band(x, lo, hi, soft=0.3):
    """Keeps lo..hi Hz, with soft edges."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    gain = 1 / (1 + (lo / f) ** (2 / soft)) / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * gain, len(x))
def sweep(f0, f1, seconds, curve=1.0):
    k = np.linspace(0, 1, int(SR * seconds)) ** curve
    return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** k) / SR)
def decay(seconds, rate): return np.exp(-t(seconds) * rate)
def ring(freqs, seconds, rate, amps=None):
    x = np.zeros(int(SR * seconds))
    for i, f in enumerate(freqs):
        x += (amps[i] if amps else 1 / (i + 1)) * np.sin(2 * np.pi * f * t(seconds) + i) * np.exp(-t(seconds) * rate * (1 + 0.35 * i))
    return x
def pluck(f, seconds, bright=0.5, rate=2.4):
    """A string, as a sum of partials that die sooner the higher they are."""
    x = np.zeros(int(SR * seconds)); tt = t(seconds)
    for n in range(1, 15):
        if f * n > 9000: break
        x += np.sin(2 * np.pi * f * n * (1 + 0.00012 * n * n) * tt) * (abs(np.sin(np.pi * n * 0.21)) / n ** (1.6 - bright)) * np.exp(-tt * rate * (0.6 + 0.4 * n))
    x[:200] += band(noise(200 / SR + 1e-4)[:200], 800, 6000) * 0.25
    return fade(x, 0.002, 0.05)
def bowed(f, seconds, bright=0.6):
    tt = t(seconds); vib = 1 + 0.0035 * np.sin(2 * np.pi * 5.1 * tt + f)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR; x = np.zeros(len(tt))
    for n in range(1, 12):
        if f * n > 7000: break
        x += np.sin(n * ph + n) / n ** (2.0 - bright)
    return fade(x, 0.16, 0.25)
def horn(f, seconds):
    tt = t(seconds); swell = np.minimum(tt / 0.12, 1); x = np.zeros(len(tt))
    for n in range(1, 10):
        x += np.sin(2 * np.pi * f * n * tt + 0.3 * n) / n ** 1.25 * swell ** (0.6 + 0.35 * n)
    return fade(x, 0.03, 0.2)
def drum(f=62, seconds=0.5, hard=0.35):
    return sweep(f * 2.2, f, seconds, 0.35) * decay(seconds, 8) + band(noise(seconds), 200, 2500) * decay(seconds, 45) * hard + sweep(f * 5, f * 3.2, seconds, 0.4) * decay(seconds, 22) * 0.5
def clap(seconds=0.2, lo=1200, hi=6500, rate=28): return band(noise(seconds), lo, hi) * decay(seconds, rate)
def over(*parts):
    """Layers (sound, start, gain)."""
    n = max(int(SR * s) + len(x) for x, s, g in parts); out = np.zeros(n)
    for x, s, g in parts: i = int(SR * s); out[i:i + len(x)] += x * g
    return out
def light(x):
    """Less rumble, more middle: small speakers carry no bass and big ones too much of it."""
    f = np.fft.rfftfreq(len(x), 1 / SR) + 1e-6
    return np.fft.irfft(np.fft.rfft(x) * (0.3 + 0.7 / (1 + (130 / f) ** 3)) * (1 + 0.8 / (1 + (500 / f) ** 2)), len(x))
def room(x, seconds=0.5, wet=0.25, lo=200, hi=5000):
    tail = band(noise(seconds), lo, hi) * decay(seconds, 5.5 / seconds); n = len(x) + len(tail)
    w = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(tail, n), n); w /= max(np.abs(w).max(), 1e-9)
    y = np.zeros(n); y[:len(x)] = x; return y + w * wet * np.abs(x).max()

N = {n: i for i, n in enumerate("C C# D D# E F F# G G# A A# B".split())}
def hz(name): return 440 * 2 ** ((N[name[:-1]] + 12 * int(name[-1]) - 57) / 12)

FX = {}
def fx(f): FX[f.__name__] = f; return f

@fx
def hit(): return band(noise(.09), 500, 3500) * decay(.09, 60) + sweep(260, 110, .09) * decay(.09, 45) * .5
@fx
def kill(): return over((band(noise(.16), 250, 2200) * decay(.16, 32), 0, .8), (sweep(330, 70, .16) * decay(.16, 24), 0, .7), (clap(.05, 2500, 8000, 90), .015, .35))
@fx
def shoot_mage():
    # Something taut lets go: a short breath of air, a bell of glass, and a tail that runs away upwards.
    return over((sweep(430, 1500, .2, .45) * decay(.2, 19), 0, .5), (band(noise(.2), 1600, 7500) * decay(.2, 26), 0, .5), (ring([1568, 2349, 3520], .26, 17), .012, .22), (sweep(210, 90, .08) * decay(.08, 40), 0, .45))
@fx
def shoot_archer(): return over((pluck(150, .16, .7, 14), 0, .8), (band(noise(.17), 1500, 8000) * np.sin(np.linspace(0, np.pi, int(SR * .17))) ** 2, .02, .35))
@fx
def shoot_warrior(): return band(noise(.24), 500, 4200) * np.sin(np.linspace(0, np.pi, int(SR * .24))) ** 2.5
@fx
def shoot_priest(): return ring([880, 1320, 1760], .3, 13) * .5 + band(noise(.3), 3000, 9000) * decay(.3, 24) * .2
@fx
def shoot_rogue(): return band(noise(.13), 2600, 9500) * np.sin(np.linspace(0, np.pi, int(SR * .13))) ** 2 * .7 + ring([2300, 3170], .13, 34) * .2
@fx
def shoot_barbarian():
    # A beam of iron goes by: it starts low, and the air closes behind it.
    s = .55; bow = np.sin(np.linspace(0, np.pi, int(SR * s)))
    return over((band(noise(s), 90, 900) * bow ** 2.2, 0, 1), (band(noise(s), 500, 2600) * bow ** 5, 0, .5), (sweep(88, 46, s, .7) * bow ** 1.6, 0, .8))
@fx
def shoot_necromancer(): return room(sweep(620, 260, .34, .7) * decay(.34, 9) * .5 + band(noise(.34), 700, 3200) * np.sin(np.linspace(0, np.pi, int(SR * .34))) * .4, .4, .4)
@fx
def shoot_shaman(): return over((band(np.sign(np.sin(2 * np.pi * np.cumsum(140 + 110 * rng.uniform(-1, 1, int(SR * .2))) / SR)) * noise(.2), 1200, 9000) * decay(.2, 16), 0, 1), (sweep(1500, 300, .14) * decay(.14, 24), 0, .3))
@fx
def shoot_druid(): return over((band(noise(.2), 150, 1500) * decay(.2, 20), 0, 1), (clap(.06, 900, 4500, 60), .05, .5), (clap(.06, 800, 4000, 60), .1, .4), (sweep(150, 320, .16) * decay(.16, 16), 0, .5))
@fx
def shoot_paladin(): return over((sweep(170, 48, .3, .5) * decay(.3, 12), 0, 1), (band(noise(.3), 120, 1400) * decay(.3, 16), 0, .7), (ring([740, 1110, 1480], .3, 11), .02, .22))
@fx
def shoot_monk(): return over((band(noise(.1), 900, 6000) * np.sin(np.linspace(0, np.pi, int(SR * .1))) ** 2, 0, .7), (sweep(240, 95, .09) * decay(.09, 34), .035, .8), (clap(.05, 600, 3000, 80), .04, .4))
@fx
def shoot_bard(): return over((pluck(hz("A4"), .4, .8, 6), 0, .7), (pluck(hz("E5"), .35, .8, 7), .03, .5), (pluck(hz("C#5"), .3, .7, 8), .06, .4))
@fx
def shoot_bloodlord(): return room(over((sweep(95, 260, .3, .6) * np.sin(np.linspace(0, np.pi, int(SR * .3))) * (1 + .5 * np.sin(2 * np.pi * 23 * t(.3))), 0, .7), (band(noise(.3), 300, 1700) * np.linspace(0, 1, int(SR * .3)) ** 2 * decay(.3, 3), 0, .6), (sweep(300, 120, .09) * decay(.09, 30), .24, .5)), .3, .25)
@fx
def shoot_exile(): return over((band(noise(.3), 350, 3800) * np.sin(np.linspace(0, np.pi, int(SR * .3))) ** 2.2, 0, 1), (ring([1245, 1865, 2490], .32, 10) * .6, .1, .35), (sweep(150, 70, .2) * decay(.2, 16), .08, .5))
@fx
def shoot_rocketeer(): return over((clap(.07, 700, 7000, 70), 0, 1), (sweep(420, 130, .07) * decay(.07, 50), 0, .8), (ring([1900, 2750], .06, 70), .012, .18))
@fx
def shoot_warden(): return over((band(noise(.3), 400, 3200) * np.sin(np.linspace(0, np.pi, int(SR * .3))) ** 2, .02, .9), *[(ring([2050 + 330 * (i % 3), 3300 + 210 * (i % 2)], .08, 45), .035 * i, .2) for i in range(6)])
@fx
def shoot_chronist(): return over((sweep(210, 640, .09, .5) * decay(.09, 30), 0, .8), (clap(.05, 500, 3000, 80), 0, .5), (ring([1760, 2640], .05, 70), .09, .35), (ring([1320, 1980], .05, 70), .2, .3))
@fx
def shoot_seer(): return room(over((sweep(190, 52, .3, .5) * decay(.3, 11), .03, 1), (band(noise(.3), 250, 2600) * decay(.3, 15), .03, .8), (band(noise(.12), 900, 5200) * np.linspace(0, 1, int(SR * .12)) ** 2, 0, .3)), .35, .25)
@fx
def chime(): return room(over((ring([1568, 2352, 3136], .35, 12), 0, .5), (ring([1175, 1762], .3, 14), .05, .4), (sweep(150, 60, .2) * decay(.2, 16), 0, .7)), .4, .3)
@fx
def splash(): return room(over((band(noise(.5), 250, 3600) * decay(.5, 9), 0, 1), (sweep(160, 55, .3) * decay(.3, 11), 0, .8), *[(sweep(500 + 170 * i, 900 + 210 * i, .07) * decay(.07, 30), .1 + .06 * i, .22) for i in range(5)]), .5, .3)
@fx
def gulp(): return room(over((sweep(130, 330, .13, .7) * np.sin(np.linspace(0, np.pi, int(SR * .13))), 0, .9), (sweep(120, 420, .14, .7) * np.sin(np.linspace(0, np.pi, int(SR * .14))), .11, .7), (band(noise(.3), 200, 1500) * decay(.3, 13), 0, .6)), .3, .25)
@fx
def croak():
    x = np.sign(np.sin(2 * np.pi * np.cumsum(np.linspace(62, 84, int(SR * .5))) / SR)) * np.sin(np.linspace(0, np.pi, int(SR * .5))) ** .5
    return room(over((band(x, 180, 1500), 0, 1), (band(x[:int(SR * .22)], 300, 2200), .5, .8), (sweep(200, 900, .9) * np.linspace(0, 1, int(SR * .9)) ** 2, .1, .25)), .5, .25)
@fx
def chains(): return room(over(*[(ring([1500 + 410 * (i % 3), 2700 + 260 * (i % 4)], .09, 38), .028 * i, .35) for i in range(13)], (band(noise(.35), 500, 4500) * np.sin(np.linspace(0, np.pi, int(SR * .35))) ** 2, 0, .6), (clap(.08, 1500, 7000, 50), .33, .6)), .4, .25)
@fx
def cast(): return room(sweep(180, 720, .4, .7) * decay(.4, 7) * .6 + band(noise(.4), 700, 5000) * np.linspace(0, 1, int(SR * .4)) * decay(.4, 6) * .8, .5, .3)
@fx
def leap(): return band(noise(.32), 400, 3600) * np.sin(np.linspace(0, np.pi, int(SR * .32))) ** 1.5 + sweep(160, 420, .32) * decay(.32, 10) * .3
@fx
def ult(): return room(over((horn(hz("D3"), .9), 0, .5), (horn(hz("A3"), .9), .05, .4), (horn(hz("D4"), .8), .1, .35), (drum(50, .8, .6), 0, 1.1), (band(noise(.9), 600, 6000) * decay(.9, 5), 0, .4)), .9, .35)
@fx
def boom(): return room(over((sweep(130, 32, .7, .5) * decay(.7, 6), 0, 1.0), (band(noise(.7), 60, 1500) * decay(.7, 8), 0, .9), (clap(.1, 1500, 6000, 50), 0, .4)), .6, .25, 80, 2000)
@fx
def thud(): return sweep(110, 38, .4, .5) * decay(.4, 10) + band(noise(.4), 80, 900) * decay(.4, 14) * .8
@fx
def freeze(): return room(sum(ring([f, f * 1.51], .8, 9 + i) * .22 for i, f in enumerate([1900, 2650, 3400, 4300])) + band(noise(.8), 3500, 11000) * decay(.8, 9) * .5, .7, .4, 1500, 9000)
@fx
def zap(): return band(np.sign(np.sin(2 * np.pi * np.cumsum(90 + 60 * rng.uniform(-1, 1, int(SR * .22))) / SR)) * noise(.22), 900, 8000) * decay(.22, 18)
@fx
def holy(): return room(sum(ring([hz(n), hz(n) * 2], 1.2, 3.2) * .3 for n in ("D5", "F#5", "A5")), 1.0, .4, 600, 8000)
@fx
def slice(): return band(noise(.12), 3500, 11000) * decay(.12, 32) + ring([3100, 4400], .12, 40) * .3
@fx
def glass(): return sum(np.roll(ring([f, f * 1.37], .5, 20), int(SR * .02 * i)) * .3 for i, f in enumerate([2100, 3300, 2700, 4600, 3900])) + clap(.5, 3000, 12000, 26) * .5
@fx
def bell(): return room(ring([196, 392, 466, 588, 784, 1176], 2.6, 1.5, [.8, 1, .6, .5, .4, .25]), 1.2, .3)
@fx
def gem(): return ring([1318, 2637], .12, 32) * .7
@fx
def coin(): return over((ring([1975, 3950], .1, 34), 0, .7), (ring([2637, 5274], .25, 18), .055, .7))
@fx
def heal(): return room(over(*[(ring([hz(n), hz(n) * 2], .5, 8), .06 * i, .5) for i, n in enumerate(("G4", "B4", "D5", "G5"))]), .6, .3)
@fx
def magnet(): return sweep(240, 1500, .55, 1.3) * np.sin(np.linspace(0, np.pi, int(SR * .55))) * .6 + sweep(243, 1520, .55, 1.3) * .2 * decay(.55, 4)
@fx
def crate(): return over((clap(.12, 300, 2600, 30), 0, 1), (clap(.1, 500, 3500, 40), .045, .7), (ring([240, 410], .14, 30), 0, .5))
@fx
def fire(): return room(band(noise(.9), 150, 2600) * np.sin(np.linspace(.2, np.pi, int(SR * .9))) * (1 + .4 * band(noise(.9), 2, 30) * 6), .4, .2)
@fx
def soul(): return room(over((sweep(200, 90, 1.1) * decay(1.1, 2.5), 0, .4), *[(ring([hz(n), hz(n) * 1.5], 1.0, 4), .1 * i, .4) for i, n in enumerate(("D4", "F4", "A4", "D5"))]), 1.0, .5)
@fx
def chest(): return room(over((ring([180, 260], .2, 20), 0, .6), (clap(.25, 400, 2500, 14), 0, .5), *[(pluck(hz(n), .9, .7, 3), .16 + .08 * i, .6) for i, n in enumerate(("D4", "F#4", "A4", "D5", "F#5"))]), .8, .3)
@fx
def level(): return room(over(*[(pluck(hz(n), .8, .8, 3), .07 * i, .7) for i, n in enumerate(("D4", "A4", "D5", "F#5"))]), .6, .3)
@fx
def evolve(): return room(over((horn(hz("D4"), 1.2), 0, .5), (horn(hz("F#4"), 1.1), .12, .45), (horn(hz("A4"), 1.0), .24, .45), (horn(hz("D5"), 1.0), .36, .5), (drum(55, .8, .5), 0, .9), (holy()[:int(SR * 1.6)], .36, .7)), 1.0, .3)
@fx
def pick(): return over((ring([660, 990], .12, 26), 0, .6), (ring([990, 1485], .2, 18), .05, .6))
@fx
def click(): return clap(.05, 900, 4500, 80) * .7 + ring([520], .05, 70) * .5
@fx
def dice(): return over(*[(clap(.05, 900 + 300 * (i % 3), 5000, 75), s, .8 - .07 * i) for i, s in enumerate((0, .06, .13, .19, .29, .37))])
@fx
def hurt(): return sweep(210, 90, .22) * decay(.22, 13) * .8 + band(noise(.22), 200, 1800) * decay(.22, 22) * .7
@fx
def down(): return room(over((sweep(300, 60, .9) * decay(.9, 3), 0, .7), (horn(hz("D3"), .9), 0, .4), (horn(hz("G#2"), 1.0), .1, .5)), .8, .3)
@fx
def rise(): return room(over((sweep(200, 800, .6) * decay(.6, 3), 0, .3), (holy()[:int(SR * 1.2)], .15, .7)), .6, .3)
@fx
def heart(): return over((sweep(90, 45, .16) * decay(.16, 18), 0, 1), (sweep(80, 42, .18) * decay(.18, 18), .17, .7))
@fx
def warn(): return room(over((horn(hz("A3"), .35), 0, .6), (horn(hz("A3"), .7), .3, .7), (horn(hz("E3"), .7), .3, .5)), .8, .3)
@fx
def surge(): return room(over((horn(hz("D3"), .5), 0, .6), (horn(hz("A3"), 1.1), .42, .7), (horn(hz("D3"), 1.1), .42, .45), (drum(54, .6, .5), 0, .8), (drum(54, .6, .5), .42, 1.0), (drum(66, .4, .4), .62, .5)), .9, .3)
@fx
def relief(): return room(over((horn(hz("A3"), .5), 0, .3), (horn(hz("F#3"), .9), .35, .3), *[(pluck(hz(n), 1.1, .5, 2.2), .3 + .13 * i, .5) for i, n in enumerate(("D4", "F#4", "A4", "D5"))]), 1.0, .4)
@fx
def tower(): return room(over((ring([294, 440, 588], 1.4, 2.5), 0, .5), (ring([392, 588, 880], 1.4, 2.5), .22, .5), (drum(70, .4, .3), 0, .5)), .8, .35)
@fx
def success(): return room(over(*[(horn(hz(n), d), s, .5) for n, s, d in (("D4", 0, .22), ("F#4", .16, .22), ("A4", .32, .3), ("D5", .5, .9), ("F#4", .5, .9), ("A4", .5, .9))], (drum(60, .5, .4), .5, .8)), .8, .3)
@fx
def failure(): return room(over(*[(horn(hz(n), d), s, .5) for n, s, d in (("A3", 0, .35), ("G3", .3, .35), ("F3", .6, .4), ("D3", .95, 1.1))]), .8, .3)
@fx
def roar():
    x = np.tanh(4 * (sweep(130, 55, 1.5, .6) * (1 + .6 * band(noise(1.5), 15, 60) * 5) + band(noise(1.5), 90, 900) * .9)) * np.sin(np.linspace(.15, np.pi, int(SR * 1.5))) ** .7
    return room(band(x, 50, 2200), 1.2, .35, 60, 1800)
@fx
def seal(): return room(ring([110, 220, 330, 554, 880], 2.0, 1.8, [1, .8, .6, .35, .25]) + sweep(100, 900, 2.0, 2) * np.linspace(0, 1, int(SR * 2.0)) ** 2 * decay(2.0, 1) * .2, 1.0, .35)
@fx
def smash(): return room(over((boom()[:int(SR * .9)], 0, 1), (glass(), .02, .7), (ring([330, 495, 660], 1.2, 3), .03, .4)), .8, .3)
@fx
def water():
    drops = [(sweep(400 + 160 * (i % 5), 900 + 220 * (i % 4), .12) * decay(.12, 14), .055 * i, .3) for i in range(14)]
    return room(over((band(noise(1.0), 700, 5000) * np.sin(np.linspace(0, np.pi, SR)), 0, .35), *drops), .6, .3)
@fx
def quake(): return room(band(noise(2.2), 25, 320) * np.sin(np.linspace(.1, np.pi, int(SR * 2.2))) ** .6 * (1 + .5 * np.sin(2 * np.pi * 9 * t(2.2))), .8, .3, 40, 700)
@fx
def storm():
    s = 4.2
    gust = np.interp(t(s), (0, .7, 1.4, 2.2, 3.0, s), (0, .55, 1.0, .5, .75, 0))
    wind = band(noise(s), 160, 900) * gust * (1 + .35 * np.sin(2 * np.pi * .9 * t(s) + 1)) + band(noise(s), 900, 3200) * gust ** 2 * .3
    thunder = band(noise(2.4), 28, 260) * decay(2.4, 1.7) * (1 + .5 * np.sin(2 * np.pi * 7 * t(2.4)))
    return room(over((wind, 0, .9), (clap(.3, 300, 4200, 14), 1.15, .5), (thunder, 1.18, 1.1)), 1.0, .3, 60, 3000)

@fx
def gong(): return room(over((ring([98, 147, 233, 311, 415, 587], 2.4, 1.6, [1, .8, .7, .5, .35, .25]), 0, 1), (band(noise(.5), 300, 3000) * decay(.5, 9), 0, .3), (horn(hz("D3"), .8), .25, .35), (horn(hz("G#3"), .8), .25, .25)), 1.1, .35)
@fx
def gust(): return room(band(noise(1.1), 300, 2600) * np.sin(np.linspace(0, np.pi, int(SR * 1.1))) ** 1.4 * (1 + .3 * np.sin(2 * np.pi * 7 * t(1.1))) + sweep(180, 620, 1.1) * np.sin(np.linspace(0, np.pi, int(SR * 1.1))) * .15, .7, .3)
@fx
def foghorn(): return room(over((horn(hz("D2"), 1.5), 0, .9), (horn(hz("A2"), 1.5), .04, .5), (band(noise(1.5), 100, 700) * np.sin(np.linspace(0, np.pi, int(SR * 1.5))) * .25, 0, 1)), 1.2, .4)
@fx
def clockwork(): return room(over(*[(ring([1100 + 260 * (i % 2), 2400], .07, 60), .14 * i, .5) for i in range(8)], (ring([196, 294, 440], 1.3, 2.6), 1.05, .6), (clap(.16, 300, 2400, 26), 1.05, .5)), .7, .3)
@fx
def fairies(): return room(over(*[(ring([hz(n), hz(n) * 2.01], .5, 8), .075 * i, .42) for i, n in enumerate(("A5", "C#6", "E6", "D6", "F#6", "A6", "E6", "C#6"))]), .9, .45, 800, 9000)
@fx
def doom(): return room(over((horn(hz("D2"), 2.0), 0, .8), (horn(hz("G#2"), 2.0), .1, .7), (bell()[:int(SR * 2.4)], 0, .7), (drum(40, 1.0, .4), 0, 1.0)), 1.2, .4)
@fx
def victory(): return room(over(*[(horn(hz(n), d), s, .4) for n, s, d in (("D4", 0, .2), ("D4", .2, .15), ("D4", .35, .15), ("G4", .5, .5), ("D4", .5, .5), ("A4", 1.0, .5), ("D4", 1.0, .5), ("D5", 1.5, 1.8), ("A4", 1.5, 1.8), ("F#4", 1.5, 1.8), ("D3", 1.5, 1.8))], *[(drum(58, .5, .4), s, .8) for s in (0, .5, 1.0, 1.5, 1.75)], (holy(), 1.5, .6)), 1.2, .35)
@fx
def defeat(): return room(over(*[(bowed(hz(n), d), s, .4) for n, s, d in (("D3", 0, 1.2), ("A3", 0, 1.2), ("F4", 0, 1.2), ("C#3", 1.0, 1.2), ("G3", 1.0, 1.2), ("E4", 1.0, 1.2), ("D2", 2.0, 2.2), ("D3", 2.0, 2.2), ("A3", 2.0, 2.2), ("D4", 2.0, 2.2))], (bell()[:int(SR * 2.4)], 2.0, .4)), 1.2, .35)

def apart(f):
    """For later additions: dice of their own, so that the ones above and the music still come out as they were when all of it is made again."""
    def made():
        global rng
        was, rng = rng, np.random.default_rng(21)
        try: return f()
        finally: rng = was
    FX[f.__name__] = made; return f
def crystal(f, seconds, rate=5.0):
    """A struck glass: partials that are no multiples of each other, the high ones die first."""
    return ring([f, f * 2.76, f * 5.4], seconds, rate, [1, .34, .12]) + ring([f * 1.003], seconds, rate, [.5])

@apart
def stone():
    up = [(crystal(hz(n), d, r), s, g) for n, s, d, r, g in (("D5", 0, .9, 5, .5), ("A5", .09, .9, 5, .5), ("D6", .18, 1.0, 4.5, .55), ("F#6", .29, 1.6, 2.6, .6), ("D6", .29, 1.6, 2.6, .35), ("A6", .41, 1.5, 3, .3))]
    dust = [(crystal(hz(n), .5, 9), .5 + .075 * i, .13 - .012 * i) for i, n in enumerate(("D7", "A6", "F#7", "D7", "E7", "A7", "F#7"))]
    return room(over((crystal(hz("D4"), .8, 7), 0, .45), (sweep(300, 1250, .3, .7) * decay(.3, 9), 0, .16), (horn(hz("D4"), .9), .26, .16), (horn(hz("A4"), .9), .28, .13), *up, *dust), 1.1, .42, 700, 9000)
@apart
def socket(): return room(over((clap(.035, 1400, 6500, 110), 0, .75), (sweep(420, 190, .05) * decay(.05, 60), 0, .5), (crystal(hz("A5"), .5, 9), .012, .5), (crystal(hz("E6"), .55, 8), .045, .38)), .45, .28, 1200, 9000)
@apart
def unsocket(): return room(over((clap(.03, 900, 4200, 110), 0, .45), (crystal(hz("E5"), .32, 15), .01, .42), (crystal(hz("A4"), .34, 14), .06, .34)), .35, .25, 800, 6000)
@apart
def shimmer(): return room(over(*[(crystal(hz(n), .7, 7), .055 * i, .4 - .03 * i) for i, n in enumerate(("A6", "E6", "C#7", "A6", "E7"))]), .9, .5, 1800, 10000)

# ---- music: everything on a grid of sixteenths, the tail folded back so it loops without a seam
class Song:
    def __init__(self, bpm, bars):
        self.step = 60 / bpm / 4; self.n = int(SR * self.step * 16 * bars); self.bars = bars
        self.x = np.zeros((self.n + SR * 6, 2))
    def add(self, sound, at, gain, pan=0.0):
        i = int(SR * self.step * at) % self.n; sound = sound[:self.n + SR * 6 - i]
        self.x[i:i + len(sound), 0] += sound * gain * min(1, 1 - pan); self.x[i:i + len(sound), 1] += sound * gain * min(1, 1 + pan)
    def done(self, wet=0.22):
        out = self.x[:self.n].copy(); tail = self.x[self.n:]; out[:len(tail)] += tail
        k = band(noise(1.6), 250, 4200) * decay(1.6, 3.2)
        for c in range(2):
            w = np.fft.irfft(np.fft.rfft(out[:, c]) * np.fft.rfft(np.roll(k, c * 311), self.n), self.n)     # circular, so the echo loops too
            out[:, c] += w / max(np.abs(w).max(), 1e-9) * np.abs(out[:, c]).max() * wet
        out = np.stack([light(out[:, 0]), light(out[:, 1])], 1)
        return np.tanh(out / np.abs(out).max() * 1.15)

CH = {"Dm": ("D", "A", "D", "F"), "Bb": ("A#", "F", "A#", "D"), "C": ("C", "G", "C", "E"), "F": ("F", "C", "F", "A"), "Gm": ("G", "D", "G", "A#"), "Am": ("A", "E", "A", "C"), "A": ("A", "E", "A", "C#")}
def low(n, o=2): return hz(n + str(o))

def tune(song, notes, bar, voice, gain, pan=0.0, length=1.7):
    """notes: (sixteenth, name, sixteenths long)"""
    for at, name, long in notes: song.add(voice(hz(name), long * song.step * length), bar * 16 + at, gain, pan)

THEME = [[(0, "D4", 4), (4, "F4", 2), (6, "G4", 2), (8, "A4", 6), (14, "G4", 2)], [(0, "F4", 4), (4, "E4", 2), (6, "D4", 2), (8, "E4", 4), (12, "C4", 4)],
         [(0, "D4", 4), (4, "F4", 2), (6, "G4", 2), (8, "A4", 4), (12, "C5", 4)], [(0, "A4", 6), (6, "G4", 2), (8, "A4", 8)],
         [(0, "A#4", 4), (4, "A4", 2), (6, "G4", 2), (8, "F4", 4), (12, "G4", 4)], [(0, "A4", 4), (4, "F4", 4), (8, "D4", 4), (12, "F4", 4)],
         [(0, "G4", 4), (4, "F4", 2), (6, "E4", 2), (8, "F4", 4), (12, "E4", 4)], [(0, "D4", 16)]]
ROAD = ["Dm", "C", "Dm", "F", "Gm", "Dm", "C", "Dm"]

def music_menu():
    s = Song(84, 16)
    for b in range(16):
        r = CH[ROAD[b % 8]]
        for k, (n, o) in enumerate(((r[0], 3), (r[1], 3), (r[2], 4), (r[3], 4), (r[1], 4), (r[3], 4), (r[2], 4), (r[1], 3))): s.add(pluck(hz(n + str(o)), 1.6, .45, 1.7), b * 16 + k * 2, .33 if k else .5, -.25)
        s.add(bowed(low(r[0], 2), s.step * 17), b * 16, .14, .1); s.add(bowed(low(r[1], 3), s.step * 17), b * 16, .07, .3)
        if b >= 8: tune(s, THEME[b % 8], b, lambda f, d: bowed(f, d, .5), .12, .2, 1.05)
        elif b % 2: s.add(ring([hz(r[3] + "5"), hz(r[3] + "5") * 2], 1.6, 3), b * 16 + 8, .1, .4)
    return s.done(.35)

def base(s, b, r, pattern):
    for k in pattern: s.add(pluck(low(r[0] if k % 8 else r[0], 2), .5, .7, 5), b * 16 + k, .42, -.1)

def music_horde():
    s = Song(116, 16)
    for b in range(16):
        r = CH[(ROAD + ["Dm", "Bb", "C", "Dm", "Gm", "Bb", "A", "Dm"])[b]]
        for k in range(8): s.add(pluck(hz((r[0], r[1], r[2], r[1], r[3], r[1], r[2], r[1])[k] + str((3, 3, 4, 3, 4, 3, 4, 3)[k])), .7, .6, 3.2), b * 16 + k * 2, .3, -.35)
        base(s, b, r, (0, 6, 8, 12)); s.add(bowed(low(r[0], 2), s.step * 17, .7), b * 16, .13)
        for k in (0, 8): s.add(drum(58, .45, .2), b * 16 + k, .55)
        for k in (4, 12): s.add(clap(.12, 1500, 6000, 38), b * 16 + k, .1, .2)
        if b >= 8: tune(s, THEME[b % 8] if b < 15 else [(0, "D4", 16)], b, lambda f, d: horn(f, d), .1, .3, 1.0)
        elif b in (3, 7): tune(s, THEME[b], b, lambda f, d: pluck(f * 2, d + .5, .5, 2.2), .2, .4)
    return s.done()

def music_horde_high():
    """Laid over music_horde when the screen is full: same length, same beat."""
    s = Song(116, 16)
    for b in range(16):
        r = CH[(ROAD + ["Dm", "Bb", "C", "Dm", "Gm", "Bb", "A", "Dm"])[b]]
        for k in (0, 3, 6, 8, 10, 11, 14): s.add(drum(72 if k in (3, 6, 11, 14) else 50, .4, .45), b * 16 + k, .7 if k in (0, 8) else .42, .25 if k % 2 else -.15)
        for k in range(0, 16, 2): s.add(clap(.07, 4000, 11000, 60), b * 16 + k, .12 if k % 4 else .2, .3)
        for k in range(16): s.add(bowed(low(r[0] if k % 4 else r[1], 3), s.step * 1.4, .9) * .8, b * 16 + k, .09 if k % 4 else .15, -.3)
        if b % 4 == 3:
            for k in (8, 10, 12, 13, 14, 15): s.add(drum(95, .25, .5), b * 16 + k, .4, .1)
    return s.done(.15)

def music_boss():
    s = Song(138, 16)
    road = ["Dm", "Dm", "Bb", "A", "Dm", "Gm", "Bb", "A"] * 2
    cry = [[(0, "D4", 6), (6, "C#4", 2), (8, "D4", 4), (12, "F4", 4)], [(0, "E4", 6), (6, "F4", 2), (8, "D4", 8)], [(0, "F4", 6), (6, "E4", 2), (8, "F4", 4), (12, "A#4", 4)], [(0, "A4", 12), (12, "G4", 4)],
           [(0, "A4", 6), (6, "G#4", 2), (8, "A4", 4), (12, "D5", 4)], [(0, "A#4", 6), (6, "A4", 2), (8, "G4", 8)], [(0, "F4", 4), (4, "G4", 4), (8, "A#4", 4), (12, "D5", 4)], [(0, "C#5", 16)]]
    for b in range(16):
        r = CH[road[b]]
        for k in (0, 3, 6, 8, 11, 14): s.add(drum(46 if k in (0, 8) else 66, .45, .5), b * 16 + k, .8 if k in (0, 8) else .5, .2 if k in (3, 11) else -.1)
        for k in (4, 12): s.add(clap(.16, 900, 6000, 24), b * 16 + k, .32)
        for k in range(16): s.add(bowed(low(r[0] if k % 8 not in (3, 6) else r[3], 2 if k % 2 == 0 else 3), s.step * 1.5, .95), b * 16 + k, .15 if k % 4 else .24, -.25)
        s.add(horn(low(r[0], 2), s.step * 15), b * 16, .22); s.add(horn(low(r[1], 2), s.step * 15), b * 16, .13, .2)
        if b >= 4: tune(s, cry[b % 8], b, lambda f, d: horn(f, d), .17, .15, 1.0)
        if b >= 12: tune(s, cry[b % 8], b, lambda f, d: bowed(f * 2, d, .7), .08, -.3, 1.0)
        if b % 8 == 7:
            for k in range(8, 16): s.add(drum(110 - 4 * k, .25, .5), b * 16 + k, .45, .2)
    return s.done(.18)

@fx
def maul():
    # The great axe meets somebody: the blow itself, wood and bone giving way, and a low tail that is felt more than heard.
    crack = [(clap(.05, 700, 4200, 75), .012 + .021 * i, .5 - .07 * i) for i in range(4)]
    return room(over((sweep(165, 40, .5, .4) * decay(.5, 8), 0, 1.1), (band(noise(.22), 120, 1300) * decay(.22, 22), 0, .9), (ring([236, 377, 610], .3, 17), .004, .3), *crack), .35, .18, 70, 1600)
@fx
def stomp():
    # He comes down: the ground gives, stones fall back, and it rolls away.
    fall = [(clap(.06, 250, 1700, 60), .28 + .075 * i + .02 * (i % 3), .24 - .022 * i) for i in range(8)]
    return room(over((sweep(125, 27, .9, .4) * decay(.9, 5), 0, 1.2), (band(noise(.9), 45, 900) * decay(.9, 7), 0, 1), (clap(.12, 500, 3200, 42), 0, .55), (band(noise(1.2), 30, 260) * decay(1.2, 3.2), .05, .7), *fall), .7, .25, 50, 1300)
@fx
def gather():
    # Down on his haunches: leather and iron creak, his breath goes in, and the strain rises until he lets go.
    s = .46; up = np.linspace(0, 1, int(SR * s)) ** 1.6
    creak = [(clap(.03, 500, 2600, 120), .05 + .07 * i, .16 + .05 * i) for i in range(5)]
    return fade(over((band(noise(s), 60, 420) * up, 0, 1.1), (sweep(46, 96, s, 1.5) * up, 0, .9), (band(noise(s), 900, 3200) * up ** 2.5, 0, .3), (sweep(120, 44, .2, .4) * decay(.2, 20), 0, .7), *creak), .004, .05)
@fx
def conjure():
    # He draws it in: voices of glass climb and the air thickens, until the rock is there.
    s = .62; up = np.linspace(0, 1, int(SR * s)) ** 1.5
    bells = [(ring([f, f * 2.01], .5, 7) * .5, .07 * i, .16 + .05 * i) for i, f in enumerate([392, 523, 659, 784, 1047, 1318])]
    return room(over((sweep(110, 520, s, 1.6) * up, 0, .5), (band(noise(s), 500, 4200) * up ** 2, 0, .5), (band(noise(s), 60, 300) * up, 0, .9), *bells), .5, .3, 200, 7000)
@fx
def meteor():
    # A hill falls on them: the crack of it, the weight, fire that rushes out, and stones coming down again.
    fall = [(clap(.05, 300, 2200, 70), .3 + .06 * i + .025 * (i % 3), .2 - .018 * i) for i in range(9)]
    roar = band(noise(1.1), 180, 2600) * np.minimum(t(1.1) / .05, 1) * decay(1.1, 4.5)
    return room(over((sweep(150, 26, 1.0, .35) * decay(1.0, 4.6), 0, 1.25), (band(noise(.8), 45, 1100) * decay(.8, 8), 0, 1), (clap(.14, 700, 5200, 36), 0, .7), (roar, .04, .5), *fall), .8, .28, 50, 1700)
@fx
def tread(): return sweep(92, 40, .2, .5) * decay(.2, 20) + band(noise(.2), 70, 520) * decay(.2, 28) * .7

MUSIC = {f.__name__: f for f in (music_menu, music_horde, music_horde_high, music_boss)}

def save(name, x, peak, quality):
    x = np.asarray(x, float); x = x / np.abs(x).max() * peak
    if x.ndim == 1: x = fade(x, .001, .02)
    tmp = os.path.join(OUT, name + ".wav")
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", str(quality), os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(tmp)

if __name__ == "__main__":
    only = sys.argv[1] if len(sys.argv) > 1 else ""; os.makedirs(OUT, exist_ok=True)
    for name, f in FX.items():
        if only in name: save(name, light(np.asarray(f(), float)), .8, 3)
    for name, f in MUSIC.items():
        if only in name: save(name, f(), .85, 3)
