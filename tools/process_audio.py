#!/usr/bin/env python3
"""Process picked audio candidates into game-ready files.

Usage (from project root):
    python tools/process_audio.py                 # process everything in audio/_picked/
    python tools/process_audio.py --src audio/_picked --dst audio --dry-run

Input layout (copy your favourites here, keep the category folder names):
    audio/_picked/sfx/<paper|plastic|metal|glass|fabric|wood_ceramic>/*.{wav,ogg,mp3,flac}
    audio/_picked/bgm/*
    audio/_picked/ambient/*     (file stem should be the track_id, e.g. amb_vinyl_tick.mp3)

Output:
    audio/sfx/<material>/<name>.wav   16-bit 44.1kHz mono-preserved, silence trimmed, -3 dBFS peak-normalised
    audio/bgm/<name>.ogg              loudnorm to -16 LUFS
    audio/ambient/<name>.ogg          loudnorm to -20 LUFS (sits under BGM)

Requires ffmpeg on PATH. Source files are never modified.
"""
from __future__ import annotations

import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

MATERIALS = ("paper", "plastic", "metal", "glass", "fabric", "wood_ceramic")
EXTS = {".wav", ".ogg", ".mp3", ".flac", ".m4a", ".aif", ".aiff"}

# Trim leading + trailing silence (reverse trick for the tail).
SILENCE_TRIM = (
    "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.02,"
    "areverse,"
    "silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.05,"
    "areverse"
)


def run(cmd: list[str]) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True)


def peak_db(src: Path, filt: str) -> float | None:
    """Measure peak level after the trim filter so we can normalise to a target."""
    r = run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(src), "-af", f"{filt},volumedetect", "-f", "null", "-"])
    m = re.search(r"max_volume:\s*(-?[\d.]+) dB", r.stderr)
    return float(m.group(1)) if m else None


def process_sfx(src: Path, dst: Path, target_peak: float = -3.0) -> bool:
    peak = peak_db(src, SILENCE_TRIM)
    if peak is None:
        return False
    gain = target_peak - peak
    # Short fade-in/out to avoid clicks (areverse trick since length is unknown after trim).
    af = f"{SILENCE_TRIM},afade=t=in:d=0.003,areverse,afade=t=in:d=0.01,areverse,volume={gain:.2f}dB"
    dst.parent.mkdir(parents=True, exist_ok=True)
    r = run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(src),
             "-af", af, "-ar", "44100", "-c:a", "pcm_s16le", str(dst)])
    return r.returncode == 0


def process_stream(src: Path, dst: Path, lufs: float) -> bool:
    """BGM / ambient: loudness-normalise only (no trimming, to keep loop points intact)."""
    dst.parent.mkdir(parents=True, exist_ok=True)
    r = run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(src),
             "-af", f"loudnorm=I={lufs}:TP=-1.5:LRA=11", "-ar", "44100",
             "-c:a", "libvorbis", "-q:a", "5", str(dst)])
    return r.returncode == 0


def clean_name(p: Path) -> str:
    return re.sub(r"[^a-z0-9_]+", "_", p.stem.lower()).strip("_")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--src", default="audio/_picked", type=Path)
    ap.add_argument("--dst", default="audio", type=Path)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--bgm-lufs", type=float, default=-16.0)
    ap.add_argument("--ambient-lufs", type=float, default=-20.0)
    a = ap.parse_args()

    if not shutil.which("ffmpeg"):
        print("ffmpeg not found on PATH", file=sys.stderr)
        return 1
    if not a.src.is_dir():
        print(f"source folder not found: {a.src}", file=sys.stderr)
        return 1

    jobs: list[tuple[str, Path, Path]] = []
    for m in MATERIALS:
        for f in sorted((a.src / "sfx" / m).glob("*")):
            if f.suffix.lower() in EXTS:
                jobs.append(("sfx", f, a.dst / "sfx" / m / f"{clean_name(f)}.wav"))
    for kind in ("bgm", "ambient"):
        for f in sorted((a.src / kind).glob("*")):
            if f.suffix.lower() in EXTS:
                jobs.append((kind, f, a.dst / kind / f"{clean_name(f)}.ogg"))

    if not jobs:
        print("nothing to process")
        return 0

    fail = 0
    for kind, src, dst in jobs:
        print(f"[{kind}] {src} -> {dst}")
        if a.dry_run:
            continue
        if kind == "sfx":
            ok = process_sfx(src, dst)
        else:
            ok = process_stream(src, dst, a.bgm_lufs if kind == "bgm" else a.ambient_lufs)
        if not ok:
            print(f"  FAILED: {src}", file=sys.stderr)
            fail += 1
    print(f"done: {len(jobs) - fail}/{len(jobs)} ok")
    return 1 if fail else 0


if __name__ == "__main__":
    sys.exit(main())
