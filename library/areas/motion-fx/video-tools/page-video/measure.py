#!/usr/bin/env python3
"""Find the frames sound must land on, from the built picture (30 fps).
Prints every cut or sudden change (frame-to-frame difference) and every brightness jump (a camera flash).

Run: python3 measure.py VIDEO.mp4 [FROM TO]     limit the report to a frame range
     python3 measure.py VIDEO.mp4 sheet FROM TO STEP OUT.jpg   numbered frame sheet to look at an action
The frame printed is the first frame that shows the change: put the sound on that frame (seconds = frame / 30).
"""
import re
import subprocess
import sys

video = sys.argv[1]
if len(sys.argv) > 2 and sys.argv[2] == "sheet":
    a, b, step, out = int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6]
    n = len(range(a, b + 1, step))
    cols = min(6, n)
    vf = (f"select='between(n,{a},{b})*not(mod(n-{a},{step}))',scale=384:216,"
          f"drawtext=text='%{{expr\\:{a}+n*{step}}}':fontsize=24:fontcolor=yellow:box=1:boxcolor=black@0.7:x=4:y=4,"
          f"tile={cols}x{-(-n // cols)}")
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", video, "-vf", vf, "-fps_mode", "passthrough",
                    "-frames:v", "1", out], check=True)
    sys.exit(0)
lo, hi = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 10 ** 9)


def stat(vf: str) -> list[float]:
    r = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-i", video, "-vf",
                        f"scale=320:180,format=gray,{vf}signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-",
                        "-f", "null", "-"], check=True, capture_output=True, text=True).stdout
    return [float(v) for v in re.findall(r"YAVG=([\d.]+)", r)]


luma, diff = stat(""), stat("tblend=all_mode=difference,")
for i in range(1, len(luma)):
    if not lo <= i <= hi:
        continue
    d = diff[i - 1] if i - 1 < len(diff) else 0.0
    if luma[i] - luma[i - 1] > 15:
        print(f"frame {i:4d}  {i / 30:7.3f} s  brightness jump {luma[i - 1]:.0f} to {luma[i]:.0f} (a flash, or a cut to a brighter shot)")
    elif d > 6:
        print(f"frame {i:4d}  {i / 30:7.3f} s  cut or big change ({d:.1f})")
    elif d > 1.2 and d > 2.5 * max(0.3, sum(diff[max(0, i - 6): i - 1]) / 5):
        print(f"frame {i:4d}  {i / 30:7.3f} s  small change ({d:.1f})")
