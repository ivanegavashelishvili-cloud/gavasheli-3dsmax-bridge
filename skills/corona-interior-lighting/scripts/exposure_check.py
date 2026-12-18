#!/usr/bin/env python3
"""Exposure check for interior test renders (display-referred PNG/JPG, 8 or 16 bit).

Usage:
    python3 exposure_check.py render1.png [render2.png ...] [--json]

For each image it reports:
  clipped_pct           pixels with any channel >= 0.98
  clipped_ex_blob_pct   clipped pixels outside the largest clipped blob (usually a window or lamp)
  crushed_pct           pixels with luma <= 0.02
  median_luma, mean_luma, p05, p95 (Rec.709 luma on encoded values, 0..1)
  wb_rb                 mean (R - B) on bright, low-saturation pixels (warm > 0, cool < 0)
  verdict               PASS or the list of failed gates

Gates (SKILL.md): clipped outside the main blob < 1 %, crushed < 2 %,
median 0.18-0.45, |wb_rb| <= 0.04 (a warm cast is allowed for evening shots with --evening).
"""
import argparse
import json
import sys

import cv2
import numpy as np


def load(path):
    img = cv2.imread(path, cv2.IMREAD_UNCHANGED)
    if img is None:
        raise SystemExit(f"cannot read {path}")
    if img.ndim == 2:
        img = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)
    if img.shape[2] == 4:
        img = img[:, :, :3]
    if img.dtype == np.uint8:
        scale = 255.0
    elif img.dtype == np.uint16:
        scale = 65535.0
    else:  # float images (EXR/HDR) are not display-referred
        raise SystemExit(f"{path}: float image; save the tone-mapped PNG/JPG instead")
    # downsample big renders for speed; statistics are area-based
    h, w = img.shape[:2]
    if max(h, w) > 1600:
        k = 1600.0 / max(h, w)
        img = cv2.resize(img, (int(w * k), int(h * k)), interpolation=cv2.INTER_AREA)
    rgb = img[:, :, ::-1].astype(np.float32) / scale
    return rgb


def analyse(path, evening=False):
    rgb = load(path)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
    n = luma.size

    clipped = (rgb.max(axis=2) >= 0.98)
    clipped_pct = 100.0 * clipped.sum() / n
    clipped_ex = clipped_pct
    blob_pct = 0.0
    if clipped.any():
        count, labels, stats, _ = cv2.connectedComponentsWithStats(clipped.astype(np.uint8), connectivity=8)
        if count > 1:
            largest = stats[1:, cv2.CC_STAT_AREA].max()
            blob_pct = 100.0 * largest / n
            clipped_ex = 100.0 * (clipped.sum() - largest) / n

    crushed_pct = 100.0 * (luma <= 0.02).sum() / n

    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    neutral = (luma > 0.6) & (luma < 0.97) & (sat < 0.15)
    wb_rb = float((r[neutral] - b[neutral]).mean()) if neutral.sum() > 50 else None

    med = float(np.median(luma))
    res = {
        "file": path,
        "size": f"{rgb.shape[1]}x{rgb.shape[0]}",
        "clipped_pct": round(clipped_pct, 2),
        "largest_clipped_blob_pct": round(blob_pct, 2),
        "clipped_ex_blob_pct": round(clipped_ex, 2),
        "crushed_pct": round(crushed_pct, 2),
        "median_luma": round(med, 3),
        "mean_luma": round(float(luma.mean()), 3),
        "p05": round(float(np.percentile(luma, 5)), 3),
        "p95": round(float(np.percentile(luma, 95)), 3),
        "wb_rb": None if wb_rb is None else round(wb_rb, 3),
    }

    fails = []
    if clipped_ex >= 1.0:
        fails.append("clipped outside main blob >= 1%")
    if crushed_pct >= 2.0:
        fails.append("crushed >= 2%")
    lo, hi = (0.18, 0.30) if evening else (0.18, 0.45)
    if med < lo:
        fails.append(f"median {med:.2f} < {lo} (too dark: roughly +{2.2 * np.log2(lo / max(med, 1e-3)):.1f} EV)")
    if med > hi:
        fails.append(f"median {med:.2f} > {hi} (too bright: roughly -{2.2 * np.log2(med / hi):.1f} EV)")
    if wb_rb is not None:
        if wb_rb < -0.04:
            fails.append(f"cool cast on whites (R-B {wb_rb:.3f}): lower white balance K")
        elif wb_rb > 0.04 and not evening:
            fails.append(f"warm cast on whites (R-B {wb_rb:.3f}): raise white balance K")
    res["verdict"] = "PASS" if not fails else fails
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+")
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--evening", action="store_true", help="evening/night targets: median 0.18-0.30, warm allowed")
    a = ap.parse_args()
    results = [analyse(f, a.evening) for f in a.files]
    if a.json:
        print(json.dumps(results, indent=2))
        return
    for r in results:
        print(f"== {r['file']} ({r['size']})")
        print(f"   clipped {r['clipped_pct']}%  (largest blob {r['largest_clipped_blob_pct']}%, outside it {r['clipped_ex_blob_pct']}%)")
        print(f"   crushed {r['crushed_pct']}%   median {r['median_luma']}  mean {r['mean_luma']}  p05 {r['p05']}  p95 {r['p95']}")
        print(f"   whites R-B {r['wb_rb']}")
        print(f"   verdict: {r['verdict'] if r['verdict'] == 'PASS' else '; '.join(r['verdict'])}")


if __name__ == "__main__":
    sys.exit(main())
