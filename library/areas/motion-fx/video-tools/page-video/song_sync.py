#!/usr/bin/env python3
"""Snow Bells, written to the picture: a cosy winter cue whose two big hits land on two picture frames.
Only the game's own synth instruments (the synth folder's music.py): original, no voice, safe off Roblox.

The method (use it for any cut):
  1. Measure two frames on the built picture: the first bright frame of the camera flash and the frame the last
     title letter lands on (README, "Measure").
  2. Put a whole number of bars between them. bar = (hit - flash) / 30 / bars seconds, tempo = 240 / bar. Pick the
     bar count that gives 110 to 130 BPM. No picture is changed to fit the music.
  3. "V" bars count from the first full bar: flash = V4 beat 0, title hit = V(4 + bars) beat 0. One pickup bar sits
     before V0, so the song time of picture frame 0 is T0 = 5 bars - flash / 30.
  4. Things that are off the beat grid (look changes, each title letter landing) are placed by frame with at_frame.
The arrangement below is the r14 one (band stops a beat before the flash, soft music box bars after it for the cat
hotel, full band, then riser and roll into the title). For a cut with other scenes, copy this file and change the
bar roles; keep steps 1 to 4.

Run: python3 song_sync.py SYNC.txt OUT.wav      (SYNC.txt: see r14/sync.txt)
Environment: SYNTH_DIR (folder holding music.py; default: assets/*/audio/synth in this repo).
"""

import os
import sys
import tempfile
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[5]
sys.path.insert(0, os.environ.get("SYNTH_DIR") or str(sorted(ROOT.glob("assets/*/audio/synth"))[0]))
import music as m  # noqa: E402

FPS = 30
SYNC = {w[0]: [float(v) for v in w[1:]] for w in (line.split("#")[0].split() for line in
        Path(sys.argv[1]).read_text().splitlines()) if w}
FLASH, HIT, OUTRO, END_FRAME = (int(SYNC[k][0]) for k in ("flash", "hit", "outro", "end"))
N = int(SYNC["bars"][0])     # whole bars between the flash and the title hit
LOOKS = [int(v) for v in SYNC.get("looks", [])]
BAR = (HIT - FLASH) / FPS / N
BPM = 240 / BAR
T0 = 5 * BAR - FLASH / FPS   # song time at picture frame 0 (inside the pickup bar)
BARS = N + 10                # the Song wraps: leave silent bars after the ring out
LETTER_GAP, LETTER_FALL = 0.08, 0.32  # titleanim.py: seconds between letters, fall time (a letter lands 41.67% in)
TITLE_START = SYNC["title"][0]  # seconds into the outro when the first letter starts to fall (titleanim.py START)


def clap(seed: int) -> np.ndarray:
    a = m.noise_hit(seed, 0.18, 900, 4000, 0.001, 0.05)
    b = np.concatenate([np.zeros(int(0.011 * m.SR)), m.noise_hit(seed + 1, 0.17, 900, 4000, 0.001, 0.04)])
    n = min(len(a), len(b))
    return a[:n] + 0.8 * b[:n]


def hat(seed: int, open_: bool = False) -> np.ndarray:
    return m.noise_hit(seed, 0.25 if open_ else 0.06, 6000, 14000, 0.001, 0.08 if open_ else 0.015)


def big_kick() -> np.ndarray:
    t = m.seconds(0.5)
    f = 45 + 70 * np.exp(-t / 0.025)
    return np.sin(2 * np.pi * np.cumsum(f) / m.SR) * np.exp(-t / 0.18)


def synth_bass(hold: float, f: float) -> np.ndarray:
    t = m.seconds(hold + 0.08)
    saw = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 8))
    env = np.clip(t / 0.005, 0, 1) * np.exp(-t / 0.35)
    return m.release(m.lowpass(saw * env, 900), hold, 0.06)


def riser(beats: float, beat: float, seed: int) -> np.ndarray:
    d = beats * beat
    t = m.seconds(d)
    x = m.bandpass(np.random.default_rng(seed).standard_normal(len(t)), 1500, 9000)
    return x / (np.max(np.abs(x)) + 1e-9) * (t / d) ** 2


def sleigh(seed: int, gain: float = 1.0) -> np.ndarray:
    return m.noise_hit(seed, 0.09, 7000, 15000, 0.001, 0.03) * gain


def build(tmp: Path) -> np.ndarray:
    s = m.Song(BPM, 4, seed=1216, bars=BARS)
    assert N == 7, "the bar roles below are written for 7 bars between the hits: copy and rework them"
    b = s.beat

    def put(stem, x, v, beat, **kw):  # v = picture bar, -1 is the pickup bar
        s.put(stem, x, v + 1, beat, **kw)

    def at_frame(stem, x, frame, **kw):  # place on a picture frame, off the grid
        s.put(stem, x, 0, (frame / FPS + T0) / b, loose=0, **kw)

    chords_of = {"C": ("C2", "E4 G4 C5"), "Am": ("A1", "E4 A4 C5"), "F": ("F1", "F4 A4 C5"), "G": ("G1", "D4 G4 B4")}
    tunes = {
        "C": "0 0 0.5 E5; 0 0.5 0.5 G5; 0 1 1 C6; 0 2 0.5 B5; 0 2.5 0.5 G5; 0 3 1 E5",
        "Am": "0 0 0.5 E5; 0 0.5 0.5 A5; 0 1 1 C6; 0 2 0.5 E6; 0 2.5 0.5 D6; 0 3 1 C6",
        "F": "0 0 0.5 F5; 0 0.5 0.5 A5; 0 1 1 C6; 0 2 0.5 F6; 0 2.5 0.5 E6; 0 3 1 C6",
        "G": "0 0 1 D6; 0 1 0.5 B5; 0 1.5 0.5 G5; 0 2 1 B5; 0 3 0.5 D6; 0 3.5 0.5 G6",
    }
    prog = ["C", "Am", "F", "G", "C", "Am", "F", "G", "C", "F", "G"]  # V0..V10, then the title hit on C
    drums, bass, chords, lead, fx = s.stem(), s.stem(), s.stem(), s.stem(), s.stem()
    build_up = s.stem()  # the riser has its own stem so it cannot push the sleigh bells down
    SOFT, ROLL, END = (4, 5), 10, 11

    # pickup: sleigh bells, two kicks and a four note run up to the tune
    for beat in (1.5, 2, 2.5, 3, 3.5):
        put(fx, sleigh(int(beat * 10), 1.0 if beat % 1 else 0.6), -1, beat, pan=0.35, loose=0.004)
    for beat in (2, 3):
        put(drums, big_kick(), -1, beat, gain=0.9, loose=0)
    for i, name in enumerate(("G4", "A4", "C5", "D5")):
        f = m.note(name)
        put(lead, m.pluck(0.5 * b, f, 40 + i, bright=0.85, ring=1.2) * 0.8, -1, 2 + 0.5 * i, pan=0.1)
        put(lead, m.glock(f) * 0.3, -1, 2 + 0.5 * i, pan=0.25)

    for v, name in enumerate(prog):
        root, voicing = chords_of[name]
        notes = m.chord(voicing)
        soft, roll = v in SOFT, v == ROLL
        stop = 3.0 if v == 3 else 99.0  # the band stops one beat before the flash
        first = 1.0 if v == 4 else 0.0  # the flash hit owns V4 beat 0
        for k in range(4):
            if not first <= k < stop:
                continue
            if roll:  # the pulse carries on under the roll, no clap
                put(drums, big_kick(), v, k, gain=0.9, loose=0)
                if k == 3:
                    put(drums, big_kick(), v, 3.5, gain=0.8, loose=0)
            elif soft:
                if k in (0, 2):
                    put(drums, big_kick(), v, k, gain=0.5, loose=0)
            else:
                put(drums, big_kick(), v, k, gain=0.9, loose=0)
                if k in (1, 3):
                    put(drums, clap(v * 8 + k), v, k, pan=0.05, gain=0.6, loose=0.002)
        for i in range(8):
            beat = i * 0.5
            if not first <= beat < stop:
                continue
            if soft and i % 2:
                continue
            put(fx, sleigh(v * 32 + i, (1.0 if i % 2 else 0.6) * (0.6 if soft else 1.0)), v, beat, pan=0.35,
                loose=0.004)
            if v >= 6 and not roll and i % 2:
                put(drums, hat(v * 16 + i), v, beat, pan=-0.2, gain=0.35, loose=0.002)
        if v >= 8 and not roll:  # cat swap: sixteenth hats lift it
            for i in range(16):
                if i % 2:
                    put(drums, hat(900 + v * 16 + i), v, i * 0.25, pan=-0.25, gain=0.2, loose=0.002)
        for k in range(8):
            beat = k * 0.5
            if not first <= beat < stop:
                continue
            if soft:
                if k in (0, 4):
                    put(bass, synth_bass(b * 1.6, m.note(root)), v, beat, gain=0.6, loose=0)
            else:
                put(bass, synth_bass(b * 0.42, m.note(root) * (2 if k % 2 else 1)), v, beat, gain=0.85, loose=0)
            if k % 2 and not roll:
                for i, f in enumerate(notes):
                    put(chords, m.pluck(0.25, f, v * 64 + k * 4 + i, bright=0.7, ring=0.8) * (0.35 if soft else 0.6),
                        v, beat, pan=-0.3 + 0.3 * i, loose=0.003)
        for _, beat, length, f in m.melody(tunes[name]):
            if not first <= beat < stop or (roll and beat >= 2.5):
                continue
            if soft:  # hotel: music box and bells only
                put(lead, m.music_box(f) * 0.55, v, beat, pan=0.1)
                put(lead, m.glock(f) * 0.25, v, beat, pan=0.25)
            else:
                put(lead, m.pluck(length * b, f, int(f * 7 + v), bright=0.85, ring=1.2) * 0.8, v, beat, pan=0.1)
                put(lead, m.glock(f) * (0.45 if v >= 6 else 0.3), v, beat, pan=0.25)

    # two soft ticks with the camera's red light, then the flash hit
    for beat, name in ((3.0, "D6"), (3.5, "G6")):
        put(lead, m.music_box(m.note(name)) * 0.5, 3, beat, pan=0.2, loose=0)
    for f in m.chord("C3 G3 C4 E4 G4 C5"):
        put(chords, m.pluck(1.2, f, int(f), bright=0.9, ring=2.0), 4, 0.0, gain=0.8, loose=0)
    put(drums, big_kick(), 4, 0.0, gain=1.1, loose=0)
    put(drums, m.noise_hit(901, 1.2, 3000, 14000, 0.001, 0.45), 4, 0.0, gain=0.5, loose=0)
    put(bass, synth_bass(b * 0.9, m.note("C2")), 4, 0.0, gain=1.0, loose=0)
    for i, name in enumerate(("C6", "E6", "G6", "C7")):
        put(lead, m.glock(m.note(name)) * 0.5, 4, 0.25 * i, pan=0.3, loose=0)

    # the band comes back with a soft crash; a bell on each look change
    put(drums, m.noise_hit(902, 0.9, 4000, 14000, 0.001, 0.3), 6, 0.0, gain=0.3, loose=0)
    for frame, name in zip(LOOKS, ("A6", "B6", "D7", "E7")):
        at_frame(lead, m.glock(m.note(name)) * 0.5, frame, pan=-0.25)
        at_frame(drums, hat(700 + frame, open_=True), frame, pan=0.3, gain=0.3)

    # outro: riser from the cut, roll, a bell as each letter lands, the big hit with the last letter
    hit_beats = (HIT - OUTRO) / FPS / b
    at_frame(build_up, riser(hit_beats, b, 77), OUTRO)
    for i in range(2, 16):
        put(drums, m.noise_hit(500 + i, 0.12, 1200, 6000, 0.001, 0.04), ROLL, i * 0.25, gain=0.25 + 0.07 * i,
            loose=0)
    for k, name in enumerate(("B5", "C6", "D6", "E6", "F6", "G6", "A6", "B6")):
        land = OUTRO + (TITLE_START + LETTER_GAP * k + 0.4167 * LETTER_FALL) * FPS + 0.5
        at_frame(lead, m.glock(m.note(name)) * (0.3 + 0.03 * k), land, pan=-0.3 + 0.08 * k)
    for f in m.chord("C2 C3 G3 C4 E4 G4 C5 E5"):
        put(chords, m.pluck(3.0, f, int(f * 3), bright=0.9, ring=3.5), END, 0.0, gain=0.8, loose=0)
    put(drums, big_kick(), END, 0.0, gain=1.2, loose=0)
    put(drums, m.noise_hit(950, 2.5, 3000, 14000, 0.001, 0.8), END, 0.0, gain=0.55, loose=0)
    put(bass, synth_bass(2.0, m.note("C2")), END, 0.0, gain=1.1, loose=0)
    put(lead, m.glock(m.note("C7")) * 0.5, END, 0.0, pan=0.3, loose=0)
    for i, name in enumerate(("G6", "C7", "E7", "G7", "C8")):
        put(lead, m.glock(m.note(name)) * 0.4, END, 0.5 + 0.25 * i, pan=0.3)
    put(chords, m.strings(3.8, m.chord("C3 G3 C4 E4 G4"), 1300) * 0.9, END, 0.0, gain=0.9, loose=0)
    for i, name in enumerate(("E6", "G6", "C7", "E7", "G7", "C7")):
        put(lead, m.glock(m.note(name)) * 0.3, END, 4 + 0.5 * i, pan=-0.2 + 0.1 * i)
    for i in range(7):
        put(fx, sleigh(990 + i, 0.8 - 0.1 * i), END, 0.5 * i, pan=0.35, loose=0)
    return m.blend({"lead": (lead, -21, 0.3), "chords": (chords, -24, 0.25), "bass": (bass, -23, 0.03),
                    "drums": (drums, -20, 0.06), "fx": (fx, -27, 0.2), "build": (build_up, -25, 0.15)}, 1216, tmp)


if __name__ == "__main__":
    out = Path(sys.argv[2])
    with tempfile.TemporaryDirectory() as d:
        x = build(Path(d))
        a = int(round(T0 * m.SR))
        x = x[a: a + int(round(END_FRAME / FPS * m.SR))].copy()
        fade = int(1.2 * m.SR)
        x[-fade:] *= np.linspace(1, 0, fade)[:, None]
        m.write_wav(out, x)
    print(f"{out}  {len(x) / m.SR:.3f} s  bpm {BPM:.2f}  bar {BAR:.4f} s  title start {TITLE_START:.3f} s")
