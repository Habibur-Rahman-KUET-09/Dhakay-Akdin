## Content files load and hold what the game reads from them.
extends "res://tests/check.gd"

const Balance = preload("res://scripts/rules/balance.gd")
const Strings = preload("res://scripts/ui/strings.gd")


## Every script compiles (a parse error elsewhere would only show on the
## phone).
func test_every_script_compiles() -> void:
	var dirs := ["res://scripts"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			dirs.append(dir.path_join(sub))
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var script: GDScript = load(dir.path_join(f))
				check(script != null and script.can_instantiate(), "%s compiles" % f)


func test_balance_numbers() -> void:
	var b := Balance.new()
	check(b.n("rickshaw.speed_tiles_per_s") > 0.0, "rickshaw speed")
	check(b.n("rickshaw.waterlog_speed") > 0.0, "waterlog speed")
	eq(b.n("unlocks.tea_stall") >= 1.0, true, "tea stall unlock level")


func test_strings_in_both_languages() -> void:
	var s := Strings.new()
	for lang in ["bn", "en"]:
		s.lang = lang
		check(s.t("appTitle") != "appTitle", "%s title" % lang)
	s.lang = "bn"
	eq(s.t("rickshawToPlace", {"place": "চিড়িয়াখানা", "tiles": 12}), "চিড়িয়াখানা · আর ১২ ব্লক", "placeholders, numbers in Bangla digits")
	eq(s.t("onPlayedBy", {"name": "Rakib99"}), "খেললেন Rakib99", "a chosen name stays as it is")
	s.lang = "en"
	eq(s.t("rickshawToPlace", {"place": "Zoo", "tiles": 12}).contains("12"), true, "English digits in English")
	eq(s.t("noSuchKey"), "noSuchKey", "missing key shows itself")


func test_rickshaw_paintings_and_tips_exist() -> void:
	var Goods = load("res://scripts/rules/goods.gd")
	var s := Strings.new()
	for l in Goods.looks("rickshaw"):
		if l.has("picture"):
			check(ResourceLoader.exists("res://textures/ui/%s.png" % l.picture), "painting %s" % l.picture)
		check(s.has("look_" + str(l.id)), "name of %s" % l.id)
	check(load("res://scripts/ui/tips.gd").count(s) >= 10, "loading tips")


## Every thing the first day's coach can say has its words (Bangla,
## English, Banglish) and a spoken line by that character.
func test_coach_lines_exist() -> void:
	const Coach = preload("res://scripts/ui/coach.gd")
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/strings.json"))
	var voices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/voices.json"))
	var speaker := {"rickshaw": "rahim", "delivery": "ratul", "tea": "monir", "fuchka": "julekha", "bus": "babu", "hawker": "kashem", "boat": "haripada"}
	for who in Coach.STEPS:
		check(Coach.NAMES.has(who), "%s has a name" % who)
		for step in Coach.STEPS[who]:
			var key := "coach_%s_%s" % [who, step]
			var e: Dictionary = all.get(key, {})
			check(e.has("bn") and e.has("en") and e.has("bx"), "%s in three languages" % key)
			var line: Array = voices.lines.get(key, [])
			eq(line.size(), 1, "%s spoken" % key)
			if line.size() == 1:
				eq(str(line[0].by), speaker[who], "%s in his own voice" % key)
				eq(str(line[0].bn), str(e.get("bn", "")), "%s says what it shows" % key)
