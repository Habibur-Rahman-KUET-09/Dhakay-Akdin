## The home page's rules: what opens day by day (unlocks.gd), the
## player's own settings (prefs.gd), and Banglish words (strings.gd).
extends "res://tests/check.gd"

const Unlocks = preload("res://scripts/rules/unlocks.gd")
const Prefs = preload("res://scripts/ui/prefs.gd")
const Strings = preload("res://scripts/ui/strings.gd")


func test_one_more_thing_opens_each_day() -> void:
	var save := {"day": 0}
	eq(Unlocks.newly_open(save), [], "the first day: only the game")
	check(not Unlocks.is_open(save, "cards"), "no album yet")
	eq(Unlocks.next(save), {"feature": "cards", "days": 1}, "the album, after a day")
	save.day = 1
	eq(Unlocks.newly_open(save), ["cards"], "a day played: the album")
	eq(Unlocks.newly_open(save), [], "said once")
	save.day = 2
	eq(Unlocks.newly_open(save), ["pass"], "then the pass")
	save.day = 9
	eq(Unlocks.newly_open(save), ["friends", "board"], "a jump: both, in order")
	eq(Unlocks.next(save), {}, "all open")


func test_an_old_save_is_not_flooded_with_news() -> void:
	var save := {"day": 30}
	eq(Unlocks.newly_open(save), [], "a long-time player: everything open, nothing announced")
	check(Unlocks.is_open(save, "board"), "the lists are open")
	var just := {"day": 2}
	eq(Unlocks.newly_open(just), ["pass"], "an older save at day 2: the pass is news, the album is not")


func test_night_follows_the_clock_unless_chosen() -> void:
	Prefs.reload()
	var was := Prefs.theme()
	Prefs.save_theme("auto")
	check(Prefs.night(21), "9 in the evening: night")
	check(not Prefs.night(10), "10 in the morning: day")
	Prefs.save_theme("night")
	check(Prefs.night(10), "chosen: night all day")
	Prefs.save_theme(was)


func test_banglish_words_and_plain_digits() -> void:
	var s := Strings.new()
	s.lang = "bn"
	s.banglish = false
	eq(s.t("stFriends"), "বন্ধু", "Bangla")
	eq(s.num("12"), "১২", "Bangla digits")
	s.banglish = true
	eq(s.t("stFriends"), "Dostora", "Banglish where a line has it")
	eq(s.num("12"), "12", "plain digits")
	eq(s.t("stPass"), "Pass", "Banglish")
	s.lang = "en"
	eq(s.t("stFriends"), "Friends", "English stays English")


func test_a_quick_day_is_a_minute_with_a_smaller_target() -> void:
	var Balance = load("res://scripts/rules/balance.gd")
	var b = Balance.new()
	var was: bool = Balance.quick
	Balance.quick = false
	eq(b.n("tea_stall.day_seconds"), b.plain("tea_stall.day_seconds"), "a usual day")
	Balance.quick = true
	eq(b.n("tea_stall.day_seconds"), 60.0, "a quick day: a minute")
	eq(b.n("hawker.daily_target"), roundf(b.plain("hawker.daily_target") * 60.0 / b.plain("hawker.day_seconds")), "the target shrinks with it")
	eq(b.quick_share("bus"), 1.0, "the bus runs on trips, not a clock")
	Balance.quick = was


func test_rahim_is_a_real_person_with_a_rig() -> void:
	var People = load("res://scripts/world/people.gd")
	check(People.has("rickshaw"), "Rahim's model is in the game")
	for who in ["rickshaw", "tea", "fuchka", "bus", "hawker", "boat", "delivery"]:
		check(People.picture(who) != null, "%s's own picture is on the home page" % who)
	for who in ["tea", "fuchka", "bus", "hawker", "boat", "delivery"]:
		var cast: Node3D = People.make(who)
		check(cast != null and cast.has_rig(), "%s is made in 3D with a rig, for his place" % who)
		if cast != null:
			cast.free()
	var p: Node3D = People.make("rickshaw")
	check(p != null and p.has_rig(), "his rig has the bones the stage moves")
	if p != null:
		# Nothing cut out at import: holes at the sleeves showed as torn
		# cloth (the characters workflow gives each corner to the arm or
		# the body instead).
		var whole := true
		for m in p.find_children("*", "MeshInstance3D", true, false):
			whole = whole and not (m as MeshInstance3D).mesh.has_meta("arms_freed")
		check(whole, "no faces cut out at his sleeves (they showed as torn cloth)")
		p.idle(0.5)
		p.free()


func test_the_real_rickshaw_has_the_cartoon_ones_parts() -> void:
	var RealRickshaw = load("res://scripts/world/real_rickshaw.gd")
	for style in 3:
		var r: Node3D = RealRickshaw.make(Color.YELLOW, Color.MAGENTA, style)
		check(r.has_meta("real"), "marked real, so nobody repaints it")
		eq((r.get_meta("wheels") as Array).size(), 3, "three wheels to spin")
		var body: MeshInstance3D = r.get_meta("body")
		eq(body.mesh.get_surface_count(), 7, "paint, cloth, chrome, steel, rubber, vinyl, wood")
		check(not (r.get_meta("rider") as Node3D).visible, "no cartoon rider")
		r.free()


func test_google_sign_in_says_what_went_wrong() -> void:
	var Cloud = load("res://scripts/ui/cloud.gd")
	eq(Cloud.google_error("CANCELLED"), "CANCELLED", "the picker closed")
	eq(Cloud.google_error("CANCELLED activity is cancelled by the user."), "CANCELLED", "the picker closed, with its reason")
	eq(Cloud.google_error("CANCELLED [16] Account reauth failed."), "GOOGLE_SETUP", "the app not in the Google project, reported as a cancel")
	eq(Cloud.google_error("popup_closed"), "CANCELLED", "the browser's popup closed")
	eq(Cloud.google_error("NO_ACCOUNT"), "NO_ACCOUNT", "no account on the phone")
	eq(Cloud.google_error("ERROR android.credentials.GetCredentialException.TYPE_UNKNOWN [28444] Developer console is not set up correctly."), "GOOGLE_SETUP", "the app's key not in the project")
	eq(Cloud.google_error("ERROR android.credentials.GetCredentialException.TYPE_NO_CREDENTIAL No credentials available"), "NO_ACCOUNT", "no credential")
	eq(Cloud.google_error("ERROR android.credentials.GetCredentialException.TYPE_INTERRUPTED"), "ERROR_TYPE_INTERRUPTED", "anything else: kept, short")


func test_no_looping_tween_can_outlive_what_it_moves() -> void:
	# A looping tween on a node that is freed spins forever in a release
	# build (the day's end froze at the card): every set_loops() must be on
	# a tween made by the node it moves (node.create_tween()), never a bare
	# create_tween() on a parent that lives on.
	var bad: Array[String] = []
	for path in _scripts("res://scripts"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var line: String = lines[i]
			if line.contains("set_loops(") and (line.contains("= create_tween()") or line.contains("\tcreate_tween()")):
				bad.append("%s:%d" % [path, i + 1])
	check(bad.is_empty(), "looping tweens not bound to what they move: %s" % [bad])


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out

