"""Writes the game's own music: eleven-godot/music/menu.wav, match.wav and crowd.wav.

Two original pieces built on one tune: a slow harbour waltz for the menus and the map, and
the same tune in an easy four for the matches. A match can last, so that one is calm and leaves
the tune out half the time. crowd.wav is the football ground on top of it, in step with it:
drums, the stand clapping, brass and singing. The game only turns it up when something happens
(see sound.gd). No steady noise, only short hits, so nothing hisses. All loop without
a seam, because every tail and echo wraps round to the start.
Run: python tools/music/music.py
"""
import wave
from pathlib import Path
import numpy as np

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "eleven-godot" / "music"
CHORDS = {"G": [55, 59, 62, 67], "Em": [52, 59, 64, 67], "C": [48, 60, 64, 67], "D": [50, 57, 62, 66],
          "Am": [45, 57, 60, 64], "Bm": [47, 59, 62, 66], "Cm": [48, 60, 63, 67]}


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


class Song:
    def __init__(self, beats, bpm):
        self.beat = 60.0 / bpm
        self.n = round(beats * self.beat * RATE)
        self.dry = np.zeros((self.n, 2))

    def add(self, at, sound, vol, pan=0.0):
        """Adds a sound at a beat. What runs past the end comes in at the start."""
        i = (round(at * self.beat * RATE) + np.arange(len(sound))) % self.n
        self.dry[i, 0] += sound * vol * np.sqrt((1 - pan) / 2)
        self.dry[i, 1] += sound * vol * np.sqrt((1 + pan) / 2)

    def save(self, name, wet):
        # A small wooden room, wrapped round the loop.
        rng = np.random.default_rng(7)
        t = np.arange(int(1.3 * RATE)) / RATE
        mix = self.dry.copy()
        for ch in range(2):
            room = np.convolve(rng.standard_normal(len(t)) * np.exp(-5.0 * t), np.ones(14) / 14, "same")
            room /= np.sqrt((room ** 2).sum())
            mix[:, ch] += wet * np.fft.irfft(np.fft.rfft(self.dry[:, ch]) * np.fft.rfft(room, self.n), self.n)
        mix *= .72 / np.abs(mix).max()
        OUT.mkdir(exist_ok=True)
        with wave.open(str(OUT / name), "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes((mix * 32767).round().astype("<i2").tobytes())
        print(name, "%.1f s" % (self.n / RATE))


def tone(note, length, partials, attack, decay, release=.08, vibrato=0.0):
    """partials: [(multiple, level)]. Higher partials die faster, like a real string."""
    t = np.arange(int((length + release) * RATE)) / RATE
    phase = 2 * np.pi * hz(note) * t + vibrato * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t * 3)
    out = sum(v * np.sin(m * phase) * np.exp(-decay * (1 + .55 * (m - 1)) * t)
              for m, v in partials if hz(note) * m < 7000)
    return out * np.minimum(1, t / attack) * np.clip((length + release - t) / release, 0, 1)


def pluck(note, length=1.6):
    return tone(note, length, [(1, 1), (2, .5), (3, .26), (4, .12), (5, .06)], .004, 2.6)


def keys(note, length):
    return tone(note, max(length, .5) + .5, [(1, 1), (2, .22), (3, .1), (4, .03)], .012, 1.5, .25)


def squeeze(note, length):
    a = [tone(note + d, length, [(1, .6), (2, .3), (3, .2), (4, .09), (5, .05)], .16, .02, .3) for d in (-.05, .05)]
    return a[0] + a[1]


def whistle(note, length):
    return tone(note, length * .92, [(1, 1), (2, .1), (3, .04)], .03, .25, .07, .05)


def bass(note, length):
    return tone(note, length, [(1, 1), (2, .35), (3, .1)], .008, 1.6, .1)


def kick():
    t = np.arange(int(.22 * RATE)) / RATE
    return np.sin(2 * np.pi * (52 * t + 2.4 * (1 - np.exp(-32 * t)))) * np.exp(-17 * t) * np.minimum(1, t / .002)


def block(note=84):
    return tone(note, .09, [(1, 1), (2.7, .3)], .001, 38, .02)


def drum():
    """A big supporters' drum: the kick with a skin you can hear on small speakers."""
    k = kick()
    skin = tone(50, .16, [(1, .5), (1.6, .35), (2.3, .2)], .001, 16, .03)
    k[:len(skin)] += skin[:len(k)]
    return k


def burst(low, high, length, decay, seed):
    """A short hit of noise between two frequencies."""
    n = int(length * RATE)
    spec = np.fft.rfft(np.random.default_rng(seed).standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    spec *= np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(low * high)) / np.log(high / low) * 2) ** 2)
    out = np.fft.irfft(spec, n)
    t = np.arange(n) / RATE
    return out / np.abs(out).max() * np.exp(-decay * t) * np.minimum(1, t / .001) * np.clip((length - t) / .02, 0, 1)


def snare(seed):
    hit = burst(700, 3800, .16, 26, seed) * .6
    return hit + tone(55, .14, [(1, .6), (1.6, .3)], .001, 24, .02)[:len(hit)]


def claps(seed):
    """A stand clapping: many hands, not quite together."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(.24 * RATE))
    for k in range(14):
        i = int(rng.uniform(0, .035) * RATE)
        one = burst(700, 2600, .13, 42, seed * 100 + k) * rng.uniform(.5, 1)
        out[i:i + len(one)] += one
    return out / np.abs(out).max()


def brass(note, length):
    soft = tone(note, length * .9, [(1, 1), (2, .7), (3, .45)], .03, .5, .07, .02)
    edge = tone(note, length * .9, [(4, .34), (5, .24), (6, .15), (7, .09)], .06, .5, .07, .02)
    return (soft + edge) * .6


def crowd(note, length):
    """People singing "oh": eight voices a little out of tune and time, shaped like the vowel."""
    rng = np.random.default_rng(note)
    late = int(.05 * RATE)
    out = np.zeros(int((length + .16) * RATE) + 2 * late)
    for _ in range(8):
        n = note + rng.normal(0, .16)
        f = hz(n)
        parts = [(m, (np.exp(-((m * f - 480) / 190) ** 2) + .5 * np.exp(-((m * f - 850) / 170) ** 2) + .06) / m ** .3)
                 for m in range(1, 13)]
        one = tone(n, length * .95, parts, .07, 0, .14, .25)
        i = int(rng.uniform(0, 1) * late)
        out[i:i + len(one)] += one[:len(out) - i]
    return out / 8


# One bar per entry: (note, beats). 0 is a rest.
WALTZ_A = [[(71, 1.5), (74, .5), (71, 1)], [(67, 2), (71, 1)], [(72, 1.5), (71, .5), (69, 1)], [(69, 3)],
           [(71, 1.5), (74, .5), (79, 1)], [(76, 2), (74, 1)], [(72, 1), (71, 1), (69, 1)], [(66, 2), (69, 1)],
           [(71, 1.5), (74, .5), (71, 1)], [(74, 2), (78, 1)], [(76, 1.5), (74, .5), (72, 1)], [(75, 2), (72, 1)],
           [(71, 1), (74, 1), (71, 1)], [(69, 1.5), (71, .5), (69, 1)], [(67, 3)], [(0, 3)]]
WALTZ_B = [[(76, 1), (79, 1), (76, 1)], [(78, 2), (74, 1)], [(74, 1), (71, 1), (74, 1)], [(76, 3)],
           [(76, 1), (79, 1), (76, 1)], [(78, 1.5), (76, .5), (78, 1)], [(79, 3)], [(74, 2), (71, 1)],
           [(72, 1), (76, 1), (72, 1)], [(74, 2), (69, 1)], [(71, 1), (74, 1), (71, 1)], [(67, 2), (71, 1)],
           [(72, 1.5), (71, .5), (72, 1)], [(75, 2), (72, 1)], [(71, 2), (67, 1)], [(69, 3)]]
CH_A = "G Em C D G Em Am D G Bm C Cm G D G G".split()
CH_B = "C D Bm Em C D G G Am D Bm Em C Cm G D".split()

# The same tune in four, with skips.
FOUR_A = [[(71, 1), (71, .5), (74, 1), (71, .5), (67, 1)], [(67, 1), (71, .5), (74, .5), (71, 2)],
          [(72, 1), (72, .5), (71, 1), (69, .5), (67, 1)], [(69, 3), (0, 1)],
          [(71, 1), (71, .5), (74, 1), (79, .5), (79, 1)], [(76, 1), (79, .5), (76, .5), (74, 2)],
          [(72, .5), (71, .5), (69, 1), (72, .5), (71, .5), (69, 1)], [(66, 1), (69, 1), (74, 2)]]
FOUR_A2 = FOUR_A[:4] + [[(71, 1), (71, .5), (74, 1), (79, .5), (79, 1)], [(76, 1), (79, .5), (76, .5), (72, 2)],
                        [(71, .5), (74, .5), (71, .5), (69, .5), (66, 1), (69, 1)], [(67, 3), (0, 1)]]
FOUR_B = [[(76, 1.5), (79, .5), (76, 1), (72, 1)], [(78, 1.5), (76, .5), (74, 2)],
          [(74, 1.5), (78, .5), (74, 1), (71, 1)], [(76, 3), (0, 1)],
          [(76, 1.5), (79, .5), (76, 1), (72, 1)], [(78, 1), (78, .5), (76, .5), (78, 1), (81, 1)],
          [(79, 3), (0, 1)], [(74, 1), (71, 1), (69, 2)]]
CH_FA = "G Em C D G Em Am D".split()
CH_FA2 = "G Em C D G C D G".split()
CH_FB = "C D Bm Em C D G D".split()


def tune(song, bars, start, size, voice, vol, pan=0.0, shift=0):
    for b, bar in enumerate(bars):
        assert abs(sum(d for _, d in bar) - size) < 1e-6, (b, bar)
        at = start + b * size
        for note, d in bar:
            if note:
                song.add(at, voice(note + shift, d * song.beat), vol, pan)
            at += d


def menu():
    s = Song(48 * 3, 96)
    chords = CH_A + CH_B + CH_A
    for b, name in enumerate(chords):
        c = CHORDS[name]
        at = b * 3
        s.add(at, bass(c[0] - 12 if c[0] > 47 else c[0], 2.4 * s.beat), .5)
        for k, (note, beat) in enumerate([(c[1], 0), (c[2], 1), (c[3], 1.5), (c[2], 2), (c[1] + 12, 2.5)]):
            s.add(at + beat, pluck(note), .2 if k else .24, -.35)
        if b >= 16: # the squeezebox joins from the middle part
            for note in c[1:]:
                s.add(at, squeeze(note, 2.9 * s.beat), .035, .4)
    tune(s, WALTZ_A, 0, 3, keys, .42, .15)
    tune(s, WALTZ_B, 48, 3, keys, .4, .15)
    tune(s, WALTZ_A, 96, 3, whistle, .2, .1, 12)
    s.save("menu.wav", .28)


MATCH_BPM = 116
CH_MATCH = CH_FA + CH_FA2 + CH_FB + CH_FA2


def match():
    """Two minutes: tune, no tune, tune, no tune... never the same instrument twice in a row."""
    s = Song(64 * 4, MATCH_BPM)
    for b, name in enumerate(CH_MATCH * 2):
        c = CHORDS[name]
        at = b * 4
        part = b // 8
        low = c[0] - 12 if c[0] > 47 else c[0]
        for beat, note in [(0, low), (2, low + 7)] if part % 2 == 0 else [(0, low), (1.5, low), (2, low + 7), (3.5, low)]:
            s.add(at + beat, bass(note, .8 * s.beat), .4)
        if part in (1, 6): # picked, one string at a time
            for k, note in enumerate([c[1], c[2], c[3], c[2], c[1] + 12, c[3], c[2], c[3]]):
                s.add(at + k * .5, pluck(note, .9), .17, -.35)
        else: # softly strummed on the off-beats
            for beat in (.5, 1.5, 2.5, 3.5):
                for k, note in enumerate(c[1:]):
                    s.add(at + beat + k * .03, pluck(note + 12 * (part in (3, 5)), .4), .08, -.35)
        if part in (3, 4, 6):
            for note in c[1:]:
                s.add(at, squeeze(note, 3.8 * s.beat), .028, .4)
        if part not in (0, 6):
            s.add(at, kick(), .3)
            s.add(at + 3, block(79), .05, .5)
    tune(s, FOUR_A, 0, 4, keys, .3, .1)
    tune(s, FOUR_B, 64, 4, keys, .28, .1)
    tune(s, FOUR_A, 128, 4, lambda n, d: pluck(n, d + .8), .34, .15)
    tune(s, FOUR_A2, 160, 4, whistle, .12, .1, 12)
    tune(s, FOUR_A2, 224, 4, keys, .28, .1)
    s.save("match.wav", .24)


def crowd_layer():
    """Half as long as the match song and on the same chords, so it fits wherever that is."""
    s = Song(32 * 4, MATCH_BPM)
    for b, name in enumerate(CH_MATCH):
        c = CHORDS[name]
        at = b * 4
        part = b // 8 # drums and claps, brass, the crowd sings, everyone
        for beat in (0, 1.5, 2) if part != 2 else (0, 1, 2, 3):
            s.add(at + beat, drum(), .75)
        for beat, vol in [(1, .66), (3, .66), (1.75, .22), (2.5, .26), (3.75, .26)]:
            s.add(at + beat, snare(b % 4 * 9 + int(beat * 4)), vol, .1)
        if b % 8 == 7: # a roll into the next part
            for k in range(8):
                s.add(at + 2 + k * .25, snare(50 + k), .25 + .05 * k, .1)
        if b % 2 == 1: # clap, clap, clap-clap-clap
            for k, beat in enumerate((0, 1, 2, 2.5, 3)):
                s.add(at + beat, claps(b * 5 + k), .6, -.15)
        if part in (1, 3):
            for beat in (0, 1.5) if b % 2 == 0 else (0, 2.5, 3):
                for note in c[1:]:
                    s.add(at + beat, brass(note, .3 * s.beat + .06), .07, .45)
    tune(s, FOUR_A2, 32, 4, brass, .24, .1)
    tune(s, FOUR_B, 64, 4, crowd, .72, -.1, -12)
    tune(s, FOUR_B, 64, 4, crowd, .36, .3)
    tune(s, FOUR_A2, 96, 4, brass, .2, .1)
    tune(s, FOUR_A2, 96, 4, crowd, .65, -.2, -12)
    s.save("crowd.wav", .16)


if __name__ == "__main__":
    menu()
    match()
    crowd_layer()
