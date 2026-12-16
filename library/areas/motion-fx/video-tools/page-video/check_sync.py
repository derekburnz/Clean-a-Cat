#!/usr/bin/env python3
"""Check a finished video's sound against its sync file: where the two big hits really start in the mp4 (AAC can
shift sound), the loudness and the true peak. Run it on the file you send, not on the WAV.

Run: python3 check_sync.py VIDEO.mp4 SYNC.txt
Good: both hits within 0.005 s of their frame, loudness about -16 LUFS, true peak under -1 dBFS.
"""
import re
import subprocess
import sys

import numpy as np

SR = 48000
raw = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", sys.argv[1], "-vn", "-f", "f32le", "-ar", str(SR),
                      "-ac", "1", "-"], check=True, capture_output=True).stdout
m = np.frombuffer(raw, dtype=np.float32).astype(np.float64)
sync = {w[0]: w[1:] for w in (line.split("#")[0].split() for line in open(sys.argv[2])) if w}
ok = True
for key in ("flash", "hit"):
    t = int(sync[key][0]) / 30
    a, step = int((t - 0.05) * SR), SR // 1000
    r = [np.sqrt((m[a + i * step: a + (i + 2) * step] ** 2).mean()) for i in range(100)]
    onset = next(((a + i * step) / SR for i in range(20, 100) if r[i] > 2.5 * np.mean(r[i - 20: i])), None)
    good = onset is not None and abs(onset - t) <= 0.005
    ok &= good
    print(f"{key:5s} frame {sync[key][0]} = {t:.4f} s, sound starts {onset if onset is None else round(onset, 4)}"
          f"  {'ok' if good else 'OFF'}")
log = subprocess.run(["ffmpeg", "-nostdin", "-nostats", "-i", sys.argv[1], "-af", "ebur128=peak=true", "-f", "null",
                      "-"], capture_output=True, text=True).stderr[-600:]
print("loudness", re.search(r"I:\s+(-?[\d.]+) LUFS", log).group(1), "LUFS, true peak",
      re.search(r"Peak:\s+(-?[\d.]+) dBFS", log).group(1), "dBFS")
sys.exit(0 if ok else 1)
