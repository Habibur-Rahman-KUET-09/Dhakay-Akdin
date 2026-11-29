#!/usr/bin/env python3
"""Cuts a turnaround sheet (a few views side by side on a plain light
background, made by an image AI for the game) into one picture per view on
white, at one scale, in tool/characters/ref/<name>_<view>.png: what the
ai3d workflow (file:front, file:side, file:back) and the characters
pipeline read.

    python3 tool/characters/cut_turnaround.py <sheet.png> <name> <views> [--wide] [--flip side]

views: what each figure on the sheet is, left to right, comma separated:
front, side (the left side: facing the picture's left), back, or skip.
--flip side: mirror that view (a side view facing right).
--wide: a square 1536 picture (vehicles, stalls) instead of 1024x1536.
"""
import argparse
import os
from collections import deque

import numpy as np
from PIL import Image, ImageFilter, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))


def background_mask(a, tol=36):
    """The plain background: near the colour of the sheet's edges and joined
    to them (a light part inside a figure stays)."""
    edge = np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
    bg = np.median(edge, axis=0)
    near = np.abs(a - bg).sum(2) < tol
    h, w = near.shape
    seen = np.zeros_like(near)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if near[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and near[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    return seen


def figures(person, n):
    """Column spans of the n figures: runs of columns with any figure in
    them, the n widest (small specks and gaps dropped), left to right."""
    cols = person.sum(0) > 2
    runs, start = [], None
    for x, c in enumerate(list(cols) + [False]):
        if c and start is None:
            start = x
        elif not c and start is not None:
            runs.append((start, x))
            start = None
    runs = sorted(sorted(runs, key=lambda r: r[1] - r[0], reverse=True)[:n])
    return runs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("sheet")
    ap.add_argument("name")
    ap.add_argument("views")
    ap.add_argument("--wide", action="store_true")
    ap.add_argument("--flip", default="")
    ap.add_argument("--spans", default="", help="x0-x1,... when figures touch")
    ap.add_argument("--rows", default="", help="y0-y1,... per figure (figures above one another)")
    ap.add_argument("--tol", type=int, default=36, help="how near the background's colour counts as background")
    ap.add_argument("--picture", default="", help="also save the front view, cut out (transparent), to this .png for the game")
    args = ap.parse_args()
    views = args.views.split(",")
    im = Image.open(args.sheet).convert("RGB")
    a = np.asarray(im).astype(int)
    bgm = background_mask(a, args.tol)
    person = ~bgm
    spans = [tuple(int(v) for v in s.split("-")) for s in args.spans.split(",")] if args.spans else figures(person, len(views))
    rows_in = [tuple(int(v) for v in s.split("-")) for s in args.rows.split(",")] if args.rows else [(0, a.shape[0])] * len(spans)
    if len(spans) != len(views):
        raise SystemExit(f"found {len(spans)} figures, expected {len(views)}: {spans}")
    alpha = Image.fromarray((person * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    clean = Image.composite(im, Image.new("RGB", im.size, (255, 255, 255)), alpha)
    # One scale for all: the tallest figure fills 92% of the height (or
    # the widest 92% of the width, whichever is less room).
    out_w, out_h = (1536, 1536) if args.wide else (1024, 1536)
    boxes = []
    for (x0, x1), (r0, r1) in zip(spans, rows_in):
        part = person[r0:r1, x0:x1]
        rows = np.nonzero(part.any(1))[0] + r0
        cols = np.nonzero(part.any(0))[0] + x0
        boxes.append((cols[0], rows[0], cols[-1] + 1, rows[-1] + 1))
    tall = max(b[3] - b[1] for b in boxes)
    wide = max(b[2] - b[0] for b in boxes)
    k = min(out_h * 0.92 / tall, out_w * 0.92 / wide)
    for view, (x0, y0, x1, y1) in zip(views, boxes):
        if view == "skip":
            continue
        crop = clean.crop((x0, y0, x1, y1))
        # Only this figure: whatever of a neighbour is inside the box goes.
        own = Image.fromarray((person[y0:y1, x0:x1] * 255).astype(np.uint8))
        crop = Image.composite(crop, Image.new("RGB", crop.size, (255, 255, 255)), own)
        if view in args.flip.split(","):
            crop = ImageOps.mirror(crop)
        crop = crop.resize((max(1, round(crop.width * k)), max(1, round(crop.height * k))), Image.LANCZOS)
        out = Image.new("RGB", (out_w, out_h), (255, 255, 255))
        # Standing on the same line in every view.
        out.paste(crop, ((out_w - crop.width) // 2, round(out_h * 0.96) - crop.height))
        path = os.path.join(HERE, "ref", f"{args.name}_{view}.png")
        out.save(path)
        print(path, crop.size)
        if view == "front" and args.picture:
            # The picture for the home page: the figure alone on nothing,
            # its own edge softened, 900 pixels tall.
            soft = Image.fromarray((person[y0:y1, x0:x1] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
            cut = im.crop((x0, y0, x1, y1)).convert("RGBA")
            cut.putalpha(soft)
            h = 900
            cut = cut.resize((max(1, round(cut.width * h / cut.height)), h), Image.LANCZOS)
            os.makedirs(os.path.dirname(os.path.abspath(args.picture)), exist_ok=True)
            cut.save(args.picture, optimize=True)
            print(args.picture, cut.size)


if __name__ == "__main__":
    main()
