#!/usr/bin/env python3
"""Mix for a video cut: song + sound effects, then a look-ahead limiter with no delay (ceiling -2 dBFS).
Run: python3 mix.py MUSIC.wav SFX.wav OUT.wav [gain dB, default 2]
"""
import sys
import wave

import numpy as np
from scipy.ndimage import gaussian_filter1d, minimum_filter1d


def read(p):
    w = wave.open(p)
    assert w.getframerate() == 48000 and w.getnchannels() == 2
    return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").reshape(-1, 2) / 32768


mu, fx = read(sys.argv[1]), read(sys.argv[2])
n = min(len(mu), len(fx))
x = (mu[:n] + fx[:n]) * 10 ** ((float(sys.argv[4]) if len(sys.argv) > 4 else 2.0) / 20)
ceil = 10 ** (-2.0 / 20)
peak = np.abs(x).max(1)
g = np.minimum(1.0, ceil / np.maximum(peak, 1e-9))
g = minimum_filter1d(g, 481)            # hold the dip 5 ms each side of a peak
g = np.minimum(g, gaussian_filter1d(g, 96))  # smooth, centred: no time shift
x *= g[:, None]
print(f"limited samples {np.mean(g < 0.999) * 100:.2f}%  deepest {20 * np.log10(g.min()):.1f} dB  "
      f"peak {20 * np.log10(np.abs(x).max()):.2f} dBFS")
with wave.open(sys.argv[3], "wb") as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
    w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
