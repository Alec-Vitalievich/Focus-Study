#!/usr/bin/env python3
"""Makes the background sounds in Artwork/Sounds loop without a seam. Needs ffmpeg.

    python3 Tools/sounds.py recording.ogg rain 72 33 -26

Takes 33 seconds from second 72, fades the last 3 into the first 3 and brings the loudness to -26 LUFS.
The result is IMA4 in a CAF file: AAC adds a little silence at the ends, which would be heard on every turn.
"""
import pathlib, re, subprocess, sys

FADE, RATE, PEAK = 3, 44100, -3

def ffmpeg(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-y", *args], check=True, capture_output=True, text=True).stderr

def main():
    source, name = sys.argv[1:3]
    start, length, loud = map(float, sys.argv[3:6])
    out = pathlib.Path(__file__).parent.parent / "Artwork/Sounds" / (name + ".caf")
    out.parent.mkdir(exist_ok=True)
    # IMA4 packs 64 samples at a time.
    keep = int((length - FADE) * RATE) // 64 * 64
    first, fade = int(start * RATE), FADE * RATE
    # What follows the loop fades out over its beginning, so the end runs straight into the start.
    loop = (f"[0:a]highpass=f=50,aresample={RATE},aformat=channel_layouts=stereo,asplit=2[a][b];"
            f"[a]atrim=start_sample={first}:end_sample={first + keep},asetpts=N/SR/TB,afade=t=in:ss=0:ns={fade}:curve=qsin[body];"
            f"[b]atrim=start_sample={first + keep}:end_sample={first + keep + fade},asetpts=N/SR/TB,afade=t=out:ss=0:ns={fade}:curve=qsin[tail];"
            "[body][tail]amix=inputs=2:duration=first:normalize=0")
    heard = ffmpeg("-i", source, "-filter_complex", loop + ",ebur128", "-f", "null", "-")
    level = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", heard)[-1])
    ffmpeg("-i", source, "-filter_complex", f"{loop},volume={loud - level:.2f}dB,alimiter=limit={10 ** (PEAK / 20):.3f}:level=false:attack=2:release=60:latency=true",
           "-map_metadata", "-1", "-c:a", "adpcm_ima_qt", str(out))
    print(f"{out.name}: {level} LUFS, changed by {loud - level:.1f} dB, {keep / RATE:.1f} s, {out.stat().st_size // 1024} KB")

main()
