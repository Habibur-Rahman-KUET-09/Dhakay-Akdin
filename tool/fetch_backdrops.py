#!/usr/bin/env python3
"""Downloads street panoramas (HDRIs, CC0) from Poly Haven as the home
stage's photographic backdrop and light for the real-looking people.

    python3 tool/fetch_backdrops.py [<asset id> ...]

With no ids it lists the most downloaded outdoor daytime urban/street
HDRIs and saves the first few as previews (game/backdrops/<id>.jpg, an
equirectangular 2048x1024 JPEG of Poly Haven's tonemapped image); with ids
it saves just those. game/backdrops/SOURCES.json records them. Run by the
backdrops workflow, which has open internet.
"""
import io
import json
import os
import sys
import urllib.request

from PIL import Image

API = 'https://api.polyhaven.com'
UA = {'User-Agent': 'dhakar-ekdin-backdrop-fetch/1.0'}
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'backdrops')
WANT = ('urban', 'street', 'city', 'road')
AVOID = ('night', 'snow', 'indoor', 'studio', 'sunset', 'dusk', 'interior', 'winter')


def get(path):
    req = urllib.request.Request(API + path, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def fetch(aid, info):
    files = get(f'/files/{aid}')
    url = (files.get('tonemapped') or {}).get('url')
    if not url:
        print(f'{aid}: no tonemapped image', file=sys.stderr)
        return None
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=180) as r:
        img = Image.open(io.BytesIO(r.read())).convert('RGB')
    img = img.resize((2048, 1024), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, f'{aid}.jpg'), quality=86, optimize=True)
    print(f'{aid}: saved ({info.get("name")}, {info.get("download_count")} downloads, tags {info.get("tags")})')
    return {'name': info.get('name'), 'url': f'https://polyhaven.com/a/{aid}', 'license': 'CC0'}


def main():
    assets = get('/assets?t=hdris')
    ids = sys.argv[1:]
    if not ids:
        ranked = []
        for aid, info in assets.items():
            words = [w.lower() for w in info.get('categories', []) + info.get('tags', [])] + info.get('name', '').lower().split()
            if any(w in x for w in WANT for x in words) and not any(a in x for a in AVOID for x in words):
                ranked.append((info.get('download_count', 0), aid))
        ranked.sort(reverse=True)
        for n, aid in ranked[:25]:
            print(aid, n, assets[aid].get('categories'), assets[aid].get('tags'))
        ids = [aid for _, aid in ranked[:int(os.environ.get('PREVIEWS', '8'))]]
    path = os.path.join(OUT, 'SOURCES.json')
    sources = json.load(open(path)) if os.path.exists(path) else {}
    for aid in ids:
        got = fetch(aid, assets.get(aid, {}))
        if got:
            sources[aid] = got
    os.makedirs(OUT, exist_ok=True)
    json.dump(sources, open(path, 'w'), indent=1)


if __name__ == '__main__':
    main()
