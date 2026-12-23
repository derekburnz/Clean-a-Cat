#!/usr/bin/env python3
"""Synthesizes Clean a Cat's wash song: the upbeat track that plays while the player washes a cat (issue 4021).

Run from the repo root:  python assets/clean-a-cat/audio/synth/wash_music.py [--preview DIR]

  WashA  "Bubble Rush"  C major, 122 BPM: plucked tune with glockenspiel, bouncy synth bass, kick, claps, sleigh bells

Derek, 2026-12-22: "make it more upbeat like the homepage video". The store page video's song is Snow Bells
(library/areas/motion-fx/video-tools/page-video/song_sync.py), written to that picture and 27 s long. This is its tune,
chords and band made into a whole song that loops: 48 bars (94 s) in six parts of eight bars, so one wash rarely hears
the same part twice. It opens with the full band on beat one, because a wash starts at once. Every note is ours,
played on music.py's instruments, and every tail wraps around the end, so the loop is seamless.
Output (overwritten): assets/clean-a-cat/audio/music/CleanACat_Music_WashA.ogg (stereo, 48 kHz, about -18 LUFS, like
the spa songs, so the change of song is a change of mood, not of volume). Fixed seeds and a bitexact encode give a
byte-identical file on every run. Needs numpy and ffmpeg. Check with .claude/skills/audio-pipeline/scripts/audio_gate.py.
"""

from __future__ import annotations

import argparse
import sys
import tempfile
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import music as m  # noqa: E402  (the shared instruments, room and mixing)

SR = m.SR
BPM = 122
PART = 8  # bars in a part

CHORDS = {  # bass root, the chord the guitar plays on the off beats
    "C": ("C2", "E4 G4 C5"), "Am": ("A1", "E4 A4 C5"), "F": ("F1", "F4 A4 C5"), "G": ("G1", "D4 G4 B4"),
    "Em": ("E2", "E4 G4 B4"),
}

# The page video's four bars, then an answer that comes back down.
TUNE_A = ("C Am F G C Am F G",
          "0 0 0.5 E5; 0 0.5 0.5 G5; 0 1 1 C6; 0 2 0.5 B5; 0 2.5 0.5 G5; 0 3 1 E5;"
          "1 0 0.5 E5; 1 0.5 0.5 A5; 1 1 1 C6; 1 2 0.5 E6; 1 2.5 0.5 D6; 1 3 1 C6;"
          "2 0 0.5 F5; 2 0.5 0.5 A5; 2 1 1 C6; 2 2 0.5 F6; 2 2.5 0.5 E6; 2 3 1 C6;"
          "3 0 1 D6; 3 1 0.5 B5; 3 1.5 0.5 G5; 3 2 1 B5; 3 3 0.5 D6; 3 3.5 0.5 G6;"
          "4 0 0.5 E6; 4 0.5 0.5 D6; 4 1 1 C6; 4 2 0.5 G5; 4 2.5 0.5 C6; 4 3 1 E6;"
          "5 0 0.5 E6; 5 0.5 0.5 D6; 5 1 1 C6; 5 2 0.5 A5; 5 2.5 0.5 C6; 5 3 1 E6;"
          "6 0 0.5 F6; 6 0.5 0.5 E6; 6 1 1 C6; 6 2 1 A5; 6 3 1 C6;"
          "7 0 0.5 B5; 7 0.5 0.5 C6; 7 1 1 D6; 7 2 1 G5; 7 3 0.5 A5; 7 3.5 0.5 B5")
TUNE_B = ("Am F C G Am F G G",
          "0 0 1.5 C6; 0 1.5 0.5 A5; 0 2 1 E5; 0 3 1 A5;"
          "1 0 1.5 C6; 1 1.5 0.5 A5; 1 2 1 F5; 1 3 1 A5;"
          "2 0 1.5 G5; 2 1.5 0.5 E5; 2 2 1 C6; 2 3 1 G5;"
          "3 0 1 B5; 3 1 0.5 G5; 3 1.5 0.5 B5; 3 2 2 D6;"
          "4 0 1 E6; 4 1 0.5 C6; 4 1.5 0.5 A5; 4 2 1 C6; 4 3 1 E6;"
          "5 0 1 F6; 5 1 0.5 C6; 5 1.5 0.5 A5; 5 2 1 C6; 5 3 1 A5;"
          "6 0 0.5 B5; 6 0.5 0.5 C6; 6 1 1 D6; 6 2 1 B5; 6 3 1 G5;"
          "7 0 0.5 D6; 7 0.5 0.5 D6; 7 1 1 D6; 7 2 1.5 G6")
TUNE_C = ("F G Em Am F G C G",
          "0 0 2 A5; 0 2 1 C6; 0 3 1 F6; 1 0 2 D6; 1 2 1 B5; 1 3 1 G5;"
          "2 0 1 G5; 2 1 1 B5; 2 2 2 E6; 3 0 3 C6; 3 3 1 A5;"
          "4 0 1 A5; 4 1 1 C6; 4 2 1 F6; 4 3 1 E6; 5 0 1.5 D6; 5 1.5 0.5 B5; 5 2 1 G5; 5 3 1 B5;"
          "6 0 2 C6; 6 2 2 E6; 7 0 3 D6")

# (tune, who plays it, how busy the drums are: 0 soft, 1 full, 2 full with quick hats)
PARTS = [(TUNE_A, "pluck", 1), (TUNE_B, "marimba", 1), (TUNE_A, "bright", 2),
         (TUNE_C, "box", 0), (TUNE_B, "pluck", 2), (TUNE_A, "bright", 2)]


def clap(seed: int) -> np.ndarray:
    a = m.noise_hit(seed, 0.18, 900, 4000, 0.001, 0.05)
    b = np.concatenate([np.zeros(int(0.011 * SR)), m.noise_hit(seed + 1, 0.17, 900, 4000, 0.001, 0.04)])
    n = min(len(a), len(b))
    return a[:n] + 0.8 * b[:n]


def hat(seed: int) -> np.ndarray:
    return m.noise_hit(seed, 0.06, 6000, 14000, 0.001, 0.015)


def sleigh(seed: int) -> np.ndarray:
    return m.noise_hit(seed, 0.09, 7000, 15000, 0.001, 0.03)


def big_kick() -> np.ndarray:
    t = m.seconds(0.5)
    f = 45 + 70 * np.exp(-t / 0.025)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.18)


def synth_bass(hold: float, f: float) -> np.ndarray:
    t = m.seconds(hold + 0.08)
    saw = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 8))
    env = np.clip(t / 0.005, 0, 1) * np.exp(-t / 0.35)
    return m.release(m.lowpass(saw * env, 900), hold, 0.06)


def wash_a(tmp: Path) -> np.ndarray:
    s = m.Song(BPM, 4, seed=4021, bars=PART * len(PARTS))
    b = s.beat
    drums, bass, chords, lead, bells = s.stem(), s.stem(), s.stem(), s.stem(), s.stem()
    for part, ((names, text), voice, busy) in enumerate(PARTS):
        tune = m.melody(text)
        soft = busy == 0
        for k_bar, name in enumerate(names.split()):
            bar = part * PART + k_bar
            root, voicing = CHORDS[name]
            notes = m.chord(voicing)
            fill = k_bar == PART - 1  # the last bar of a part leads into the next
            for k in range(4):
                if not soft or k in (0, 2):
                    s.put(drums, big_kick(), bar, k, gain=0.55 if soft else 0.9, loose=0)
                if k in (1, 3):
                    s.put(drums, clap(bar * 8 + k), bar, k, pan=0.05, gain=0.3 if soft else 0.6, loose=0.002)
            for i in range(8):
                s.put(bells, sleigh(bar * 32 + i) * ((1.0 if i % 2 else 0.6) * (0.6 if soft else 1.0)), bar, i * 0.5,
                      pan=0.35, loose=0.004)
                if busy and i % 2:
                    s.put(drums, hat(bar * 16 + i), bar, i * 0.5, pan=-0.2, gain=0.35, loose=0.002)
                if soft:
                    if i in (0, 4):
                        s.put(bass, synth_bass(b * 1.6, m.note(root)), bar, i * 0.5, gain=0.7, loose=0)
                else:  # root and octave in turn: the bounce
                    s.put(bass, synth_bass(b * 0.42, m.note(root) * (2 if i % 2 else 1)), bar, i * 0.5, gain=0.85,
                          loose=0)
                if i % 2:
                    for n, f in enumerate(notes):
                        s.put(chords, m.pluck(0.25, f, bar * 64 + i * 4 + n, bright=0.7, ring=0.8)
                              * (0.4 if soft else 0.6), bar, i * 0.5, pan=-0.3 + 0.3 * n, loose=0.003)
            if busy == 2:
                for i in range(1, 16, 2):
                    s.put(drums, hat(9000 + bar * 16 + i), bar, i * 0.25, pan=-0.25, gain=0.2, loose=0.002)
            if fill:
                for i in range(8, 16):
                    s.put(drums, m.noise_hit(500 + bar * 16 + i, 0.12, 1200, 6000, 0.001, 0.04), bar, i * 0.25,
                          gain=0.12 + 0.035 * (i - 8), loose=0)
            for t_bar, beat, length, f in tune:
                if t_bar != k_bar:
                    continue
                if voice == "box":
                    s.put(lead, m.music_box(f) * 0.6, bar, beat, pan=0.1)
                    s.put(lead, m.glock(f) * 0.2, bar, beat, pan=0.25)
                elif voice == "marimba":
                    s.put(lead, m.marimba(f, 0.9), bar, beat, pan=0.1)
                    s.put(lead, m.glock(f) * 0.15, bar, beat, pan=0.25)
                else:
                    s.put(lead, m.pluck(length * b, f, int(f * 7 + bar), bright=0.85, ring=1.2) * 0.8, bar, beat, pan=0.1)
                    s.put(lead, m.glock(f) * (0.4 if voice == "bright" else 0.25), bar, beat, pan=0.25)
        # a soft crash on the first beat of each full part
        if not soft:
            s.put(drums, m.noise_hit(902 + part, 0.9, 4000, 14000, 0.001, 0.3), part * PART, 0.0, gain=0.25, loose=0)
    return m.blend({"lead": (lead, -20, 0.3), "chords": (chords, -24, 0.25), "bass": (bass, -23, 0.03),
                    "drums": (drums, -21, 0.06), "bells": (bells, -31, 0.2)}, 4021, tmp)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--preview", help="folder for a listening mp3 of the whole song")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as tmpdir:
        tmp = Path(tmpdir)
        x = wash_a(tmp)
        wav = tmp / "WashA.wav"
        m.write_wav(wav, x)
        out = m.ROOT / "music" / "CleanACat_Music_WashA.ogg"
        m.encode(wav, out, ["-c:a", "libvorbis", "-q:a", "5"])
        print(f"wash_music: {out.name}  {len(x) / SR:.1f} s")
        if args.preview:
            folder = Path(args.preview)
            folder.mkdir(parents=True, exist_ok=True)
            m.encode(wav, folder / "clean-a-cat-wash-song.mp3", ["-c:a", "libmp3lame", "-q:a", "2"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
