#!/usr/bin/env python3
"""音檔一鍵處理：切頭尾靜音 → 音量標準化 → 輸出遊戲用格式。

流程：
  1. 把挑好的候選檔複製到 audio/_selected/（保留 sfx/ bgm/ ambient/ 子資料夾）。
     例：audio/_selected/sfx/glass/cc0100_glass_01.ogg
  2. 執行  python tools/process_audio.py
  3. 輸出到 audio/（同樣的子資料夾結構）：
       sfx/**      -> .wav  (44.1kHz 16-bit PCM；切靜音；峰值標準化 -3 dBFS；5ms 淡入淡出防爆音)
       bgm/**      -> .ogg  (Vorbis q5；切頭尾靜音；響度 -18 LUFS)
       ambient/**  -> .ogg  (Vorbis q4；預設「不切」以保住循環點；響度 -24 LUFS)

只需要 ffmpeg（不需 pip 套件）。

用法：
  python tools/process_audio.py                       # 處理 audio/_selected/ 全部
  python tools/process_audio.py path/a.ogg path/b.wav # 只處理指定檔（路徑需含 sfx/bgm/ambient 其中之一）
  python tools/process_audio.py --dry-run             # 只列出會做什麼
  python tools/process_audio.py --src audio/_candidates --out /tmp/test   # 試跑整批候選到別處
  python tools/process_audio.py --trim-ambient        # ambient 也切靜音
  python tools/process_audio.py --silence-db -50      # 靜音門檻（預設 -45 dB）
"""
import argparse
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
AUDIO_EXT = {".wav", ".ogg", ".mp3", ".flac", ".m4a", ".aiff", ".aif"}
SFX_PEAK_DB = -3.0
BGM_LUFS = -18.0
AMB_LUFS = -24.0


def run(cmd, capture=False):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"{' '.join(map(str, cmd[:3]))} 失敗：\n{r.stderr.strip()[-600:]}")
    return r.stderr if capture else None


def ffmpeg(*args, capture=False):
    return run(["ffmpeg", "-hide_banner", "-nostdin", "-y", "-v", "error" if not capture else "info", *args], capture)


def trim_filter(db):
    """切掉開頭與結尾的靜音（結尾用 areverse 技巧）。"""
    one = f"silenceremove=start_periods=1:start_threshold={db}dB:start_silence=0.01"
    return f"{one},areverse,{one},areverse"


def peak_db(path, pre):
    out = ffmpeg("-i", str(path), "-af", f"{pre}volumedetect", "-f", "null", "-", capture=True)
    m = re.search(r"max_volume:\s*(-?[\d.]+) dB", out)
    return float(m.group(1)) if m else None


def loudnorm_filter(path, pre, target):
    """兩段式 loudnorm，量測後用實際數值校正（比單段準）。"""
    out = ffmpeg("-i", str(path), "-af", f"{pre}loudnorm=I={target}:TP=-1.5:LRA=11:print_format=json",
                 "-f", "null", "-", capture=True)
    j = json.loads(out[out.rindex("{"):out.rindex("}") + 1])
    return (f"loudnorm=I={target}:TP=-1.5:LRA=11:measured_I={j['input_i']}:measured_TP={j['input_tp']}"
            f":measured_LRA={j['input_lra']}:measured_thresh={j['input_thresh']}"
            f":offset={j['target_offset']}:linear=true")


def process(src, dst, kind, args):
    dst.parent.mkdir(parents=True, exist_ok=True)
    trim = kind in ("sfx", "bgm") or args.trim_ambient
    pre = (trim_filter(args.silence_db) + ",") if trim else ""
    if kind == "sfx":
        pk = peak_db(src, pre)
        gain = SFX_PEAK_DB - pk if pk is not None else 0.0
        af = f"{pre}volume={gain:.2f}dB,afade=t=in:d=0.005"
        af += ",areverse,afade=t=in:d=0.005,areverse"
        ffmpeg("-i", str(src), "-af", af, "-ar", "44100", "-c:a", "pcm_s16le", str(dst))
    else:
        target = BGM_LUFS if kind == "bgm" else AMB_LUFS
        af = f"{pre}{loudnorm_filter(src, pre, target)}"
        q = "5" if kind == "bgm" else "4"
        ffmpeg("-i", str(src), "-af", af, "-ar", "44100", "-c:a", "libvorbis", "-q:a", q, str(dst))


def kind_of(path, base):
    try:
        parts = path.relative_to(base).parts
    except ValueError:
        parts = path.parts
    for p in parts:
        if p in ("sfx", "bgm", "ambient"):
            return p, parts[parts.index(p):]
    return None, None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("files", nargs="*", help="指定檔案；省略則處理 --src 全部")
    ap.add_argument("--src", default=str(ROOT / "audio" / "_selected"))
    ap.add_argument("--out", default=str(ROOT / "audio"))
    ap.add_argument("--silence-db", type=float, default=-45.0)
    ap.add_argument("--trim-ambient", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    if not shutil.which("ffmpeg"):
        sys.exit("找不到 ffmpeg，請先安裝並加入 PATH（Windows：winget install Gyan.FFmpeg）。")

    src_base = Path(args.src)
    out_base = Path(args.out)
    files = [Path(f) for f in args.files] if args.files else \
        sorted(p for p in src_base.rglob("*") if p.suffix.lower() in AUDIO_EXT)
    if not files:
        sys.exit(f"{src_base} 內沒有音檔。請先把挑好的檔案複製進去（保留 sfx/bgm/ambient 子資料夾）。")

    ok = fail = 0
    for f in files:
        kind, rel = kind_of(f.resolve(), src_base.resolve())
        if not kind:
            print(f"略過（路徑缺 sfx/bgm/ambient）：{f}")
            continue
        dst = (out_base / Path(*rel)).with_suffix(".wav" if kind == "sfx" else ".ogg")
        if dst.resolve() == f.resolve():
            print(f"略過（輸入輸出相同）：{f}")
            continue
        print(f"[{kind}] {f.name} -> {dst.relative_to(out_base) if out_base in dst.parents else dst}")
        if args.dry_run:
            continue
        try:
            process(f, dst, kind, args)
            ok += 1
        except Exception as e:  # noqa: BLE001
            fail += 1
            print(f"  失敗：{e}")
    print(f"完成：{ok} 成功，{fail} 失敗。")
    sys.exit(1 if fail else 0)


if __name__ == "__main__":
    main()
