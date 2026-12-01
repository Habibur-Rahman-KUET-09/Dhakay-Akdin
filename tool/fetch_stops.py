#!/usr/bin/env python3
"""Real photographs of the bus route's stops (Mirpur 10 to Motijheel), from
Wikimedia Commons, for the bus and the hawker: the stop's own street seen
through the windscreen when the bus pulls in.

    python3 tool/fetch_stops.py candidates <out dir>   # a few per stop, to choose from
    python3 tool/fetch_stops.py take "<stop>=<File:Name.jpg>;<stop>=..."   # into game/stops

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
import time
import urllib.parse
import urllib.error
import urllib.request

from PIL import Image

API = 'https://commons.wikimedia.org/w/api.php'
UA = {'User-Agent': 'PranerDhakaGame/1.0 (https://github.com/Habibur-Rahman-KUET-09/Dhakay-Akdin)'}
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'stops')
FREE = ('cc0', 'public domain', 'pd', 'cc by', 'cc-by')
# Commons categories of each place (tried first), then plain searches.
CATS = {
    'mirpur10': ['Category:Mirpur 10', 'Category:Mirpur 10 Roundabout', 'Category:Mirpur, Dhaka'],
    'kazipara': ['Category:Kazipara', 'Category:Begum Rokeya Sarani'],
    'shewrapara': ['Category:Shewrapara', 'Category:Begum Rokeya Sarani'],
    'agargaon': ['Category:Agargaon', 'Category:Agargaon metro station'],
    'farmgate': ['Category:Farmgate', 'Category:Farmgate, Dhaka'],
    'karwan_bazar': ['Category:Karwan Bazar', 'Category:Kawran Bazar'],
    'shahbag': ['Category:Shahbag', 'Category:Shahbag intersection'],
    'press_club': ['Category:Jatiya Press Club', 'Category:National Press Club (Bangladesh)', 'Category:Topkhana Road'],
    'motijheel': ['Category:Shapla Chattar', 'Category:Motijheel', 'Category:Motijheel Thana'],
}
# Not a street: people at a rally, portraits, maps, logos, insides.
SKIP = ('speaking', 'rally', 'pid-', 'portrait', 'map', 'logo', 'meeting', 'conference', 'inside', 'interior', 'protest', 'press conference', 'award')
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
    """One request (POSTed, so long title lists fit), waiting and trying
    again when Commons asks to slow down."""
    params = dict(params, format='json', formatversion='2', maxlag='5')
    body = urllib.parse.urlencode(params).encode()
    for attempt in range(6):
        try:
            req = urllib.request.Request(API, data=body, headers=UA)
            with urllib.request.urlopen(req, timeout=60) as r:
                d = json.load(r)
            if d.get('error', {}).get('code') == 'maxlag':
                raise urllib.error.HTTPError(API, 503, 'maxlag', {}, None)
            time.sleep(0.5)
            return d
        except urllib.error.HTTPError as e:
            print('  commons said', e.code, '- waiting', file=sys.stderr)
            time.sleep(5 * (attempt + 1))
    return {}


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
                    'author': ' '.join(plain(meta.get('Artist', {}).get('value', '')).split('\n')[0].split())[:80],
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
        lists = []
        for cat in CATS.get(stop, []):
            d = api({'action': 'query', 'list': 'categorymembers', 'cmtitle': cat, 'cmtype': 'file', 'cmlimit': '40'})
            lists.append([m['title'] for m in d.get('query', {}).get('categorymembers', [])])
        for q in queries:
            d = api({'action': 'query', 'list': 'search', 'srnamespace': '6', 'srsearch': q, 'srlimit': '30'})
            lists.append([r['title'] for r in d.get('query', {}).get('search', [])])
        for found_titles in lists:
            if len(keep) >= 8:
                break
            titles = [t for t in found_titles if t not in seen and not any(w in t.lower() for w in SKIP)]
            seen.update(titles)
            for i in range(0, len(titles), 20):
                for c in info(titles[i:i + 20]) if titles[i:i + 20] else []:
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


def take(arg):
    pairs = [p.strip() for p in arg.split(';') if p.strip()]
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
        take(' ;'.join(sys.argv[2:]).replace(' ;', ';'))
