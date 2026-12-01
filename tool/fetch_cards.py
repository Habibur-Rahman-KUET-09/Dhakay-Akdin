#!/usr/bin/env python3
"""A real photograph for each card of the Dhaka album (content/cards.json),
from Wikimedia Commons: the place, the food, the ride, the festival, shown
on the card in the album and when a new card is won.

    python3 tool/fetch_cards.py candidates <out dir>   # a few per card, to choose from
    python3 tool/fetch_cards.py take "<card>=<File:Name.jpg>;<card>=..."   # into game/cards

Only freely licensed photos (as for the stops: tool/fetch_stops.py); each
one's author and licence go to game/cards/SOURCES.json, which the game's
credits show. Run by the stops workflow (set: cards), which has open
internet.
"""
import io
import json
import os
import sys
import urllib.request

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_stops import UA, api, free, info  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'game', 'cards')
# Small: a card's picture is a few centimetres on the phone.
SIZE = (384, 288)
SKIP = ('map', 'logo', 'pid-', 'flag of', 'coat of arms', 'diagram', 'chart', 'svg')
# Commons categories (tried first), then plain searches.
CATS = {
    'shahbag': ['Category:Shahbag'],
    'sadarghat': ['Category:Sadarghat', 'Category:Sadarghat Launch Terminal'],
    'ahsan_manzil': ['Category:Ahsan Manzil'],
    'mirpur10': ['Category:Mirpur 10'],
    'dhanmondi_lake': ['Category:Dhanmondi Lake'],
    'karwan_bazar': ['Category:Karwan Bazar', 'Category:Kawran Bazar'],
    'dudh_cha': ['Category:Tea in Bangladesh', 'Category:Tea stalls in Bangladesh'],
    'fuchka': ['Category:Fuchka', 'Category:Panipuri in Bangladesh'],
    'bakarkhani': ['Category:Bakarkhani'],
    'kacchi': ['Category:Kacchi biryani', 'Category:Biryani of Bangladesh'],
    'pitha': ['Category:Bhapa pitha', 'Category:Pitha'],
    'chotpoti': ['Category:Chotpoti'],
    'local_bus': ['Category:Buses in Dhaka'],
    'rickshaw_art': ['Category:Rickshaw art in Bangladesh', 'Category:Rickshaw art'],
    'kheya': ['Category:Boats on the Buriganga River', 'Category:Buriganga River'],
    'launch': ['Category:Launches in Bangladesh', 'Category:Sadarghat Launch Terminal'],
    'cng': ['Category:Auto rickshaws in Bangladesh', 'Category:CNG auto rickshaws in Dhaka'],
    'metro': ['Category:Dhaka Metro Rail', 'Category:Dhaka Metro Rail trains'],
    'boishakh': ['Category:Pohela Boishakh', 'Category:Mangal Shobhajatra'],
    'eid': ['Category:Eid al-Fitr in Bangladesh', 'Category:Eid in Bangladesh'],
    'ekushe': ['Category:Central Shaheed Minar', 'Category:Shaheed Minar, Dhaka'],
    'bijoy': ['Category:National Martyrs\' Memorial (Bangladesh)', 'Category:Victory Day (Bangladesh)'],
    'falgun': ['Category:Pahela Falgun', 'Category:Pohela Falgun'],
    'shadhinota': ['Category:Independence Day (Bangladesh)', 'Category:National Martyrs\' Memorial (Bangladesh)'],
}
SEARCH = {
    'shahbag': ['Shahbag Dhaka'], 'sadarghat': ['Sadarghat launch', 'Sadarghat Dhaka'],
    'ahsan_manzil': ['Ahsan Manzil'], 'mirpur10': ['Mirpur 10 Dhaka'],
    'dhanmondi_lake': ['Dhanmondi lake'], 'karwan_bazar': ['Karwan Bazar Dhaka'],
    'dudh_cha': ['milk tea Bangladesh', 'tea stall Dhaka', 'cha Bangladesh'],
    'fuchka': ['fuchka', 'phuchka Dhaka', 'panipuri Bangladesh'], 'bakarkhani': ['bakarkhani'],
    'kacchi': ['kacchi biryani', 'biryani Dhaka'], 'pitha': ['bhapa pitha', 'pitha Bangladesh'],
    'chotpoti': ['chotpoti', 'chatpati Bangladesh'], 'local_bus': ['Dhaka bus', 'bus Dhaka road'],
    'rickshaw_art': ['rickshaw art Dhaka', 'rickshaw painting Bangladesh'],
    'kheya': ['Buriganga boat', 'Buriganga river boat'], 'launch': ['Sadarghat launch', 'launch Buriganga'],
    'cng': ['CNG auto rickshaw Dhaka', 'auto rickshaw Dhaka'], 'metro': ['Dhaka metro rail', 'MRT line 6 Dhaka'],
    'boishakh': ['Pohela Boishakh Dhaka', 'Mangal Shobhajatra'], 'eid': ['Eid Dhaka', 'Eid prayer Bangladesh'],
    'ekushe': ['Shaheed Minar Dhaka', 'Ekushey February Shaheed Minar'],
    'bijoy': ['Victory Day Bangladesh', 'National Martyrs Memorial Savar'],
    'falgun': ['Pohela Falgun', 'Basanta Utsab Dhaka'],
    'shadhinota': ['Independence Day Bangladesh', 'National Memorial Savar'],
}


def candidates(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    found = {}
    for card, queries in SEARCH.items():
        seen, keep, lists = set(), [], []
        for cat in CATS.get(card, []):
            d = api({'action': 'query', 'list': 'categorymembers', 'cmtitle': cat, 'cmtype': 'file', 'cmlimit': '40'})
            lists.append([m['title'] for m in d.get('query', {}).get('categorymembers', [])])
        for q in queries:
            d = api({'action': 'query', 'list': 'search', 'srnamespace': '6', 'srsearch': q, 'srlimit': '30'})
            lists.append([r['title'] for r in d.get('query', {}).get('search', [])])
        for titles in lists:
            if len(keep) >= 6:
                break
            titles = [t for t in titles if t not in seen and not any(w in t.lower() for w in SKIP)]
            seen.update(titles)
            for i in range(0, len(titles), 20):
                for c in info(titles[i:i + 20]):
                    if c['mime'] == 'image/jpeg' and min(c['w'], c['h']) >= 600 and free(c):
                        keep.append(c)
        keep = keep[:6]
        for n, c in enumerate(keep):
            try:
                with urllib.request.urlopen(urllib.request.Request(c['thumb'], headers=UA), timeout=120) as r:
                    img = Image.open(io.BytesIO(r.read())).convert('RGB')
                img.thumbnail((480, 480))
                name = f'{card}_{n}.jpg'
                img.save(os.path.join(out_dir, name), quality=80)
                c['file'] = name
            except Exception as e:  # noqa: BLE001
                print(card, c['title'], 'failed', e, file=sys.stderr)
        found[card] = keep
        print(card, len(keep), [c['title'] for c in keep])
    json.dump(found, open(os.path.join(out_dir, 'candidates.json'), 'w'), indent=1, ensure_ascii=False)


def take(arg):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, 'SOURCES.json')
    sources = json.load(open(path)) if os.path.exists(path) else {}
    for pair in [p.strip() for p in arg.split(';') if p.strip()]:
        card, title = pair.split('=', 1)
        c = info([title])[0]
        if not free(c):
            raise SystemExit(f'{title}: not a free licence ({c["license"]})')
        with urllib.request.urlopen(urllib.request.Request(c['thumb'], headers=UA), timeout=120) as r:
            img = Image.open(io.BytesIO(r.read())).convert('RGB')
        # 4:3 from the middle, card size.
        w, h = img.size
        cw, ch = (w, w * 3 // 4) if w * 3 // 4 <= h else (h * 4 // 3, h)
        left, top = (w - cw) // 2, (h - ch) // 2
        img = img.crop((left, top, left + cw, top + ch)).resize(SIZE, Image.LANCZOS)
        img.save(os.path.join(OUT, f'{card}.jpg'), quality=86, optimize=True)
        sources[card] = {'title': c['title'], 'page': c['page'], 'author': c['author'], 'license': c['license']}
        print(card, 'saved', c['title'], c['license'], c['author'])
    json.dump(sources, open(path, 'w'), indent=1, ensure_ascii=False)


if __name__ == '__main__':
    if sys.argv[1] == 'candidates':
        candidates(sys.argv[2])
    else:
        take(' ;'.join(sys.argv[2:]).replace(' ;', ';'))
