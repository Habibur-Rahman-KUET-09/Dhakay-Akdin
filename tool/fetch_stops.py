#!/usr/bin/env python3
"""Real photographs of the bus route's stops (Mirpur 10 to Motijheel), from
Wikimedia Commons, for the bus and the hawker: the stop's own street seen
through the windscreen when the bus pulls in.

    python3 tool/fetch_stops.py candidates <out dir>   # a few per stop, to choose from
    python3 tool/fetch_stops.py take <stop>=<File:Name.jpg> ...   # into game/stops

Only freely licensed photos (CC0, public domain, CC BY, CC BY-SA); each
one's author and licence go to game/stops/SOURCES.json, which the game's
credits show. Run by the stops workflow, which has open internet.
"""
import html
import io
import json
import os
import re
import sys
import urllib.parse
import urllib.request

from PIL import Image

API = 'https://commons.wikimedia.org/w/api.php'
UA = {'User-Agent': 'PranerDhakaGame/1.0 (https://github.com/Habibur-Rahman-KUET-09/Dhakay-Akdin)'}
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'stops')
FREE = ('cc0', 'public domain', 'pd', 'cc by', 'cc-by')
SEARCH = {
    'mirpur10': ['Mirpur 10 roundabout', 'Mirpur 10 Dhaka', 'Mirpur Dhaka road'],
    'kazipara': ['Kazipara Dhaka', 'Kazipara Mirpur', 'Begum Rokeya Sarani'],
    'shewrapara': ['Shewrapara', 'Shewrapara Dhaka', 'Rokeya Sarani Dhaka'],
    'agargaon': ['Agargaon Dhaka', 'Agargaon road', 'Agargaon metro'],
    'farmgate': ['Farmgate Dhaka', 'Farmgate traffic', 'Farmgate bus'],
    'karwan_bazar': ['Karwan Bazar', 'Kawran Bazar', 'Karwan Bazar Dhaka road'],
    'shahbag': ['Shahbag Dhaka', 'Shahbag intersection', 'Shahbag road'],
    'press_club': ['National Press Club Dhaka', 'Topkhana Road Dhaka', 'Press Club Dhaka'],
    'motijheel': ['Motijheel Shapla Chattar', 'Motijheel Dhaka', 'Motijheel road'],
}


def api(params):
    params = dict(params, format='json', formatversion='2')
    req = urllib.request.Request(API + '?' + urllib.parse.urlencode(params), headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def plain(text):
    return html.unescape(re.sub(r'<[^>]+>', '', text or '')).strip()


def info(titles):
    d = api({'action': 'query', 'titles': '|'.join(titles), 'prop': 'imageinfo',
             'iiprop': 'url|size|mime|extmetadata', 'iiurlwidth': '1600'})
    out = []
    for p in d.get('query', {}).get('pages', []):
        ii = (p.get('imageinfo') or [{}])[0]
        meta = ii.get('extmetadata', {})
        lic = plain(meta.get('LicenseShortName', {}).get('value', ''))
        out.append({'title': p.get('title'), 'w': ii.get('width', 0), 'h': ii.get('height', 0), 'mime': ii.get('mime', ''),
                    'thumb': ii.get('thumburl') or ii.get('url'), 'page': ii.get('descriptionurl'), 'license': lic,
                    'author': plain(meta.get('Artist', {}).get('value', ''))[:120],
                    'about': plain(meta.get('ImageDescription', {}).get('value', ''))[:200]})
    return out


def free(c):
    l = c['license'].lower()
    return any(l.startswith(f) or f in l for f in FREE) and 'nc' not in l and 'nd' not in l


def candidates(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    found = {}
    for stop, queries in SEARCH.items():
        seen, keep = set(), []
        for q in queries:
            d = api({'action': 'query', 'list': 'search', 'srnamespace': '6', 'srsearch': q, 'srlimit': '30'})
            titles = [r['title'] for r in d.get('query', {}).get('search', []) if r['title'] not in seen]
            seen.update(titles)
            for i in range(0, len(titles), 20):
                for c in info(titles[i:i + 20]):
                    if c['mime'] == 'image/jpeg' and c['w'] >= 1000 and c['w'] >= c['h'] and free(c):
                        keep.append(c)
        keep = keep[:8]
        for n, c in enumerate(keep):
            try:
                req = urllib.request.Request(c['thumb'], headers=UA)
                with urllib.request.urlopen(req, timeout=120) as r:
                    img = Image.open(io.BytesIO(r.read())).convert('RGB')
                img.thumbnail((800, 800))
                name = f'{stop}_{n}.jpg'
                img.save(os.path.join(out_dir, name), quality=82)
                c['file'] = name
            except Exception as e:  # noqa: BLE001
                print(stop, c['title'], 'failed', e, file=sys.stderr)
        found[stop] = keep
        print(stop, len(keep), [c['title'] for c in keep])
    json.dump(found, open(os.path.join(out_dir, 'candidates.json'), 'w'), indent=1, ensure_ascii=False)


def take(pairs):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, 'SOURCES.json')
    sources = json.load(open(path)) if os.path.exists(path) else {}
    for pair in pairs:
        stop, title = pair.split('=', 1)
        c = info([title])[0]
        if not free(c):
            raise SystemExit(f'{title}: not a free licence ({c["license"]})')
        req = urllib.request.Request(c['thumb'], headers=UA)
        with urllib.request.urlopen(req, timeout=120) as r:
            img = Image.open(io.BytesIO(r.read())).convert('RGB')
        # 2:1, the middle band (the street), 1536 wide.
        w, h = img.size
        band = min(h, w // 2)
        top = max(0, (h - band) // 2)
        img = img.crop((0, top, w, top + band)).resize((1536, 768), Image.LANCZOS)
        img.save(os.path.join(OUT, f'{stop}.jpg'), quality=84, optimize=True)
        sources[stop] = {'title': c['title'], 'page': c['page'], 'author': c['author'], 'license': c['license']}
        print(stop, 'saved', c['title'], c['license'], c['author'])
    json.dump(sources, open(path, 'w'), indent=1, ensure_ascii=False)


if __name__ == '__main__':
    if sys.argv[1] == 'candidates':
        candidates(sys.argv[2])
    else:
        take(sys.argv[2:])
