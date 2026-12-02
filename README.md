# প্রাণের ঢাকা

*(আগের কাজের নাম: "ঢাকার একদিন")*

একটা মোবাইল গেম। খেলোয়াড় প্রতিদিন ঢাকার একজন সাধারণ মানুষ হয়ে ৩–৫ মিনিটের একটা "দিন" কাটায়: রহিম চাচা (রিকশা), মনির মামা (চা), বাবু (বাস কন্ডাক্টর), জুলেখা খালা (ফুচকা), রাতুল (খাবার ডেলিভারি), কাশেম ভাই (বাসে বাদাম), হরিপদ মাঝি (বুড়িগঙ্গার নৌকা)। প্রত্যেকের নিজের খেলা, কিন্তু সবাই একই মহল্লা আর একই গল্পের অংশ।

| ফাইল | কী |
|---|---|
| `docs/GDD_v1.pdf` | মূল Game Design Document |
| `docs/DETAILED_DESIGN.md` | বিস্তারিত ডিজাইন আর প্রতিটা সিদ্ধান্তের কারণ |

স্ট্যাক: Godot 4.5 (3D, gl_compatibility), Android প্রথমে।

| ফোল্ডার | কী |
|---|---|
| `game/` | Godot গেম: `scripts/rules` (খেলার নিয়ম, পরীক্ষা করা যায়), `scripts/world` (৩ডি জায়গা), `scripts/ui` (পাতা আর বোতাম) |
| `game/content/balance.json` | গেমের সব সংখ্যা: দাম, গতি, সময় (কোডে কোনো সংখ্যা নেই) |
| `game/content/strings.json`, `story.json` | সব লেখা, বাংলা আর ইংরেজি |
| `game/content/maps/` | রিকশার ম্যাপ, আসল রাস্তা থেকে বানানো (মিরপুর, পুরান ঢাকা) |
| `game/people/` | চরিত্রদের ৩ডি মডেল (`tool/characters/`, `.github/workflows/characters.yml`) |
| `game/sounds/` | রাস্তার শব্দ আর গান (`tool/make_sounds.py`) |
| `game/voices/` | চরিত্রদের কণ্ঠ (`.github/workflows/voices.yml`) |
| `game/tests/` | নিয়মের পরীক্ষা (`run_tests.gd`) আর স্ক্রিনশট (`shots.gd`) |
| `tool/validate_content.py` | লেখা আর সংখ্যা যাচাই, বাংলা ফন্ট সব অক্ষর আঁকতে পারে কি না সহ |
| `tool/fetch_osm.py`, `tool/build_map.py` | OpenStreetMap থেকে আসল রাস্তা নামিয়ে খেলার ম্যাপ বানানো |
| `android-plugin/` | Android-এর ছোট প্লাগইন (সন্ধ্যার রিমাইন্ডার ইত্যাদি) |
| `.github/workflows/game.yml` | প্রতিটা push-এ যাচাই, পরীক্ষা, স্ক্রিনশট, APK আর GitHub pre-release |
| `app/` | পুরনো Flutter সংস্করণ, আর কাজ হয় না (`app.yml` শুধু হাতে চালালে বানায়) |

চালানো:

```bash
python3 tool/validate_content.py                                          # pip install fonttools
godot --headless --path game -s res://tests/run_tests.gd                  # নিয়মের পরীক্ষা
godot --path game --resolution 540x960 -s res://tests/shots.gd -- shots   # স্ক্রিনশট
godot --path game                                                         # খেলা
```

চরিত্র আর জিনিসের মডেল পুরো মানে রাখা হয় (৪৫০০০ মুখ, ছবি ১০২৪ px): দেখতে সুন্দর হওয়াটা APK-র ৪০ MB সীমার চেয়ে আগে।

ম্যাপের তথ্য: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors, ODbL 1.0। গেমের পর্দাতেও লেখা থাকে।
