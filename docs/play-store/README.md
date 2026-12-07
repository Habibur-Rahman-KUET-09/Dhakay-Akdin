# Play Store-এ ছাড়ার কাজ

এই ফোল্ডারে Play Console-এ যা যা লাগে তার সব লেখা আর ছবি আছে। নিচের তালিকায় ✔ মানে তৈরি, ☐ মানে আপনার হাতে করার কাজ (account, টাকা, সই)।

## খেলার ভেতরে (তৈরি)

- ✔ **Android 16 (API 36) লক্ষ্য:** ৩১ আগস্ট ২০২৬ থেকে নতুন app আর update-এর জন্য Play এটা চায় (`game/export_presets.cfg`, build template `game.yml`-এ)।
- ✔ **App Bundle (.aab):** প্রতিটা build-এ APK-র সাথে `PranerDhaka-<version>.aab` release-এ থাকে। Play Console-এ এটাই তুলবেন।
- ✔ **Account মোছা:** খেলার ভেতরে সেটিংস থেকে account আর অনলাইনের কপি মোছা যায় (`ui/cloud.gd` `delete_account`)। Play-র "account deletion" প্রশ্নে এটা দেখাবেন; ওয়েবের লিংক হিসেবে গোপনীয়তা নীতির পাতার "আপনার তথ্য মোছা" অংশ দিতে পারেন।
- ✔ **Version:** প্রতিটা build-এ version code নিজে বাড়ে (3000 + build নম্বর)।
- ✔ **APK/AAB ছোট করা:** নিজের ছোট Godot ইঞ্জিন (`tool/engine/custom.py`), হালকা ছবি আর কণ্ঠ।

## Store-এর পাতা (তৈরি, এই ফোল্ডারে)

- ✔ `listing.md`: নাম, ছোট আর পূর্ণ বিবরণ (বাংলা ও ইংরেজি), category, tags।
- ✔ `privacy-policy.md`: গোপনীয়তা নীতি (বাংলা ও ইংরেজি)। **এক জায়গায় আপনার যোগাযোগের ইমেইল বসাতে হবে।**
- ✔ `data-safety.md`: Data safety ফর্মের উত্তর।
- ✔ `content-rating.md`: Content rating (IARC) প্রশ্নের উত্তর আর target audience।
- ✔ `graphics/icon.png` (512×512), `graphics/feature.png` (1024×500), `graphics/screenshots/` (1080×1920, ৬টা, খেলা থেকে সরাসরি এই মাপে তোলা)। রাস্তায় চালানোর ছবিগুলো এখানে নেই: CI-র ছবিতে শীতের সকালের কুয়াশা পড়ে। ফোনে খেলার সময় ২-৩টা পরিষ্কার দুপুরের screenshot নিয়ে যোগ করলে পাতাটা আরও ভালো হবে।

## আপনার হাতে (☐)

1. ☐ **Play Console developer account** (একবার ২৫ ডলার), পরিচয় যাচাই।
2. ☐ **Upload key** (হাতে upload করলে সহজ পথ: release-এর `.aab` যেমন আছে তেমনই তুলুন; test key-টাই upload key হয়ে যাবে, আর কিছু লাগবে না। নিজের আলাদা key চাইলে নিচের মতো): একবার বানিয়ে GitHub secrets-এ রাখুন, তারপর build নিজেই সেই key দিয়ে `.aab` সই করবে:
   ```
   keytool -genkeypair -v -keystore upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000
   base64 -w0 upload.keystore   # এই লেখাটা UPLOAD_KEYSTORE_BASE64-এ
   ```
   Secrets: `UPLOAD_KEYSTORE_BASE64`, `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS` (= upload)। keystore ফাইলটা নিরাপদে রাখুন, chat-এ বা repo-তে কখনো নয়। না থাকলে `.aab` test key দিয়ে সই হয়, যা Play-তে upload key হিসেবেও চলে, তবে আলাদা রাখা ভালো।
   Play App Signing চালু রাখুন (Google আসল সইয়ের key রাখে)।
3. ☐ **গোপনীয়তা নীতির ঠিকানা:** `privacy-policy.md`-এ ইমেইল বসিয়ে এই repo-র লিংক (`https://github.com/Habibur-Rahman-KUET-09/Dhakay-Akdin/blob/main/docs/play-store/privacy-policy.md`) Play Console-এ দিন।
4. ☐ **Closed test:** নতুন personal account হলে production-এর আগে ১২ জন tester × ১৪ দিন বাধ্যতামূলক। tester-দের Gmail জোগাড় শুরু করুন।
5. ☐ **Firebase:** প্রথম `.aab` তোলার পরই (closed test-এর আগে) Play Console → Test and release → App integrity → App signing থেকে **App signing key-এর SHA-1** নিয়ে Firebase-এর Android app-এ যোগ করুন। test-এর build-ও Google-এর key-তে সই হয়, তাই এটা না দিলে tester-দের ফোনে Google দিয়ে ঢোকা কাজ করবে না (ইমেইল দিয়ে ঢোকা চলবে)।
   - যাঁরা GitHub থেকে APK বসিয়েছেন, Play-র সংস্করণ তার ওপর বসবে না (সই আলাদা): আগে "অনলাইন ব্যাকআপ" দিয়ে সংরক্ষণ করে পুরোনোটা মুছতে হবে।
   - **Package নাম `com.veryfew.pranerdhaka`** (v0.2.152 থেকে; আগে ছিল `com.veryfew.dhakarekdin`)। প্রথম upload-এর পর আর বদলানো যায় না। Firebase-এ এই নামে একটা Android app যোগ করতে হবে (Project settings → Add app → Android), তারপর তাতেই SHA-1 দিন; পুরোনো নামের app-টা রেখে দিলেও ক্ষতি নেই।
   - পুরোনো নামের APK আর নতুনটা ফোনে আলাদা app হিসেবে বসবে: অগ্রগতি নিতে "অনলাইন ব্যাকআপ" ব্যবহার করুন।
6. ☐ Play Console-এর ঘোষণা: Ads → "No ads"; App access → "All functionality is available without special access"; Data safety, Content rating, Target audience এই ফোল্ডারের উত্তর দিয়ে; Store listing-এ developer-এর একটা ইমেইল।
7. ☐ **দেশ বাছাই (Production → Countries / regions):** **ইউরোপীয় ইউনিয়নের সব দেশ, যুক্তরাজ্য আর দক্ষিণ কোরিয়া বাদ দিন।** চরিত্র আর জিনিসের 3D আকার Tencent-এর Hunyuan3D 2.0 দিয়ে বানানো। তার লাইসেন্স (Tencent Hunyuan 3D 2.0 Community License) এই তিন জায়গার বাইরে ব্যবহার আর দেখানোর অনুমতি দেয়, ভেতরে নয়। আর মাসে ১০ লাখের বেশি সক্রিয় খেলোয়াড় হলে Tencent-এর কাছে আলাদা অনুমতি চাইতে হবে। বাংলাদেশ, ভারত, মধ্যপ্রাচ্য, আমেরিকা ইত্যাদি সব জায়গায় চলবে।
8. ☐ (পরে, সিদ্ধান্ত: প্রথমে বিনামূল্যে) **Ads আর কেনাকাটা:** নকশায় আছে (AdMob, Play Billing), কিন্তু এর জন্য আপনার AdMob account আর Play Console-এ পণ্য বানানো লাগবে; AdMob-এর SDK APK-কে ~৫-৮ MB বড় করবে। প্রথমে বিনামূল্যে ছেড়ে পরে যোগ করা ভালো।
