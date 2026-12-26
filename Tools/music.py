#!/usr/bin/env python3
"""Evens out the ballet recordings for Artwork/Music. Needs ffmpeg.

    python3 Tools/music.py recording.mp3 swan-lake

Trims the silence at both ends, brings the loudness towards -20 LUFS, holding back only the loudest moments,
and saves Artwork/Music/swan-lake.m4a. Then add it to tunes.json and CREDITS.md by hand.
"""
import json, pathlib, re, subprocess, sys

# HOLD is the most the loudest moments may be turned down, in dB.
LOUD, PEAK, HOLD = -20, -1.5, 5

def ffmpeg(*args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-y", *args], check=True, capture_output=True, text=True).stderr

def main():
    source, name = sys.argv[1:3]
    out = pathlib.Path(__file__).parent.parent / "Artwork/Music" / (name + ".m4a")
    out.parent.mkdir(exist_ok=True)
    trim = "silenceremove=start_periods=1:start_threshold=-55dB:start_silence=0.3"
    trim += ",areverse," + trim + ",areverse"
    heard = ffmpeg("-i", source, "-af", trim + ",loudnorm=print_format=json", "-f", "null", "-")
    level = json.loads(re.findall(r"\{[^{}]*\}", heard)[-1])
    gain = min(LOUD - float(level["input_i"]), PEAK + HOLD - float(level["input_tp"]))
    ffmpeg("-i", source, "-map", "0:a", "-map_metadata", "-1", "-af", f"{trim},volume={gain:.2f}dB,alimiter=limit={10 ** (PEAK / 20):.3f}:level=false:attack=5:release=80", "-ar", "44100", "-ac", "2",
           "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", str(out))
    print(f"{out.name}: {level['input_i']} LUFS, peak {level['input_tp']}, changed by {gain:.1f} dB, {out.stat().st_size // 1024} KB")

main()
