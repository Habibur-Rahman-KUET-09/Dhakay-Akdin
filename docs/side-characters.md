# পার্শ্বচরিত্র: বাসের যাত্রী, ক্রেতা, পথচারী

মূল সাতজনের মতো করেই বানানো হবে। প্রতিটার জন্য একটা turnaround ছবি (সামনে, বাঁ পাশ, পেছন) বানিয়ে পাঠান। **প্রতিবার রহিম চাচার turnaround ছবিটা সাথে জুড়ে দিন**, যাতে আঁকার ধরন হুবহু এক থাকে।

তারপর আমার কাজ: ছবি কেটে Kaggle-এ 3D আকার বানানো, রং আর হাড় বসানো। এগুলো ভিড়ের চরিত্র বলে একটু হালকা করে বানানো হবে (প্রতিটা ~৮ হাজার ত্রিভুজ), যাতে বাসে ২০-২৫ জন একসাথে থাকলেও কম দামের ফোনে চলে। বসা ভঙ্গি খেলার ভেতরেই হাড় দিয়ে করা হবে, তাই সবাইকে দাঁড়ানো A-pose-এ আঁকলেই চলবে।

কোথায় কাজে লাগবে: বাসের সিটে আর দাঁড়িয়ে, রিকশার যাত্রী, চা-ফুচকার ক্রেতা, রাস্তার ভিড়, বাদামওয়ালার বাসের যাত্রী।

## প্রতিটা prompt-এর শুরু আর শেষ (সবগুলোতে একই)

শুরুতে:
```
Match the art style of the attached image exactly (same 3D cartoon look, lighting,
proportions and background), but draw a NEW character.
```

শেষে:
```
Pose: neutral A-pose, arms held 35 degrees away from the body, palms facing the
thighs, fingers together, legs slightly apart, standing straight, looking ahead.
Hands empty, no props held.

Three views side by side at the same scale: front, left side, back.
Full body, head to feet visible in every view.

Style: modern stylized 3D game character like Pixar / Overcooked, slightly big
head, clean simple shapes, smooth surfaces, soft matte materials, clear silhouette,
no tiny details. Soft even studio light, no harsh shadows.
Plain light-grey background, no props, no text, no ground shadow.
```

Negative (Midjourney/SD-তে `--no` বা negative-এ):
```
arms touching body, hands in pockets, holding objects, crossed arms, cropped feet,
perspective distortion, dramatic lighting, background scenery, realistic skin pores,
photorealistic, extra fingers, text, watermark, multiple characters
```

## মাঝখানের অংশ (চরিত্র অনুযায়ী)

**১. অফিসযাত্রী (p_office)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi office worker on
his way to work. Man about 35, slim, warm brown skin, neat short black hair side
parted, thin black-framed glasses, clean-shaven. Outfit: light-blue full-sleeve
formal shirt tucked in, dark-grey trousers with a black belt, black leather shoes,
a slim black office bag on a strap across his chest resting at his left hip.
```

**২. কলেজের ছাত্র (p_student)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi college student.
Young man about 19, lean, warm brown skin, messy short black hair, light stubble,
friendly grin. Outfit: maroon round-neck T-shirt with a small plain chest print,
blue jeans, white-and-grey sneakers, a dark-navy backpack on both shoulders.
```

**৩. স্কুলছাত্রী (p_schoolgirl)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi schoolgirl about
13, warm brown skin, black hair in two braids with white ribbons, bright eyes.
Outfit: school uniform: white salwar kameez with a navy-blue belt at the waist,
a white orna crossed over the chest and tied at the back, white socks, black
school shoes, a small pink backpack on both shoulders.
```

**৪. শাড়ি পরা নারী (p_saree)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi woman about 35,
average build, warm brown skin, black hair in a low bun, a small red tip on the
forehead, gentle smile. Outfit: printed cotton saree in orange and yellow with a
red border, the anchal over her left shoulder, a matching short-sleeve blouse,
glass bangles, simple brown sandals, a small brown handbag on her right shoulder.
```

**৫. হিজাব পরা তরুণী (p_hijab)**
```
Stylized 3D cartoon character turnaround sheet of a young Bangladeshi woman about
24, slim, warm brown skin, kind eyes. Outfit: lavender salwar kameez with long
sleeves, a soft cream hijab neatly wrapped around her head and shoulders, white
sneakers, a small grey sling bag across her body.
```

**৬. বৃদ্ধ মুরুব্বি (p_elder)**
```
Stylized 3D cartoon character turnaround sheet of an elderly Bangladeshi man about
68, thin, slightly stooped, warm brown skin with soft wrinkles, short white beard,
round glasses, white crochet cap (tupi). Outfit: long white cotton panjabi to the
knees, white pajama trousers, brown leather sandals.
```

**৭. বোরকা পরা নারী (p_borka)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi woman about 40,
average build, warm brown skin, calm smile. Outfit: a plain black abaya (borka)
to the ankles with long sleeves, a dark-maroon hijab around the face (face fully
visible, no veil), black flat shoes.
```

**৮. শ্রমিক (p_worker)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi day labourer about
30, wiry and strong, dark warm-brown skin, short black hair, thin moustache.
Outfit: faded green half-sleeve T-shirt, a brown checked lungi folded up to the
knees, a red-and-white checked gamchha tied around his head like a band, worn
black rubber sandals.
```

**৯. বয়স্ক নারী (p_grandma)**
```
Stylized 3D cartoon character turnaround sheet of an elderly Bangladeshi woman
about 62, small and thin, warm brown skin with wrinkles, grey hair in a bun,
round glasses, gentle smile. Outfit: white cotton saree with a thin green border,
the anchal over her head loosely, a white blouse, simple sandals.
```

**১০. ব্যবসায়ী (p_trader)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi small trader about
48, chubby, warm brown skin, short black beard with grey in it, receding hair.
Outfit: short cream fatua (kurta to the hips) with three buttons, dark-brown
trousers, a black sleeveless vest over the fatua, brown sandals.
```

**১১. ছোট ছেলে (p_kid)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi boy about 9, small,
warm brown skin, short black hair, big cheerful smile. Outfit: yellow T-shirt
with blue stripes, navy shorts to the knees, red rubber sandals.
```

**১২. ট্রাফিক পুলিশ (p_police)**
```
Stylized 3D cartoon character turnaround sheet of a city traffic police officer
in Dhaka, man about 40, sturdy, warm brown skin, short black hair, thick moustache.
Outfit: light-blue half-sleeve uniform shirt, navy-blue trousers, black belt and
boots, a bright yellow reflective safety vest over the shirt, a white peaked cap,
white gloves. No badges, no text, no logos.
```

**১৩. বাসের ড্রাইভার ওস্তাদ (p_driver)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi bus driver about
50, heavy build, warm brown skin, short greying hair, thick grey moustache, a
serious but kind face. Outfit: grey half-sleeve shirt with the top button open,
a dark-blue checked lungi, a white-and-blue checked gamchha around his neck,
black rubber sandals.
```

**১৪. টিকেট চেকার (p_checker)**
```
Stylized 3D cartoon character turnaround sheet of a Bangladeshi bus ticket checker
about 45, slim, warm brown skin, short black hair, neat moustache, alert eyes.
Outfit: white full-sleeve shirt with sleeves rolled to the elbow, black trousers,
black shoes, a pen clipped in the shirt pocket.
```

## পাঠানোর নিয়ম

- ছবির নাম চরিত্রের নামে (যেমন `p_office.png`)।
- তিনটা ভঙ্গিই যেন পুরো শরীর দেখায়, মাথা থেকে পা।
- আগে ১-৮ নম্বর পাঠালেও চলবে: বাস আর রাস্তায় সবচেয়ে বেশি দরকার এগুলো। বাকিগুলো পরে।
