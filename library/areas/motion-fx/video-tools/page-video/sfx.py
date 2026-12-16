#!/usr/bin/env python3
"""Sound effects track for a video cut: the game's own sounds, placed on picture frames, kept gentle.
Reads an events file (see r14/sfx.txt) and the game's .ogg files, writes a 48 kHz stereo WAV as long as the picture.

Run: python3 sfx.py EVENTS.txt FRAMES OUT.wav [MUSIC.wav]
  FRAMES     length of the picture in 30 fps frames
  MUSIC.wav  optional: prints each effect's level against the music in the same quarter second
Environment: AUDIO_DIR (folder holding sfx/ and ui/; default: assets/*/audio in this repo).
"""

import os
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

SR, FPS = 48000, 30
ROOT = Path(__file__).resolve().parents[5]
AUDIO = Path(os.environ["AUDIO_DIR"]) if "AUDIO_DIR" in os.environ else sorted(ROOT.glob("assets/*/audio"))[0]
_cache: dict[str, np.ndarray] = {}


def load(name: str) -> np.ndarray:
    if name not in _cache:
        folder = "ui" if name.startswith("Ui_") else "sfx"
        path = sorted((AUDIO / folder).glob(f"*_{name}.ogg"))[0]
        raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", str(path), "-f", "f32le", "-ar", str(SR),
                              "-ac", "2", "-"], check=True, capture_output=True).stdout
        _cache[name] = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
    return _cache[name]


def pitched(x: np.ndarray, rate: float) -> np.ndarray:
    if rate == 1.0:
        return x
    t = np.arange(int(len(x) / rate)) * rate
    return np.stack([np.interp(t, np.arange(len(x)), x[:, c]) for c in range(2)], axis=1)


def build(events: Path, frames: int) -> tuple[np.ndarray, list[tuple[float, str]]]:
    out = np.zeros((int(frames / FPS * SR), 2))
    placed: list[tuple[float, str]] = []

    def add(frame: float, x: np.ndarray, gain_db: float, pan: float = 0.0) -> None:
        a = int(round(frame / FPS * SR))
        x = x[: max(0, len(out) - a)]
        angle, g = (pan + 1) * np.pi / 4, 10 ** (gain_db / 20) * np.sqrt(2)
        out[a: a + len(x), 0] += x[:, 0] * g * np.cos(angle)
        out[a: a + len(x), 1] += x[:, 1] * g * np.sin(angle)

    rng = np.random.default_rng(14)
    for line in events.read_text().splitlines():
        w = line.split("#")[0].split()
        if not w:
            continue
        if w[0] == "loop":  # loop FROM TO sound gain pitch
            a, b = float(w[1]), float(w[2])
            loop = pitched(load(w[3]), float(w[5]))
            n = int((b - a) / FPS * SR)
            bed = np.tile(loop, (n // len(loop) + 1, 1))[:n].copy()
            fade = int(0.08 * SR)
            bed[:fade] *= np.linspace(0, 1, fade)[:, None]
            bed[-fade:] *= np.linspace(1, 0, fade)[:, None]
            add(a, bed, float(w[4]))
            placed.append((a + 10, w[3]))
        elif w[0] == "pops":  # pops FROM TO gain
            f = float(w[1]) + 4
            while f < float(w[2]) - 3:
                add(f, pitched(load(f"Sfx_BubblePop_{rng.integers(1, 4)}"), rng.uniform(0.92, 1.08)), float(w[3]),
                    rng.uniform(-0.3, 0.3))
                f += rng.uniform(7, 12)
        else:  # frame sound gain pitch pan
            add(float(w[0]), pitched(load(w[1]), float(w[3])), float(w[2]), float(w[4]))
            placed.append((float(w[0]), w[1]))
    return out, placed


if __name__ == "__main__":
    x, placed = build(Path(sys.argv[1]), int(sys.argv[2]))
    with wave.open(sys.argv[3], "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    print(f"{sys.argv[3]}  {len(x) / SR:.3f} s  peak {20 * np.log10(np.abs(x).max()):.1f} dBFS")
    if len(sys.argv) > 4:
        m = wave.open(sys.argv[4])
        mu = np.frombuffer(m.readframes(m.getnframes()), dtype="<i2").reshape(-1, 2) / 32768
        rms = lambda y: 20 * np.log10(np.sqrt((y ** 2).mean()) + 1e-9)  # noqa: E731
        for frame, name in sorted(placed):
            a, d = int(frame / FPS * SR), int(0.25 * SR)
            print(f"  frame {frame:5.0f} {name:18s} sfx {rms(x[a:a + d]):6.1f}  music {rms(mu[a:a + d]):6.1f}  "
                  f"diff {rms(x[a:a + d]) - rms(mu[a:a + d]):6.1f} dB")
