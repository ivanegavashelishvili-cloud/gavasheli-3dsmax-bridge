#!/usr/bin/env python3
"""Find the sun in an equirectangular HDRI and say how much of the light it carries.

Usage:
    python3 hdri_sun.py sky.hdr [--target-az 120] [--calib-offset 0 --calib-sign 1]

Reads .hdr (and .exr when OpenCV has EXR enabled). Output:
  sun_u            horizontal position of the sun, 0 = left edge, 1 = right edge of the image
  sun_elev_deg     sun elevation above the horizon
  sun_share_pct    share of the upper hemisphere's energy inside the sun disc region
  character        "strong sun" (> 25 %), "hazy sun" (8-25 %), "overcast" (< 8 %)
  image_az_deg     sun azimuth in image terms: (sun_u - 0.5) * 360, 0 = image centre

uAngle: Corona's CoronaBitmap.uAngle rotates the spherical map around the vertical axis. The
mapping between image azimuth and scene azimuth depends on Corona's convention, so it is calibrated
once per machine with --calib-offset/--calib-sign (store them in the project doc):
    uAngle = (calib_sign * (target_az - image_az) + calib_offset) mod 360
Calibration: render a 600 px clay test with uAngle from offset 0 / sign 1, measure the actual sun
azimuth from the shadow direction (or the sun patch position), then set
    calib_offset = observed error in degrees; flip calib_sign if the error grows when target_az grows.
"""
import argparse
import math
import os
import sys

os.environ.setdefault("OPENCV_IO_ENABLE_OPENEXR", "1")
import cv2  # noqa: E402
import numpy as np  # noqa: E402


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("hdri")
    ap.add_argument("--target-az", type=float, help="scene azimuth (deg, CCW from +X, as window_directions.ms prints) where the sun should be")
    ap.add_argument("--calib-offset", type=float, default=None)
    ap.add_argument("--calib-sign", type=float, default=1.0)
    a = ap.parse_args()

    img = cv2.imread(a.hdri, cv2.IMREAD_ANYDEPTH | cv2.IMREAD_COLOR)
    if img is None:
        raise SystemExit(f"cannot read {a.hdri} (EXR needs OpenCV built with OpenEXR; try the .hdr version)")
    img = img.astype(np.float32)
    h, w = img.shape[:2]
    if w > 2048:
        k = 2048.0 / w
        img = cv2.resize(img, (2048, int(h * k)), interpolation=cv2.INTER_AREA)
        h, w = img.shape[:2]
    lum = 0.0722 * img[..., 0] + 0.7152 * img[..., 1] + 0.2126 * img[..., 2]

    upper = lum[: h // 2]
    # solid-angle weight per row for an equirectangular map
    rows = np.arange(h // 2)
    lat = (0.5 - (rows + 0.5) / h) * math.pi
    wgt = np.cos(lat)[:, None]
    energy = upper * wgt

    # sun = centroid of the brightest 0.02 % of upper-hemisphere pixels
    thr = max(float(np.quantile(upper, 0.9998)), 0.5 * float(upper.max()))
    mask = upper >= thr
    ys, xs = np.nonzero(mask)
    vals = upper[mask]
    # handle wrap-around at the seam with a circular mean
    ang = xs / w * 2 * math.pi
    cx = math.atan2((np.sin(ang) * vals).sum(), (np.cos(ang) * vals).sum())
    sun_u = (cx / (2 * math.pi)) % 1.0
    sun_v = float((ys * vals).sum() / vals.sum()) / h
    elev = (0.5 - sun_v) * 180.0

    # energy in a 6 deg radius disc around the sun
    yy, xx = np.mgrid[0 : h // 2, 0:w]
    lon = (xx + 0.5) / w * 2 * math.pi
    latg = (0.5 - (yy + 0.5) / h) * math.pi
    slon = sun_u * 2 * math.pi
    slat = math.radians(elev)
    cosd = np.sin(latg) * math.sin(slat) + np.cos(latg) * math.cos(slat) * np.cos(lon - slon)
    disc = cosd >= math.cos(math.radians(6.0))
    share = 100.0 * energy[disc].sum() / max(energy.sum(), 1e-9)
    if share > 25:
        character = "strong sun (crisp patches; rotate carefully)"
    elif share > 8:
        character = "hazy sun (soft patches)"
    else:
        character = "overcast (direction matters little; use it for soft light)"
    image_az = (sun_u - 0.5) * 360.0

    print(f"file          {a.hdri}  ({w}x{h} analysed)")
    print(f"sun_u         {sun_u:.4f}")
    print(f"sun_elev_deg  {elev:.1f}")
    print(f"sun_share_pct {share:.1f}  -> {character}")
    print(f"image_az_deg  {image_az:.1f}")
    if share <= 8:
        print("note: no dominant sun; the position above is the brightest sky area, rotation matters little")
    if elev < 3:
        print("note: sun at or below the horizon; treat as dusk/overcast")
    if a.target_az is not None:
        off = a.calib_offset if a.calib_offset is not None else 0.0
        u_angle = (a.calib_sign * (a.target_az - image_az) + off) % 360.0
        tag = "" if a.calib_offset is not None else "  (UNCALIBRATED: verify with one clay test)"
        print(f"uAngle        {u_angle:.1f}{tag}")


if __name__ == "__main__":
    sys.exit(main())
