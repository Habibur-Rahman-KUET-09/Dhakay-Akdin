## The menus around the days (§৩, §৫), painted like a rickshaw. First a
## title page; then the mohalla: a bar with the level, savings, stars and
## the run of days; the street with the three characters to pick; today's
## challenge, the season and a chapter waiting; and the big button into
## the day. Picking a character opens a sheet to get ready (where to ride,
## today's Dhaka, the target, the school fee, a tip). Along the bottom:
## the shop, the mohalla fund, the story book and the neighbours. Friends
## (codes, the week's list, gifts, the relay day) open from a card.
## Language, graphics, music and the online copy are under Settings.
extends Control

const Look = preload("res://scripts/ui/look.gd")
const Strings = preload("res://scripts/ui/strings.gd")
const Balance = preload("res://scripts/rules/balance.gd")
const Progress = preload("res://scripts/rules/progress.gd")
const CrashWatch = preload("res://scripts/ui/crash_watch.gd")
const Graphics = preload("res://scripts/ui/graphics.gd")
const Story = preload("res://scripts/rules/story.gd")
const Neighbours = preload("res://scripts/rules/neighbours.gd")
const StoryPlayer = preload("res://scripts/ui/story_player.gd")
const Cloud = preload("res://scripts/ui/cloud.gd")
const Calendar = preload("res://scripts/rules/calendar.gd")
const Music = preload("res://scripts/ui/music.gd")
const Voice = preload("res://scripts/ui/voice.gd")
const People = preload("res://scripts/world/people.gd")
const Sfx = preload("res://scripts/ui/sfx.gd")
const Activity = preload("res://scripts/ui/activity.gd")
const Driving = preload("res://scripts/ui/driving.gd")
const Goods = preload("res://scripts/rules/goods.gd")
const CardArt = preload("res://scripts/ui/card_art.gd")
const Volumes = preload("res://scripts/ui/volumes.gd")
const DayGuard = preload("res://scripts/ui/day_guard.gd")
const Reminder = preload("res://scripts/ui/reminder.gd")
## Each character's small picture (textures/ui/<name>.png, tool/make_faces.py).
const CAST_FACE := {"rickshaw": "rahim", "tea": "monir", "bus": "babu", "fuchka": "julekha", "delivery": "ratul",
		"hawker": "kashem", "boat": "haripada"}
const ReadAloud = preload("res://scripts/ui/read_aloud.gd")
const Friends = preload("res://scripts/rules/friends.gd")
const Moments = preload("res://scripts/ui/moments.gd")
const LiveWeather = preload("res://scripts/ui/live_weather.gd")
const StopView = preload("res://scripts/world/stop_view.gd")
const Leaderboard = preload("res://scripts/rules/leaderboard.gd")
const League = preload("res://scripts/rules/league.gd")
const Ranked = preload("res://scripts/rules/ranked.gd")
const Cards = preload("res://scripts/rules/cards.gd")
const Season = preload("res://scripts/rules/season.gd")
const Stickers = preload("res://scripts/ui/stickers.gd")
const School = preload("res://scripts/rules/school.gd")
const Share = preload("res://scripts/ui/share.gd")
const Juice = preload("res://scripts/ui/juice.gd")
const Race = preload("res://scripts/rules/race.gd")
const Together = preload("res://scripts/rules/together.gd")
const Showcase = preload("res://scripts/ui/showcase.gd")
const Unlocks = preload("res://scripts/rules/unlocks.gd")
const Prefs = preload("res://scripts/ui/prefs.gd")
const IdCard = preload("res://scripts/ui/id_card.gd")

## The home page by night: a deep blue behind the cards.
const NIGHT_BG := Color("1E2433")
## Each festival's colour on the home page.
const FEST_TINTS := {"eid_fitr": Color("2E9E6B"), "eid_adha": Color("2E9E6B"), "boishakh": Color("E2432A"),
	"falgun": Color("F6B800"), "ekushe": Color("546E7A"), "shadhinota": Color("1F7A50"), "bijoy": Color("1F7A50")}
const WHO := ["rickshaw", "tea", "bus", "fuchka", "delivery", "hawker", "boat"]
const PAGES := ["hub", "shop", "fund", "story", "people"]
const PAGE_ICONS := {"hub": "home", "shop": "bag", "fund": "town", "story": "book", "people": "people", "board": "flag"}
const UPGRADE_ICONS := {
	"new_rickshaw": "rickshaw", "battery_rickshaw": "bolt", "bench": "bench", "second_kettle": "kettle",
	"awning": "awning", "fridge": "fridge", "notebook": "ledger", "change_bag": "purse", "loud_voice": "voice",
	"stool": "bench", "umbrella": "rain", "doi": "kettle",
	"gear_cycle": "bolt", "hot_bag": "bag", "raincoat": "rain",
	"big_basket": "bag", "masala": "star", "cooler": "fridge",
	"new_oars": "bolt", "chhoi": "awning", "big_boat": "bench",
}
const PROJECT_ICONS := {"street_lights": "lamp", "drain_cleaning": "drain", "bus_shelter": "shelter"}

## The title page shows once each time the game opens.
static var _title_done := false

var s := Strings.new()
var b := Balance.new()
var progress: Progress
var _crash := ""
var _lowered := false
var story := Story.new()
var neighbours := Neighbours.new()
## Where to go once an opening chapter has been read.
var _then_scene := ""
var cloud: Cloud
var music: Music
## The character picked on the street ("" until the page first opens on
## today's character), the page showing, the character whose sheet is
## open (""), the shop's character, and whether the settings show.
var _tab := ""
var _page := "hub"
var _sheet := ""
var _shop_who := ""
var _settings_open := false
## The settings' thanks (credits) shown.
var _credits_open := false
## How far each overlay (by its title) was scrolled.
var _overlay_scroll := {}
## The voice check (from the settings): every speaker's lines to hear.
var _voice_check_open := false
## The first-day guide's step (0..GUIDE_STEPS-1), or -1 when not shown.
var _guide_at := -1
var _guide_voice: Voice
const GUIDE_STEPS := 4
var _check_player: AudioStreamPlayer
var _check_queue: Array = []
## Which of each speaker's lines plays next.
var _check_at := {}
## Friends: what just happened (a prize, gifts), the note under the
## buttons on their page, and whether they are being brought up to date.
var _friends_news: Array = []
var _friends_note: Label
var _friends_busy := false
## Leaderboards: stars just won, the list showing (period, character),
## the rows fetched for it and my place.
var _board_news: Array = []
var _lb_period := "day"
var _lb_who := "all"
var _lb_rows: Array = []
var _lb_rank := 0
var _lb_state := ""
## This week's area league as fetched: {area: {count, sum}}; "" / loading / ok.
var _league_now := {}
var _league_state := ""
## The school league: "", "loading" or "ok"; its board rows.
var _school_state := ""
var _school_rows: Array = []
## Last week's tournament prize, paid when the home opened in a new week.
var _rank_paid := {}
## Eid salami given when the home opened on an Eid day.
var _salami := {}
## The story open over the home page (an index in _stories()), or -1.
var _story_at := -1
## The story to come back to from a page or sheet opened from it (-1: none).
var _story_back := -1
var _story_back_page := ""
var _swipe_from := Vector2.ZERO
var _show: Node
## Reading aloud: on (kept from the setting), and a finger held down
## (where, since when) to read what is under it.
var _read_aloud := false
var _hold_at := -1.0
var _hold_pos := Vector2.ZERO


func _ready() -> void:
	Volumes.setup(get_tree())
	s.lang = Strings.saved_lang()
	_crash = CrashWatch.last_crash()
	# A crash in a 3D scene: next time, go easy on the graphics chip.
	if _crash != "" and Graphics.level() == "high":
		Graphics.save_level("low")
		_lowered = true
	progress = Progress.new(b)
	_rank_paid = Ranked.claim(progress.data, b, progress.date())
	_salami = progress.claim_salami()
	if not _rank_paid.is_empty() or not _salami.is_empty():
		progress.save()
	_read_aloud = ReadAloud.wanted()
	cloud = Cloud.new()
	add_child(cloud)
	music = Music.new()
	# The theme song on the home screen: the tune people hum.
	music.track = "tune_theme"
	music.volume_db = -6.0
	add_child(music)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if not _title_done:
		_page = "title"
	_build()
	_backup()


## Copies the save online if it has changed since the last copy.
func _backup() -> void:
	if cloud.enabled() and int(progress.data.day) != cloud.last_day:
		if await cloud.upload(progress.data) == "":
			_build()
	# And friends: my card out, theirs and their gifts in.
	_refresh_friends()


func _build() -> void:
	# A story being read stays (a copy online finishing behind it used to
	# rebuild the page and take the story away mid-way).
	for c in get_children():
		if c != cloud and c != music and not (c is StoryPlayer and not c.is_queued_for_deletion()):
			c.queue_free()
	if _tab == "":
		_tab = progress.featured()
	if _shop_who == "":
		_shop_who = _tab if progress.open_characters().has(_tab) else "rickshaw"
	var bg := ColorRect.new()
	bg.color = NIGHT_BG if _page == "hub" and Prefs.night() else Look.CREAM
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if _page == "title":
		_title_page()
	else:
		_app_page()
	if _sheet != "":
		_start_sheet(_sheet)
	if _settings_open:
		_settings()
	if _voice_check_open:
		_voice_check()
	if _story_at >= 0:
		_story_view()
	if _guide_at >= 0:
		_guide()
	for c in get_children():
		if c is StoryPlayer:
			move_child(c, -1)
	if _page == "hub" and _sheet == "" and not _settings_open and _story_at < 0 and _guide_at < 0:
		_family_scene.call_deferred()
		var fresh := Unlocks.newly_open(progress.data)
		if not fresh.is_empty():
			progress.save()
			_unlock_pop(fresh)


## From the title page into the mohalla.
func enter() -> void:
	# Whether Dhaka had fog this morning (for the street's winter fog).
	LiveWeather.refresh(self, progress.date())
	# The evening reminder, as the settings say (and in today's language).
	Reminder.apply(s)
	# The very first time: Rahim Chacha tells the new player how it goes.
	if int(progress.data.get("day", 0)) == 0 and not bool(progress.data.get("guided", false)):
		_guide_at = 0
	_title_done = true
	_page = "hub"
	_build()


func show_page(page: String) -> void:
	_title_done = true
	if _page == "friends" and page != "friends":
		_friends_news = []
	if _page == "board" and page != "board":
		_board_news = []
		_league_state = ""
	# A story's button that leads to a page (the pass's "open"): the page
	# comes up instead of the story, not under it, and going back from that
	# page comes back to the story, where the others still are.
	if _story_at >= 0 and page != "hub":
		_story_back = _story_at
		_story_back_page = page
		_story_at = -1
	elif _story_back >= 0:
		if page == "hub" and _page == _story_back_page:
			_story_at = _story_back
		_story_back = -1
	_page = page
	_sheet = ""
	_build()
	if page == "friends":
		_refresh_friends()
	if page == "board":
		_load_board()


func open_sheet(who: String) -> void:
	_tab = who
	_sheet = who
	if _story_at >= 0:
		_story_back = _story_at
		_story_back_page = "sheet"
	_story_at = -1
	_build()


func _close_sheet() -> void:
	_sheet = ""
	if _story_back >= 0 and _story_back_page == "sheet":
		_story_at = _story_back
	_story_back = -1
	_build()


# --- The title page -------------------------------------------------------------


func _title_page() -> void:
	var room := Look.safe_insets(get_viewport())
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_top = room.x
	col.offset_bottom = -room.y
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(Look.band(24))
	var art_box := Control.new()
	art_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_box.clip_contents = true
	art_box.custom_minimum_size = Vector2(0, 260)
	col.add_child(art_box)
	var art := TextureRect.new()
	art.texture = Look.icon_texture("title_art", 540)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art_box.add_child(art)
	var kicker_row := CenterContainer.new()
	kicker_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	kicker_row.offset_top = 22
	kicker_row.offset_bottom = 70
	art_box.add_child(kicker_row)
	# The seven, small, in a row: whose days these are.
	var strip := PanelContainer.new()
	var st := Look.card(Look.OUTLINE, 24, 0)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	strip.add_theme_stylebox_override("panel", st)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var faces := HBoxContainer.new()
	faces.add_theme_constant_override("separation", 6)
	faces.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(faces)
	for who in CHECK_HEROES:
		faces.add_child(_face_tile(who, 38))
	kicker_row.add_child(strip)

	var low := MarginContainer.new()
	for side in ["left", "right"]:
		low.add_theme_constant_override("margin_" + side, 28)
	low.add_theme_constant_override("margin_top", 10)
	low.add_theme_constant_override("margin_bottom", 22)
	col.add_child(low)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	low.add_child(box)
	var name_label := Look.title(s.t("appTitle"), 80, Look.MAGENTA)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var tagline := Look.label(s.t("titleTagline"), 18, true)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tagline)
	var play := Look.chunky(s.t("playGame"), Look.YELLOW, Look.OUTLINE, 30, 8, 22)
	play.name = "Play"
	play.icon = Look.icon_texture("play", 26)
	play.add_theme_constant_override("icon_max_width", 26)
	play.custom_minimum_size = Vector2(0, 84)
	play.pressed.connect(enter)
	box.add_child(play)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var day := int(progress.data.day)
	var status := Look.label(s.t("titleNew") if day == 0 else s.t("titleStatus", {"n": day, "level": progress.level()}), 15, true, Look.MUTED)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(status)
	var gear := Look.chunky(s.t("settings"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	gear.name = "Settings"
	gear.autowrap_mode = TextServer.AUTOWRAP_OFF
	gear.pressed.connect(_open_settings)
	row.add_child(gear)
	box.add_child(row)
	col.add_child(Look.band(24))


# --- The app pages: the bar on top, a page, the menu below ---------------------


func _app_page() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	col.add_child(_top_bar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# A finger has to move a little before it scrolls, so taps stay taps.
	scroll.scroll_deadzone = 12
	col.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	margin.add_theme_constant_override("margin_top", 0 if _page == "hub" else 14)
	margin.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	match _page:
		"shop":
			_shop_page(page)
		"fund":
			_fund_page(page)
		"story":
			_story_page(page)
		"people":
			_people_page(page)
		"friends":
			_friends_page(page)
		"board":
			_board_page(page)
		"together":
			_together_page(page)
		"cards":
			_cards_page(page)
		"season":
			_season_page(page)
		"stickers":
			_stickers_page(page)
		_:
			_hub_page(page, margin)
	_let_scroll(margin)
	if _page == "hub":
		col.add_child(_play_button())
	col.add_child(_nav())


## Level (with a ring of XP), savings, stars, the run of days, settings.
func _top_bar() -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Look.CREAM
	style.border_color = Look.OUTLINE
	style.border_width_bottom = 3
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4 + Look.safe_insets(get_viewport()).x
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	row.add_child(_tappable(_level_badge(), "level"))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(stats)
	stats.add_child(_tappable(_stat("coin", str(int(progress.data.taka))), "taka"))
	stats.add_child(_tappable(_stat("star", str(int(progress.data.tara))), "tara"))
	stats.add_child(_tappable(_stat("flame", str(int(progress.data.streak.count))), "streak"))
	var gear := _square_button("gear", s.t("settings"))
	gear.name = "Settings"
	gear.pressed.connect(_open_settings)
	row.add_child(gear)
	return panel


## `c` with a see-through button over it that opens what it counts.
func _tappable(c: Control, what: String) -> Control:
	var wrap := MarginContainer.new()
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.add_child(c)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tap := Button.new()
	tap.name = "Info_" + what
	tap.flat = true
	for state in ["normal", "hover", "pressed", "focus"]:
		tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tap.pressed.connect(func():
		Juice.tap()
		_info(what))
	wrap.add_child(tap)
	return wrap


## What a number on the top bar means, and where it goes from here.
func _info(what: String) -> void:
	var rows := []
	match what:
		"level":
			var lv := progress.level()
			var need := progress.to_next(lv)
			rows.append(_info_head("star", s.t("infoLevel", {"n": lv}), Look.PARROT))
			rows.append(Look.bar(progress.xp(), need, Look.PARROT, 18))
			rows.append(_info_line(s.t("infoLevelNext", {"xp": maxi(0, need - progress.xp()), "n": lv + 1})))
			rows.append(_info_line(s.t("infoLevelHow")))
			rows.append(Look.label(s.t("infoLevelOpens"), 16, true))
			var opens := [["tea", "tea_stall"], ["bus", "bus"], ["fuchka", "fuchka"], ["delivery", "delivery"], ["hawker", "hawker"], ["boat", "boat"]]
			for pair in opens:
				var who := str(pair[0])
				var at := int(b.n("unlocks." + str(pair[1])))
				var open := progress.unlocked(str(pair[1]))
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				row.add_child(_face_tile(str(CAST_FACE[who]), 40))
				var l := Look.label(s.t(_name_key(who)), 16, true, Look.OUTLINE if open else Look.MUTED)
				l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(l)
				row.add_child(Look.icon("check" if open else "lock", 24, Look.PARROT if open else Look.MUTED))
				var at_l := Look.label(s.t("infoAtLevel", {"n": at}), 14, false, Look.MUTED)
				at_l.autowrap_mode = TextServer.AUTOWRAP_OFF
				at_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				row.add_child(at_l)
				rows.append(row)
		"taka":
			rows.append(_info_head("coin", s.t("infoTaka", {"n": int(progress.data.taka)}), Look.YELLOW))
			rows.append(_info_line(s.t("infoTakaWhat")))
			rows.append(_info_pair(s.t("schoolTitle"), "%d / %d" % [int(progress.data.rickshaw.school), progress.school_goal()]))
			rows.append(_info_pair(s.t("fundTitle"), s.t("takaN", {"n": int(progress.data.fund)})))
			var days: Array = progress.data.get("history", [])
			if not days.is_empty():
				rows.append(Look.label(s.t("infoLastDays"), 16, true))
				for h in days.slice(0, 5):
					rows.append(_info_pair(s.t("infoDayN", {"n": int(h.get("day", 0)), "who": s.t(_name_key(str(h.get("who", "rickshaw"))))}), s.t("takaN", {"n": int(h.get("earned", 0))})))
			rows.append(_info_go(s.t("nav_shop"), "shop"))
		"tara":
			rows.append(_info_head("star", s.t("infoTara", {"n": int(progress.data.tara)}), Look.YELLOW))
			rows.append(Look.label(s.t("infoTaraGet"), 16, true))
			for k in ["infoTaraGet1", "infoTaraGet2", "infoTaraGet3", "infoTaraGet4"]:
				rows.append(_info_line("• " + s.t(k)))
			rows.append(Look.label(s.t("infoTaraUse"), 16, true))
			rows.append(_info_line(s.t("infoTaraUseLine", {"n": int(b.n("unlocks.early_unlock_tara"))})))
			rows.append(_info_go(s.t("nav_shop"), "shop"))
		"streak":
			var st: Dictionary = progress.data.streak
			rows.append(_info_head("flame", s.t("infoStreak", {"n": int(st.count)}), Look.VERMILION))
			rows.append(_info_line(s.t("infoStreakBest", {"n": int(st.get("best", 0))})))
			rows.append(_info_line(s.t("infoStreakHow")))
			# The week's ladder: what each day in a row pays.
			var ladder := HBoxContainer.new()
			ladder.add_theme_constant_override("separation", 4)
			var rewards: Array = b.at("tara.streak")
			var step := int(st.count) % (rewards.size() + 1)
			for k in rewards.size() + 1:
				var cell := VBoxContainer.new()
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				cell.add_theme_constant_override("separation", 2)
				var done := k < step or (step == 0 and int(st.count) > 0)
				var tile := _icon_tile("flame" if k < rewards.size() else "star", Look.VERMILION if done else Color("ECE6DA"), Color.WHITE if done else Look.MUTED, 38)
				tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				cell.add_child(tile)
				var t := Look.label("+" + s.num(str(int(rewards[k]))) if k < rewards.size() else s.t("infoHood"), 12, true, Look.OUTLINE)
				t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				t.autowrap_mode = TextServer.AUTOWRAP_OFF
				cell.add_child(t)
				ladder.add_child(cell)
			rows.append(ladder)
			var tm := progress.tomorrow()
			rows.append(_info_line(s.t("tmrStreak", {"n": int(tm.streak), "pays": s.t("tmrHood") if str(tm.gift) != "" else s.t("plusStars", {"n": int(tm.stars)})})))
	_overlay(s.t("info_" + what), rows)


func _info_head(icon_name: String, text: String, fill: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_icon_tile(icon_name, fill, Look.OUTLINE, 52))
	var l := Look.label(text, 22, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


func _info_line(text: String) -> Label:
	var l := Look.label(text, 15, false, Look.OUTLINE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _info_pair(left: String, right: String) -> Control:
	var row := HBoxContainer.new()
	var a := Look.label(left, 15, false)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(a)
	var v := Look.label(right, 15, true)
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(v)
	return row


func _info_go(text: String, page: String) -> Control:
	var go := Look.chunky(text, Look.YELLOW, Look.OUTLINE, 17, 4, 14)
	go.custom_minimum_size = Vector2(0, 54)
	go.pressed.connect(func():
		for c in get_children():
			if c is ColorRect and c.get_child_count() > 0 and c.get_child(0) is PanelContainer:
				c.queue_free()
		show_page(page))
	return go


func _stat(icon_name: String, text: String) -> Control:
	var p := Look.pill(icon_name, text, Color.WHITE, Look.OUTLINE, 17)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## The level in a white disc, its XP towards the next level as a ring.
func _level_badge() -> Control:
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(62, 62)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var share := float(progress.xp()) / maxf(1.0, float(progress.to_next(progress.level())))
	var paint := func():
		var c := badge.size / 2
		badge.draw_circle(c, 29, Look.OUTLINE)
		badge.draw_circle(c, 26, Color.WHITE)
		badge.draw_arc(c, 21, 0, TAU, 48, Color("E9DCC3"), 6, true)
		if share > 0.0:
			badge.draw_arc(c, 21, -PI / 2, -PI / 2 + TAU * clampf(share, 0.0, 1.0), 48, Look.PARROT, 6, true)
	badge.draw.connect(paint)
	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(center)
	var number := Look.label(str(progress.level()), 24, true)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	center.add_child(number)
	return badge


func _square_button(icon_name: String, tip: String) -> Button:
	var gear := Look.chunky("", Color.WHITE, Look.OUTLINE, 14, 3, 14)
	gear.icon = Look.icon_texture(icon_name, 26)
	gear.add_theme_constant_override("icon_max_width", 26)
	gear.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gear.custom_minimum_size = Vector2(52, 52)
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.tooltip_text = tip
	return gear


## The five pages along the bottom, on a dark strip.
func _nav() -> Control:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Look.OUTLINE
	style.content_margin_top = 8
	style.content_margin_bottom = 4 + Look.safe_insets(get_viewport()).y
	style.content_margin_left = 4
	style.content_margin_right = 4
	panel.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	panel.add_child(row)
	var pages := PAGES.duplicate()
	if Unlocks.is_open(progress.data, "board") and cloud.enabled():
		pages.insert(1, "board")
	for page in pages:
		var on: bool = page == _page
		var ink: Color = Look.YELLOW if on else Look.CREAM
		var button := Button.new()
		button.name = "Nav_" + page
		button.flat = true
		button.text = s.t("nav_" + page)
		button.icon = Look.icon_texture(PAGE_ICONS[page], 28)
		button.add_theme_constant_override("icon_max_width", 28)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 62)
		button.add_theme_font_override("font", Look.font(Look.BOLD if on else Look.SEMIBOLD))
		button.add_theme_font_size_override("font_size", 14)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color",
				"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
			button.add_theme_color_override(state, ink)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(show_page.bind(page))
		row.add_child(button)
	return panel


## A page's name, painted.
func _page_title(text: String, extra := "") -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var t := Look.title(text, 40, Look.OUTLINE, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(t)
	if extra != "":
		var e := Look.label(extra, 15, true, Look.MUTED)
		e.autowrap_mode = TextServer.AUTOWRAP_OFF
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(e)
	return row


# --- The mohalla --------------------------------------------------------------


func _hub_page(page: VBoxContainer, margin: MarginContainer) -> void:
	# One screen: stories along the top, today's character big in the
	# middle, the way into the day under it (no long list to scroll).
	margin.add_theme_constant_override("margin_left", 0)
	margin.add_theme_constant_override("margin_right", 0)
	page.add_theme_constant_override("separation", 6)
	if _crash != "":
		page.add_child(_padded(_crash_card()))
	page.add_child(_stories_row())
	page.add_child(_stage())
	var version := Look.label("%s · %s" % [s.t("testBuild"), ProjectSettings.get_setting("application/config/version", "dev")], 11, false, Color("8A8178"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(version)


func _padded(c: Control) -> Control:
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_child(c)
	return pad


# --- Stories (the round buttons along the top) -----------------------------------


## What the round buttons hold, in order: each an id, an icon, a name, a
## token (seen when it last matched) and the cards it shows (or a page to
## go to).
func _stories() -> Array:
	var list: Array = []
	var date := progress.date()
	# The player's own card first: theirs to show off.
	list.append({"id": "me", "icon": str(IdCard.FACES.get(IdCard.favourite(progress.data), IdCard.FACES.rickshaw)[0]), "painted": true,
		"label": s.t("stMe"), "token": "1", "make": func() -> Array:
			var centre := CenterContainer.new()
			centre.add_child(IdCard.view(progress, s))
			var share := Look.chunky(s.t("idShare"), Look.YELLOW, Look.OUTLINE, 19, 5, 18)
			share.name = "IdShare"
			share.custom_minimum_size = Vector2(0, 60)
			share.pressed.connect(_share_id)
			return [centre, share]})
	var waiting := story.waiting(progress.data)
	if not waiting.is_empty():
		var c: Dictionary = waiting[0]
		list.append({"id": "chapter", "icon": "book", "label": s.t("stChapter"), "token": str(c.id), "make": func() -> Array: return [_chapter_card(c)]})
	if not _salami.is_empty():
		list.append({"id": "salami", "icon": "purse", "label": s.t("stSalami"), "token": date, "make": func() -> Array: return [_salami_card()]})
	var friends_open := Unlocks.is_open(progress.data, "friends")
	if progress.challenge().size() > 0 or friends_open:
		list.append({"id": "challenge", "icon": "target", "label": s.t("stChallenge"), "token": date, "make": func() -> Array:
			var cards: Array = []
			var c := _challenge_card()
			if c != null:
				cards.append(c)
			if friends_open:
				cards.append(_traffic_card())
				cards.append(_ranked_card())
			return cards})
	if Unlocks.is_open(progress.data, "pass"):
		var due := Season.waiting(progress.data, date)
		list.append({"id": "pass", "icon": "star", "label": s.t("stPass"), "token": "%s %d" % [Season.id_of(date), Season.open_tiers(progress.data, date)],
			"badge": due, "make": func() -> Array: return [_pass_card()]})
	if Unlocks.is_open(progress.data, "cards"):
		list.append({"id": "cards", "icon": "plate_tiger", "label": s.t("stCards"), "token": str(Cards.of(progress.data).size()), "make": func() -> Array: return [_album_card()]})
	if friends_open:
		list.append({"id": "friends", "icon": "people", "label": s.t("stFriends"), "token": date, "make": func() -> Array:
			var cards: Array = [_together_card()]
			if cloud.enabled():
				cards.append(_online_card())
			var f := _friends_card()
			if f != null:
				cards.append(f)
			cards.append(_stickers_card())
			return cards})
	if Unlocks.is_open(progress.data, "board") and cloud.enabled():
		list.append({"id": "board", "icon": "flag", "label": s.t("stBoard"), "token": date, "go": "board"})
	list.append({"id": "news", "icon": _weather_icon(), "label": s.t("stNews"), "token": date, "make": func() -> Array: return [_season_card(), _news_card()]})
	return list


func _story_fresh(item: Dictionary) -> bool:
	var seen: Dictionary = progress.data.get("seen_stories", {})
	return str(seen.get(item.id, "")) != str(item.token)


func _story_seen(item: Dictionary) -> void:
	if not progress.data.has("seen_stories"):
		progress.data["seen_stories"] = {}
	if str(progress.data.seen_stories.get(item.id, "")) != str(item.token):
		progress.data.seen_stories[item.id] = str(item.token)
		progress.save()


func _stories_row() -> Control:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, 98)
	scroll.scroll_deadzone = 12
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	pad.add_theme_constant_override("margin_top", 8)
	scroll.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	pad.add_child(row)
	var items := _stories()
	for i in items.size():
		row.add_child(_story_dot(items[i], i))
	return scroll


func _story_dot(item: Dictionary, i: int) -> Control:
	var fresh := _story_fresh(item)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(70, 0)
	col.add_theme_constant_override("separation", 3)
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(holder)
	var ring := Panel.new()
	ring.custom_minimum_size = Vector2(62, 62)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	# New: a magenta disc ringed in yellow; seen: sand, quiet.
	style.bg_color = Look.MAGENTA if fresh else Look.SAND
	style.border_color = Look.YELLOW if fresh else Color("C9C0B2")
	style.set_border_width_all(4 if fresh else 2)
	style.set_corner_radius_all(31)
	style.anti_aliasing = true
	ring.add_theme_stylebox_override("panel", style)
	holder.add_child(ring)
	var painted := str(item.icon).begins_with("plate_") or bool(item.get("painted", false))
	var ic := Look.icon(str(item.icon), 34, Color.WHITE if fresh or painted else Look.OUTLINE)
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ic.grow_vertical = Control.GROW_DIRECTION_BOTH
	ic.offset_left = -17
	ic.offset_right = 17
	ic.offset_top = -17
	ic.offset_bottom = 17
	ring.add_child(ic)
	if int(item.get("badge", 0)) > 0:
		var badge := Look.pill("", str(int(item.badge)), Look.VERMILION, Color.WHITE, 11)
		badge.position = Vector2(40, -4)
		ring.add_child(badge)
	var ink := Look.CREAM if Prefs.night() else Look.OUTLINE
	var name := Look.label(str(item.label), 12, fresh, ink if fresh else (Color("A9B1C6") if Prefs.night() else Look.MUTED))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(name)
	# The whole circle and its name are one button, drawn over them (a
	# MarginContainer gives both the full size; inside the column the
	# button would be a row of no size, and nothing to tap).
	var wrap := MarginContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(col)
	var tap := Button.new()
	tap.name = "Story_" + str(item.id)
	tap.flat = true
	tap.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "focus"]:
		tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	tap.pressed.connect(_open_story.bind(i))
	wrap.add_child(tap)
	return wrap


func _share_id() -> void:
	var img: Image = await IdCard.picture(self, progress, s)
	var line := "%s %s" % [s.t("idShareLine"), "https://pranerdhaka.web.app"]
	if not Share.image(img, "dhakabashi", line):
		_open_whatsapp_text(line)


func _open_story(i: int) -> void:
	var items := _stories()
	if i < 0 or i >= items.size():
		return
	Juice.tap()
	var item: Dictionary = items[i]
	if item.has("go"):
		_story_seen(item)
		show_page(str(item.go))
		return
	_story_at = i
	_build()


func _close_story() -> void:
	_story_at = -1
	_build()


## Over everything: one story's cards, bars for where it is among them, the
## way to the one before or after (or a swipe), and out.
func _story_view() -> void:
	var items := _stories().filter(func(x): return not x.has("go"))
	var all := _stories()
	if _story_at < 0 or _story_at >= all.size() or all[_story_at].has("go"):
		_story_at = -1
		return
	var item: Dictionary = all[_story_at]
	var at := items.find(item)
	_story_seen(item)
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.09, 0.11, 0.94)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var room := Look.safe_insets(get_viewport())
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_top = room.x
	col.offset_bottom = -room.y
	col.add_theme_constant_override("separation", 10)
	shade.add_child(col)
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	for k in items.size():
		var bar := ColorRect.new()
		bar.color = Look.YELLOW if k <= at else Color(1, 1, 1, 0.25)
		bar.custom_minimum_size = Vector2(0, 4)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.add_child(bar)
	col.add_child(bars)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(Look.icon(str(item.icon), 30, Color.WHITE))
	var title := Look.label(str(item.label), 22, true, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := Look.chunky(s.t("close"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	close.name = "StoryClose"
	close.autowrap_mode = TextServer.AUTOWRAP_OFF
	close.pressed.connect(_close_story)
	head.add_child(close)
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	col.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	for c in (item.make as Callable).call():
		if c != null:
			box.add_child(c)
	_let_scroll(box)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	var prev := Look.chunky(s.t("storyPrev"), Color.WHITE, Look.OUTLINE, 17, 4, 16)
	prev.name = "StoryPrev"
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev.disabled = at <= 0
	prev.pressed.connect(_story_step.bind(-1))
	nav.add_child(prev)
	var last := at >= items.size() - 1
	var next := Look.chunky(s.t("close") if last else s.t("storyNext"), Look.YELLOW, Look.OUTLINE, 17, 4, 16)
	next.name = "StoryNext"
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.pressed.connect(_close_story if last else _story_step.bind(1))
	nav.add_child(next)
	col.add_child(nav)
	shade.gui_input.connect(_story_swipe)


func _story_step(d: int) -> void:
	var all := _stories()
	var k := _story_at + d
	while k >= 0 and k < all.size() and all[k].has("go"):
		k += d
	if k < 0 or k >= all.size():
		_close_story()
		return
	Juice.tap()
	_story_at = k
	_build()


func _story_swipe(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_swipe_from = e.position
		else:
			var d: Vector2 = e.position - _swipe_from
			if d.y > 140 and absf(d.x) < d.y:
				_close_story()
			elif absf(d.x) > 70 and absf(d.x) > absf(d.y):
				_story_step(-1 if d.x > 0 else 1)


# --- Today's character, big -------------------------------------------------------


## The middle of the home page: the character picked, in 3D with their
## things, their name and a line of theirs; swipe (or the arrows, or a face
## below) for another; a tap gets them ready for the day.
func _stage() -> Control:
	var who := _tab
	var open := progress.open_characters().has(who)
	var stage := Control.new()
	stage.name = "Stage"
	var room := Look.safe_insets(get_viewport())
	var h := get_viewport_rect().size.y - 72.0 - 98.0 - 102.0 - 76.0 - room.x - room.y - 30.0
	stage.custom_minimum_size = Vector2(0, clampf(h, 380.0, 640.0))
	stage.clip_contents = true
	var art := TextureRect.new()
	art.texture = Look.icon_texture("mohalla", 540)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	var night := Prefs.night()
	art.modulate = Color(0.4, 0.45, 0.65, 0.55) if night else Color(1, 1, 1, 0.4)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(art)
	var glow := ColorRect.new()
	glow.color = _colour_of(who).lerp(NIGHT_BG, 0.75) if night else _colour_of(who).lerp(Look.CREAM, 0.72)
	glow.color.a = 0.55
	# A festival paints the home in its colours; the monsoon in grey-blue.
	var fest := Calendar.new().festival(progress.date())
	var tint: Color = FEST_TINTS.get(str(fest.get("id", "")), Color(0, 0, 0, 0))
	if fest.is_empty() and _season() == "monsoon":
		tint = Color("6F8FAF")
	if tint.a > 0.0:
		glow.color = tint.lerp(NIGHT_BG if night else Look.CREAM, 0.55)
		glow.color.a = 0.6
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(glow)
	if not Calendar.new().festival(progress.date()).is_empty():
		var flags := TextureRect.new()
		flags.texture = Look.icon_texture("bunting", 540)
		flags.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flags.stretch_mode = TextureRect.STRETCH_SCALE
		flags.set_anchors_preset(Control.PRESET_TOP_WIDE)
		flags.offset_bottom = 50
		flags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(flags)
	# A soft spotlight behind them.
	var spot := TextureRect.new()
	var glow_tex := GradientTexture2D.new()
	glow_tex.fill = GradientTexture2D.FILL_RADIAL
	glow_tex.fill_from = Vector2(0.5, 0.5)
	glow_tex.fill_to = Vector2(0.5, 0.0)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1.0, 0.97, 0.85, 0.75 if not night else 0.35), Color(1.0, 0.97, 0.85, 0.0)])
	glow_tex.gradient = ramp
	glow_tex.width = 256
	glow_tex.height = 256
	spot.texture = glow_tex
	spot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spot.set_anchors_preset(Control.PRESET_FULL_RECT)
	spot.offset_left = 40
	spot.offset_right = -40
	spot.offset_top = 20
	spot.offset_bottom = -120
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(spot)
	var show := Showcase.new().setup(who, progress, open, night)
	_show = show
	show.set_anchors_preset(Control.PRESET_FULL_RECT)
	show.offset_bottom = -150
	stage.add_child(show)
	# A tap gets them ready; a swipe goes to the next.
	var touch := Control.new()
	touch.name = "StageTouch"
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_STOP
	touch.gui_input.connect(_stage_input)
	stage.add_child(touch)
	# Where and when, and what opens next.
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 8
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	stage.add_child(top)
	var where_row := HBoxContainer.new()
	where_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where_row.add_child(Look.pill(_weather_icon(), _where_line(), Look.OUTLINE, Look.CREAM, 14, Look.CREAM))
	top.add_child(where_row)
	var coming := Unlocks.next(progress.data)
	if not coming.is_empty():
		var soon_row := HBoxContainer.new()
		soon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		soon_row.add_child(Look.pill("lock", s.t("unlockSoon", {"n": int(coming.days), "what": s.t("feat_" + str(coming.feature))}), Color.WHITE, Look.OUTLINE, 13, Look.OUTLINE))
		top.add_child(soon_row)
	if open and who == progress.featured() and not progress.daily().featured:
		var ribbon_row := HBoxContainer.new()
		ribbon_row.alignment = BoxContainer.ALIGNMENT_END
		ribbon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ribbon := Look.pill("", s.t("tabDouble"), Look.YELLOW, Look.OUTLINE, 15)
		ribbon.rotation_degrees = -4
		ribbon_row.add_child(ribbon)
		top.add_child(ribbon_row)
	# The arrows at the sides.
	for d in [-1, 1]:
		var arrow := Look.chunky("‹" if d < 0 else "›", Color.WHITE, Look.OUTLINE, 30, 3, 26)
		arrow.name = "StagePrev" if d < 0 else "StageNext"
		arrow.custom_minimum_size = Vector2(52, 52)
		arrow.set_anchors_preset(Control.PRESET_CENTER_LEFT if d < 0 else Control.PRESET_CENTER_RIGHT)
		arrow.position = Vector2(8 if d < 0 else -60, -76)
		arrow.pressed.connect(_pick_step.bind(d))
		stage.add_child(arrow)
	# The name plate and a line of theirs, then all the faces.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_bottom = -6
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bottom)
	var plate := _card(Color.WHITE, 18)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate_col := VBoxContainer.new()
	plate_col.add_theme_constant_override("separation", 0)
	plate_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(plate_col)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name := Look.label(s.t(_name_key(who)), 22, true, _deep_of(who) if open else Look.MUTED)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_row.add_child(name)
	var role := Look.label("· " + s.t(_role_key(who)), 14, false, Look.MUTED)
	role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role.clip_text = true
	name_row.add_child(role)
	plate_col.add_child(name_row)
	var line_text := s.t("catch_" + who) if open else s.t("lockedPlate", {"name": s.t(_name_key(who)), "level": int(b.n("unlocks." + _unlock_of(who)))})
	var line := Look.label(line_text, 15, open, Look.OUTLINE)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plate_col.add_child(line)
	bottom.add_child(plate)
	var faces := HBoxContainer.new()
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	faces.add_theme_constant_override("separation", 6)
	bottom.add_child(faces)
	for w in WHO:
		var picked: bool = w == who
		# The face centred, and a button the whole spot's size over it.
		var holder := MarginContainer.new()
		holder.custom_minimum_size = Vector2(52, 52)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(_face(w, 50 if picked else 40, picked, progress.open_characters().has(w)))
		holder.add_child(centre)
		var tap := Button.new()
		tap.name = "Pick_" + w
		tap.flat = true
		for state in ["normal", "hover", "pressed", "focus"]:
			tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		tap.pressed.connect(_pick.bind(w))
		holder.add_child(tap)
		faces.add_child(holder)
	return stage


func _pick(who: String) -> void:
	if who == _tab:
		open_sheet(who)
		return
	Juice.tap()
	_tab = who
	_build()


func _pick_step(d: int) -> void:
	var i := WHO.find(_tab)
	_pick(WHO[(i + d + WHO.size()) % WHO.size()])


func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_swipe_from = e.position
		else:
			var d: Vector2 = e.position - _swipe_from
			if absf(d.x) > 60 and absf(d.x) > absf(d.y):
				_pick_step(-1 if d.x > 0 else 1)
			elif d.length() < 20:
				# A tap on them: they jump, wave and say their line.
				if _show != null and is_instance_valid(_show) and progress.open_characters().has(_tab):
					Juice.tap()
					_show.poke()
				else:
					open_sheet(_tab)


## Something newly opened (a day's play opens one more thing): shown once,
## big, with confetti.
func _unlock_pop(features: Array) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.08, 0.09, 0.11, 0.7)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var panel := _card(Look.CREAM, 24)
	panel.custom_minimum_size = Vector2(440, 0)
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Look.title(s.t("unlockTitle"), 34, Look.MAGENTA, false)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	for f in features:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(_icon_tile({"cards": "plate_tiger", "pass": "star", "friends": "people", "board": "flag"}.get(f, "star"), Look.YELLOW, Look.OUTLINE, 44))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		text.add_child(Look.label(s.t("feat_" + str(f)), 19, true))
		var help := Look.label(s.t("unlock_" + str(f)), 14, false, Look.MUTED)
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(help)
		row.add_child(text)
		col.add_child(row)
	var ok := Look.chunky(s.t("unlockOk"), Look.YELLOW, Look.OUTLINE, 20, 5, 18)
	ok.name = "UnlockOk"
	ok.pressed.connect(shade.queue_free)
	col.add_child(ok)
	Juice.celebrate(shade, "sparkle")


## The street, drawn, with the three characters standing on it: tap one
## to get them ready for the day.
func _street() -> Control:
	var scene := Control.new()
	scene.custom_minimum_size = Vector2(0, 400)
	scene.clip_contents = true
	var art := TextureRect.new()
	art.texture = Look.icon_texture("mohalla", 540)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(art)
	var calendar := Calendar.new()
	var fest := calendar.festival(progress.date())
	if not fest.is_empty():
		var flags := TextureRect.new()
		flags.texture = Look.icon_texture("bunting", 540)
		flags.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		flags.stretch_mode = TextureRect.STRETCH_SCALE
		flags.set_anchors_preset(Control.PRESET_TOP_WIDE)
		flags.offset_top = 0
		flags.offset_bottom = 56
		flags.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.add_child(flags)
	var over := MarginContainer.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		over.add_theme_constant_override("margin_" + side, 10)
	over.add_theme_constant_override("margin_top", 12)
	over.add_theme_constant_override("margin_bottom", 18)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.add_child(over)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(col)
	var where_row := HBoxContainer.new()
	where_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	where_row.add_child(Look.pill(_weather_icon(), _where_line(), Look.OUTLINE, Look.CREAM, 15, Look.CREAM))
	col.add_child(where_row)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(spacer)
	var people := HBoxContainer.new()
	people.add_theme_constant_override("separation", 4)
	people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(people)
	for who in WHO:
		people.add_child(_character_spot(who))
	return scene


## "Mirpur · 22 July · Monsoon", or the festival's name.
func _where_line() -> String:
	var date := progress.date()
	var parts := PackedStringArray([s.t("area_" + progress.rickshaw_area())])
	var m := Calendar.month_of(date)
	if m >= 1 and m <= 12:
		parts.append("%d %s" % [int(date.substr(8, 2)), s.t("month_%d" % m)])
	var fest := Calendar.new().festival(date)
	if not fest.is_empty():
		parts.append(str(fest.name.get(s.lang, fest.name.en)))
	else:
		parts.append(s.t("season_" + _season()))
	return " · ".join(parts)


func _season() -> String:
	var m := Calendar.month_of(progress.date())
	if m >= 6 and m <= 9:
		return "monsoon"
	if m == 12 or m == 1:
		return "winter"
	if m == 4 or m == 5:
		return "hot"
	return "fair"


func _weather_icon() -> String:
	return {"monsoon": "rain", "winter": "fog", "hot": "sun", "fair": "sun"}[_season()]


## One character on the street: a ribbon if it is their double-money day,
## their face in their colour (ringed in yellow when picked, locked if not
## open yet) and their name.
func _character_spot(who: String) -> Control:
	var open := progress.open_characters().has(who)
	var picked: bool = who == _tab
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.alignment = BoxContainer.ALIGNMENT_END
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ribbon_box := CenterContainer.new()
	ribbon_box.custom_minimum_size = Vector2(0, 30)
	ribbon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ribbon_box)
	if open and who == progress.featured() and not progress.daily().featured:
		var ribbon := Look.pill("", s.t("tabDouble"), Look.YELLOW, Look.OUTLINE, 14)
		ribbon.rotation_degrees = -4
		ribbon_box.add_child(ribbon)
	var face_box := CenterContainer.new()
	face_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(face_box)
	# Six or seven on the street: smaller, so all fit across a phone.
	var many := WHO.size() > 5
	var px := 104 if picked else 90
	if WHO.size() > 6:
		px = 66 if picked else 56
	elif many:
		px = 84 if picked else 72
	face_box.add_child(_face(who, px, picked, open))
	var plate_box := CenterContainer.new()
	plate_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(plate_box)
	var name_text := s.t(_name_key(who))
	if not open:
		name_text = s.t("lockedPlate", {"name": name_text, "level": int(b.n("unlocks." + _unlock_of(who)))})
	var plate := Look.pill("", name_text, Color.WHITE, Look.OUTLINE, (11 if WHO.size() > 6 else 13) if many else 15)
	plate_box.add_child(plate)
	# The whole spot is one button, drawn over it.
	var wrap := MarginContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(col)
	var tap := Button.new()
	tap.name = "Pick_" + who
	tap.flat = true
	tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	tap.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tap.pressed.connect(open_sheet.bind(who))
	wrap.add_child(tap)
	return wrap


## A character's face in a disc of their colour.
func _face(who: String, px: int, picked := false, open := true) -> Control:
	var disc := Panel.new()
	disc.custom_minimum_size = Vector2(px, px)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = _colour_of(who) if open else Color("B9B2A6")
	style.border_color = Look.YELLOW if picked else Look.OUTLINE
	style.set_border_width_all(6 if picked else 4)
	style.set_corner_radius_all(px)
	style.anti_aliasing = true
	if picked:
		style.shadow_color = Look.OUTLINE
		style.shadow_size = 3
	disc.add_theme_stylebox_override("panel", style)
	var face := TextureRect.new()
	face.texture = Look.icon_texture({"rickshaw": "rahim", "tea": "monir", "bus": "babu", "fuchka": "julekha", "delivery": "ratul", "hawker": "kashem", "boat": "haripada"}[who], px)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = px * 0.1
	face.offset_right = -px * 0.1
	face.offset_top = px * 0.08
	face.offset_bottom = 0
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not open:
		face.modulate = Color(1, 1, 1, 0.45)
	disc.add_child(face)
	if not open:
		var lock := Look.icon("lock", int(px * 0.38), Look.OUTLINE)
		lock.set_anchors_preset(Control.PRESET_CENTER)
		lock.grow_horizontal = Control.GROW_DIRECTION_BOTH
		lock.grow_vertical = Control.GROW_DIRECTION_BOTH
		disc.add_child(lock)
	return disc


## Today's challenge, and whether it is done.
func _challenge_card() -> Control:
	var c := progress.challenge()
	if c.is_empty():
		return null
	var done: bool = progress.daily().challenge
	var panel := _card(Color.WHITE)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("target", Look.YELLOW, Look.OUTLINE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("todayChallenge", {"name": s.t(_name_key(c.who))}), 14, true, Look.MUTED))
	text.add_child(Look.label(s.t("ch_" + c.id, {"goal": int(c.goal)}), 18, true))
	if done:
		row.add_child(Look.icon("check", 32))
	return panel


## The festival (and its tip), or what the season brings.
func _season_card() -> Control:
	var panel := _card(Color("E8F1FB"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var fest := Calendar.new().festival(progress.date())
	var text := ""
	if not fest.is_empty():
		row.add_child(_icon_tile("flag", Look.MAGENTA, Color.WHITE))
		text = str(fest.name.get(s.lang, fest.name.en))
		if int(fest.tip) > 0:
			text += " · " + s.t("festivalTip", {"n": int(fest.tip)})
	else:
		row.add_child(_icon_tile(_weather_icon(), Look.SKY_DARK, Color.WHITE))
		var season := _season()
		text = s.t({"monsoon": "seasonMonsoon", "winter": "seasonWinter", "hot": "seasonHot", "fair": "seasonFair"}[season])
	var l := Look.label(text, 16, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return panel


## A new story chapter to read.
func _chapter_card(c: Dictionary) -> Control:
	var panel := _card(Color("FDE7F0"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("book", Look.MAGENTA, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	text.add_child(Look.label(s.t("newChapter"), 14, true, Look.MAGENTA))
	text.add_child(Look.label(s.t("storyChapter", {"n": int(c.n), "title": c.title[s.lang]}), 18, true))
	row.add_child(text)
	var read := Look.chunky(s.t("readChapter"), Look.MAGENTA, Color.WHITE, 17, 4, 14)
	read.autowrap_mode = TextServer.AUTOWRAP_OFF
	read.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	read.pressed.connect(_play_chapter.bind(c.id, ""))
	row.add_child(read)
	return panel


## The big way into the day, for the character picked.
func _play_button() -> Control:
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 14)
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_bottom", 12)
	var who := _tab
	var open := progress.open_characters().has(who)
	var ink: Color = Color.WHITE
	var go := Look.chunky("", _deep_of(who) if open else Look.SAND, ink if open else Look.OUTLINE, 20, 7, 22)
	go.name = "PlayDay"
	go.custom_minimum_size = Vector2(0, 84)
	go.pressed.connect(open_sheet.bind(who))
	pad.add_child(go)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -14
	row.offset_bottom = -7
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	go.add_child(row)
	var disc := Panel.new()
	disc.custom_minimum_size = Vector2(56, 56)
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ds := Look.card(Look.YELLOW, 28, 3)
	disc.add_theme_stylebox_override("panel", ds)
	var tri := Look.icon("play", 24)
	tri.set_anchors_preset(Control.PRESET_CENTER)
	tri.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tri.grow_vertical = Control.GROW_DIRECTION_BOTH
	tri.offset_left = -10
	tri.offset_right = 14
	tri.offset_top = -12
	tri.offset_bottom = 12
	disc.add_child(tri)
	row.add_child(disc)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var big := Look.label(s.t("playDay", {"n": int(progress.data.day) + 1}), 26, true, ink if open else Look.OUTLINE)
	big.autowrap_mode = TextServer.AUTOWRAP_OFF
	big.clip_text = true
	text.add_child(big)
	var small := "%s · %s" % [s.t(_name_key(who)), s.t(_role_key(who))]
	if open and who == progress.featured() and not progress.daily().featured:
		small += " · " + s.t("tabDouble")
	var sub := Look.label(small, 15, false, ink if open else Look.OUTLINE)
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	sub.clip_text = true
	text.add_child(sub)
	return pad


# --- Getting ready for the day ---------------------------------------------------


## A sheet over the mohalla: who, where, today's Dhaka, what to aim for,
## a tip, and the way into the day.
func _start_sheet(who: String) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.12, 0.15, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var outside := Button.new()
	outside.flat = true
	outside.set_anchors_preset(Control.PRESET_FULL_RECT)
	outside.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	outside.pressed.connect(_close_sheet)
	shade.add_child(outside)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Look.CREAM
	style.border_color = Look.OUTLINE
	style.border_width_top = 4
	style.corner_radius_top_left = 30
	style.corner_radius_top_right = 30
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 18
	style.content_margin_bottom = 4 + Look.safe_insets(get_viewport()).y
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_top = 80 + Look.safe_insets(get_viewport()).x
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(_face(who, 100, false, progress.open_characters().has(who)))
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 0)
	var n := Look.title(s.t(_name_key(who)), 42, _deep_of(who), false)
	names.add_child(n)
	names.add_child(Look.label("%s · %s" % [s.t(_role_key(who)), s.t("dayN", {"n": int(progress.data.day) + 1})], 16, true))
	head.add_child(names)
	var close := _square_button("close", s.t("close"))
	close.name = "CloseSheet"
	close.pressed.connect(_close_sheet)
	head.add_child(close)
	col.add_child(head)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)

	if not progress.open_characters().has(who):
		_locked_body(body, who)
		_let_scroll(body)
		return
	if who == "rickshaw":
		body.add_child(_caption(s.t("whereTitle")))
		body.add_child(_area_row())
		var race := _race_card()
		if race != null:
			body.add_child(race)
		body.add_child(_night_card())
	body.add_child(_caption(s.t("todayDhaka")))
	body.add_child(_today_chips(who))
	body.add_child(_goals_card(who))
	body.add_child(_tip_card(who))
	_let_scroll(body)

	# Quick days (a minute) for a bus ride or a break: the characters whose
	# day runs on a clock. The bus's runs by its stops, quick or not.
	var timed := ["rickshaw", "tea", "fuchka", "delivery", "hawker", "boat"].has(who)
	if timed:
		var on := progress.quick()
		var quick := Look.chunky(s.t("quickOn") if on else s.t("quickOff"), Look.PARROT if on else Color.WHITE, Color.WHITE if on else Look.OUTLINE, 16, 4, 16)
		quick.name = "QuickDay"
		quick.icon = Look.icon_texture("bolt", 22)
		quick.add_theme_constant_override("icon_max_width", 22)
		quick.pressed.connect(func():
			progress.set_quick(not progress.quick())
			progress.save()
			_build())
		col.add_child(quick)
	var start := Look.chunky(s.t("start_" + who), Look.YELLOW, Look.OUTLINE, 26, 8, 22)
	start.name = {"rickshaw": "Drive", "tea": "OpenStall", "bus": "Board", "fuchka": "OpenCart", "delivery": "StartDeliveries", "hawker": "StartSelling", "boat": "StartRowing"}[who]
	start.icon = Look.icon_texture("play", 24)
	start.add_theme_constant_override("icon_max_width", 24)
	start.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	start.custom_minimum_size = Vector2(0, 78)
	start.pressed.connect(_start.bind(who, {"rickshaw": "res://scenes/rickshaw.tscn", "tea": "res://scenes/tea.tscn", "bus": "res://scenes/bus.tscn", "fuchka": "res://scenes/fuchka.tscn", "delivery": "res://scenes/delivery.tscn", "hawker": "res://scenes/hawker.tscn", "boat": "res://scenes/boat.tscn"}[who]))
	col.add_child(start)
	var secs := {"rickshaw": int(b.n("rickshaw.day_seconds")), "tea": int(b.n("tea_stall.day_seconds")), "fuchka": int(b.n("fuchka.day_seconds")), "delivery": int(b.n("delivery.day_seconds")), "hawker": int(b.n("hawker.day_seconds")), "boat": int(b.n("boat.day_seconds"))}
	if secs.has(who) and secs[who] > 0:
		var length := Look.label(s.t("playLength", {"n": int(round(secs[who] / 60.0))}), 14, true, Look.MUTED)
		length.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(length)


## The night shift: ten to two, from mohalla level 5.
func _night_card() -> Control:
	var panel := _card(Color("1E2A44"), 18)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(Look.label(s.t("nightTitle"), 17, true, Look.YELLOW))
	var about := Look.label(s.t("nightAbout"), 14, false, Color("E8E0CF"))
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	var level := int(b.n("night.unlock_level"))
	if progress.level() >= level:
		var go := Look.chunky(s.t("nightGo"), Look.YELLOW, Look.OUTLINE, 17, 4, 14)
		go.name = "NightGo"
		go.pressed.connect(_go.bind("res://scenes/night.tscn"))
		col.add_child(go)
	else:
		col.add_child(Look.label(s.t("nightLocked", {"n": level}), 14, true, Look.YELLOW))
	return panel


## Today's race with a ghost: the same ride for everyone today.
func _race_card() -> Control:
	var map = load("res://scripts/rules/road_map.gd").load_area(progress.rickshaw_area())
	var route := Race.route(map, progress.date(), int(b.n("race.low_tiles")), int(b.n("race.high_tiles")))
	if route.is_empty():
		return null
	var panel := _card(Color("EEF3FF"), 18)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(Look.label(s.t("raceTitle"), 17, true, Look.SKY_DARK))
	var about := Look.label(s.t("raceAbout", {"place": map.place_name(route.place, s.lang)}), 14)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	var ghost := Race.ghost(progress.data, progress.date())
	var mine := Race.of(progress.data)
	if str(mine.date) == progress.date() and float(mine.best) > 0.0:
		col.add_child(Look.label(s.t("raceYourBest", {"s": "%.1f" % float(mine.best)}), 14, true, Look.PARROT_DARK))
	if bool(ghost.get("friend", false)):
		col.add_child(Look.label(s.t("raceFriendBest", {"name": str(ghost.name), "s": "%.1f" % float(ghost.time)}), 14, true, Look.MAGENTA))
	var go := Look.chunky(s.t("raceGo"), Look.SKY_DARK, Color.WHITE, 17, 4, 14)
	go.name = "RaceGo"
	go.pressed.connect(func():
		Race.next = true
		_go("res://scenes/rickshaw.tscn"))
	col.add_child(go)
	return panel


func _caption(text: String) -> Label:
	return Look.label(text, 15, true, Look.MUTED)


## Rafiq Chacha's morning paper, read out over his tea: a festival today
## or tomorrow, Ramadan, and what the month's weather means for the day.
func _news_card() -> Control:
	var panel := _card(Color("FFFDF6"), 20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(Look.icon("book", 36, Look.OUTLINE))
	var title := Look.label(s.t("newsTitle"), 18, true)
	# Room to grow, or the label wraps a letter to a line.
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(title)
	col.add_child(top)
	for item in Calendar.new().news(progress.date(), b.n("rickshaw.rain_chance_per_day")):
		var values := {}
		for k in item.values:
			var v = item.values[k]
			values[k] = v.get(s.lang, v.get("en", "")) if typeof(v) == TYPE_DICTIONARY else v
		var line := Look.label("• " + s.t(item.key, values), 15, false, Color("4A423A"))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(line)
	return panel


## Today's Dhaka in chips: the season or a festival, and a double-money day.
func _today_chips(who: String) -> Control:
	var flow := VBoxContainer.new()
	flow.add_theme_constant_override("separation", 8)
	var fest := Calendar.new().festival(progress.date())
	if not fest.is_empty():
		var line := str(fest.name.get(s.lang, fest.name.en))
		if int(fest.tip) > 0:
			line += " · " + s.t("festivalTip", {"n": int(fest.tip)})
		flow.add_child(_wrap_pill("flag", line, Color("FDE7F0"), Look.MAGENTA))
	flow.add_child(_wrap_pill(_weather_icon(), s.t("chip_" + _season()), Color("D6ECF7"), Look.SKY_DARK))
	var after := progress.story_effect(who)
	if not after.is_empty():
		flow.add_child(_wrap_pill("book", s.t("after_" + str(after.note), {"n": int(after.left)}), Color("F3E5F5"), Look.MAGENTA))
	if who == progress.featured() and not progress.daily().featured:
		flow.add_child(_wrap_pill("coin", s.t("chipDouble", {"name": s.t(_name_key(who))}), Color("FFE9A8"), Color.WHITE))
	return flow


## A chip the width of the sheet, its words free to wrap.
func _wrap_pill(icon_name: String, text: String, fill: Color, tint: Color) -> Control:
	var p := PanelContainer.new()
	var st := Look.card(fill, 16, 3)
	st.content_margin_left = 8
	st.content_margin_right = 12
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	row.add_child(Look.icon(icon_name, 22, tint))
	var l := Look.label(text, 15, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return p


## What to aim for today: the target, the challenge if it is theirs, the
## school fee (Rahim Chacha), and how the last day went.
func _goals_card(who: String) -> Control:
	var panel := _card(Color.WHITE, 20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var rows := 0
	if who == "rickshaw" or who == "delivery" or who == "hawker" or who == "boat":
		col.add_child(_goal_row("coin", s.t("goalTarget"), s.t("takaN", {"n": progress.rickshaw_target() if who == "rickshaw" else int(b.n(who + ".daily_target"))}), Color.WHITE))
		rows += 1
	var c := progress.challenge()
	if not c.is_empty() and c.who == who:
		if rows > 0:
			col.add_child(_dash())
		var done: bool = progress.daily().challenge
		col.add_child(_goal_row("check" if done else "star", s.t("ch_" + c.id, {"goal": int(c.goal)}), s.t("challengeMet") if done else s.t("plusStars", {"n": int(b.n("tara.daily_challenge"))}), Color.WHITE))
		rows += 1
	if who == "rickshaw":
		if rows > 0:
			col.add_child(_dash())
		var school := int(progress.data.rickshaw.school)
		col.add_child(_goal_row("cap", s.t("schoolTitle"), "%d / %d" % [school, progress.school_goal()], Look.OUTLINE))
		col.add_child(Look.bar(school, progress.school_goal(), Look.MAGENTA, 16))
		col.add_child(Look.label(s.t("schoolHelp"), 13, false, Look.MUTED))
		rows += 1
	var last := _last_day_line(who)
	if last != "":
		if rows > 0:
			col.add_child(_dash())
		col.add_child(_goal_row("calendar", last, "", Look.OUTLINE))
	return panel


func _goal_row(icon_name: String, text: String, value: String, tint: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Look.icon(icon_name, 28, tint))
	var l := Look.label(text, 16, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	if value != "":
		var v := Look.label(value, 17, true)
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(v)
	return row


func _dash() -> Control:
	var line := ColorRect.new()
	line.color = Color("E3D7BF")
	line.custom_minimum_size = Vector2(0, 2)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## The last day as this character (the newest such record), or "".
func _last_day_line(who: String) -> String:
	for h in progress.data.history:
		if h.get("who", "rickshaw") != who:
			continue
		if who == "rickshaw":
			return s.t("lastDay", {"money": int(h.earned), "trips": int(h.get("trips", 0)), "stars": h.get("stars", 0)})
		if who == "tea":
			return s.t("teaLastDay", {"money": int(h.earned), "served": int(h.get("served", 0))})
		if who == "fuchka":
			return s.t("fuchkaLastDay", {"money": int(h.earned), "served": int(h.get("served", 0))})
		if who == "delivery":
			return s.t("deliveryLastDay", {"money": int(h.earned), "orders": int(h.get("orders", 0))})
		if who == "hawker":
			return s.t("hawkerLastDay", {"money": int(h.earned), "sold": int(h.get("sold", 0))})
		if who == "boat":
			return s.t("boatLastDay", {"money": int(h.earned), "carried": int(h.get("carried", 0))})
		return s.t("busLastDay", {"money": int(h.earned), "riders": int(h.get("riders", 0))})
	return ""


func _tip_card(who: String) -> Control:
	var panel := _card(Color("E6F4EC"), 16)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.add_child(Look.icon("bulb", 26, Look.PARROT_DARK))
	var l := Look.label(s.t("tip_" + who), 15)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return panel


## A character not open yet: when they open, or the stars to open early.
func _locked_body(box: VBoxContainer, who: String) -> void:
	var unlock := _unlock_of(who)
	var panel := _card(Look.SAND, 18)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(Look.icon("lock", 30, Look.OUTLINE))
	var l := Look.label(s.t("unlocksAt", {"level": int(b.n("unlocks." + unlock))}), 18, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	col.add_child(row)
	var cost := int(b.n("unlocks.early_unlock_tara"))
	if int(progress.data.tara) >= cost:
		var early := Look.chunky(s.t("unlockEarly", {"n": cost}), Look.MAGENTA, Color.WHITE, 18, 5, 16)
		early.icon = Look.icon_texture("star", 24)
		early.add_theme_constant_override("icon_max_width", 24)
		Look.true_colours(early)
		early.pressed.connect(_unlock_early.bind(unlock))
		col.add_child(early)
	else:
		col.add_child(Look.label(s.t("earlyHelp", {"n": cost}), 15))
	box.add_child(panel)


## Where Rahim Chacha rides today: Mirpur, or Old Dhaka once it is open.
func _area_row() -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var here := progress.rickshaw_area()
	for area in Progress.AREAS:
		var is_open: bool = area == "mirpur" or progress.unlocked(area)
		var text := s.t("area_" + area)
		if not is_open:
			text += "\n" + s.t("tabLocked", {"level": int(b.n("unlocks." + area))})
		var pick := Look.chunky(text, Color.WHITE, Look.OUTLINE, 17, 4 if area == here else 2, 16)
		pick.name = "Area_" + area
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.custom_minimum_size = Vector2(0, 64)
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if area == here:
			pick.icon = Look.icon_texture("check", 26)
			var st := pick.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
			st.border_color = Look.MAGENTA
			pick.add_theme_stylebox_override("normal", st)
			pick.add_theme_stylebox_override("hover", st)
			Look.true_colours(pick)
		elif not is_open:
			pick.icon = Look.icon_texture("lock", 24)
		pick.add_theme_constant_override("icon_max_width", 26)
		pick.disabled = not is_open
		pick.pressed.connect(_choose_area.bind(area))
		grid.add_child(pick)
	return grid


func _choose_area(area: String) -> void:
	if progress.choose_area(area):
		progress.save()
		_build()


# --- The shop ------------------------------------------------------------------


func _shop_page(page: VBoxContainer) -> void:
	page.add_child(_page_title(s.t("nav_shop")))
	page.add_child(Look.label(s.t("shopHelp"), 15, false, Look.MUTED))
	var tabs := GridContainer.new()
	tabs.columns = 3
	tabs.add_theme_constant_override("h_separation", 8)
	var open := progress.open_characters()
	for who in WHO + ["home"]:
		var on: bool = who == _shop_who
		var text := s.t("shopHome") if who == "home" else s.t(_name_key(who))
		if who != "home" and not open.has(who):
			text = s.t("lockedPlate", {"name": text, "level": int(b.n("unlocks." + _unlock_of(who)))})
		var tab := Look.chunky(text, _deep_of(who) if on else Color.WHITE, Color.WHITE if on else Look.OUTLINE, 15, 4 if on else 2, 14)
		tab.name = "ShopTab_" + who
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(0, 54)
		tab.disabled = who != "home" and not open.has(who)
		tab.pressed.connect(_pick_shop.bind(who))
		tabs.add_child(tab)
	page.add_child(tabs)
	if _shop_who == "home":
		_home_shop(page)
		return
	var grid := _two_columns()
	page.add_child(grid)
	for id in Progress.UPGRADE_LISTS[_shop_who][1]:
		grid.add_child(_upgrade_card(id, _shop_who))
	# Looks: paint and decorations, bought once, worn or taken off.
	page.add_child(_caption(s.t("looksTitle")))
	var looks := _two_columns()
	page.add_child(looks)
	var slot := ""
	for l in Goods.looks(_shop_who):
		# Rahim Chacha's back painting and slogan: their own part, after a
		# heading that says what they are.
		if _shop_who == "rickshaw" and str(l.slot) in ["plate", "slogan"] and str(l.slot) != slot:
			if slot not in ["plate", "slogan"]:
				page.add_child(_caption(s.t("rickshawArtTitle")))
				page.add_child(Look.label(s.t("rickshawArtHelp"), 14, false, Look.MUTED))
			page.add_child(Look.label(s.t("lookSlot_" + str(l.slot)), 16, true, Look.OUTLINE))
			looks = _two_columns()
			page.add_child(looks)
		slot = str(l.slot)
		looks.add_child(_look_card(l, _shop_who))
	# Bought with stars (won in the leaderboards, challenges, the story).
	page.add_child(_caption(s.t("starShopTitle", {"n": int(progress.data.tara)})))
	var boosts := _two_columns()
	page.add_child(boosts)
	for x in Goods.boosts(_shop_who):
		boosts.add_child(_boost_card(x))


func _two_columns() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	return grid


## A card: a picture tile, a name, a line of help, then whatever goes at
## the bottom (a price button, a pill).
func _goods_card(icon: String, tile_fill: Color, title: String, help_text: String) -> Array:
	var panel := _card(Color.WHITE, 20)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", Look.card(tile_fill, 14, 0))
	tile.custom_minimum_size = Vector2(0, 86)
	var center := CenterContainer.new()
	center.add_child(Look.icon(icon, 54, Look.OUTLINE))
	tile.add_child(center)
	col.add_child(tile)
	col.add_child(Look.label(title, 18, true))
	var help := Look.label(help_text, 14, false, Color("4A423A"))
	help.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(help)
	return [panel, col]


## A price button (greyed with how much more is needed when short).
func _price_button(col: VBoxContainer, cost: int, then: Callable, button_name: String, stars := false) -> void:
	var short := cost - int(progress.data.tara if stars else progress.data.taka)
	var buy := Look.chunky(str(cost), Look.SKY if stars else Look.YELLOW, Color.WHITE if stars else Look.OUTLINE, 18, 5, 14)
	buy.name = button_name
	buy.icon = Look.icon_texture("star" if stars else "coin", 24)
	Look.true_colours(buy)
	buy.add_theme_constant_override("icon_max_width", 24)
	buy.custom_minimum_size = Vector2(0, 52)
	buy.disabled = short > 0
	buy.pressed.connect(then)
	col.add_child(buy)
	if short > 0:
		var more := Look.label(s.t("needMoreTara" if stars else "needMore", {"n": short}), 13, true, Look.MUTED)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(more)


## A boost for the next day, bought with stars (one waiting at a time).
func _boost_card(x: Dictionary) -> Control:
	var parts := _goods_card(str(x.get("icon", "star")), Color("E3EEF9"), s.t("boost_" + x.id), s.t("boostHelp_" + x.id))
	if progress.has_boost(str(x.who)):
		_owned_pill(parts[1], s.t("boostWaiting"))
	else:
		_price_button(parts[1], int(x.tara), _buy_boost.bind(str(x.id)), "Boost_" + str(x.id), true)
	return parts[0]


func _buy_boost(id: String) -> void:
	if progress.buy_boost(id):
		progress.save()
		_build()


func _owned_pill(col: VBoxContainer, text: String) -> void:
	var owned := Look.pill("check", text, Color("E6F4EC"), Look.OUTLINE, 16)
	var c := CenterContainer.new()
	c.add_child(owned)
	col.add_child(c)


## A look: its colour (or the slot's picture), and buy, wear or take off.
func _look_card(l: Dictionary, who: String) -> Control:
	var tile := _tint_of(who)
	for key in ["hood", "fill", "colour", "body", "box", "basket", "shirt"]:
		if l.has(key):
			tile = Color(str(l[key])).lerp(Color.WHITE, 0.35)
			break
	var parts := _goods_card(str(l.get("icon", "bag")), tile, s.t("look_" + l.id), s.t("lookHelp_" + l.slot))
	var col: VBoxContainer = parts[1]
	# A painting shows itself; a slogan as it is written on the rickshaw.
	if l.has("picture"):
		var pic := TextureRect.new()
		pic.texture = Look.icon_texture(str(l.picture), 200)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 80)
		col.add_child(pic)
	elif str(l.slot) == "slogan":
		var words := Look.label(str(s.both("look_" + l.id).get("bn", "")), 20, true, Look.YELLOW)
		words.add_theme_color_override("font_outline_color", Color("7B1FA2"))
		words.add_theme_constant_override("outline_size", 8)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(words)
	if not progress.owns_look(l.id) and bool(l.get("prize", false)):
		col.add_child(Look.label(s.t("lookPrize"), 13, true, Look.MAGENTA))
	elif not progress.owns_look(l.id):
		var stars := l.has("tara")
		_price_button(col, int(l.tara) if stars else int(l.price), _buy_look.bind(who, l.id), "Look_" + l.id, stars)
	else:
		var on: bool = progress.worn(who, l.slot).get("id", "") == l.id
		var wear := Look.chunky(s.t("lookTakeOff" if on else "lookWear"), Look.PARROT if not on else Color.WHITE, Color.WHITE if not on else Look.OUTLINE, 16, 4, 14)
		wear.name = "Wear_" + l.id
		wear.custom_minimum_size = Vector2(0, 50)
		wear.pressed.connect(_wear_look.bind(who, l.id))
		if on:
			_owned_pill(col, s.t("lookOn"))
		col.add_child(wear)
	return parts[0]


func _buy_look(who: String, id: String) -> void:
	if progress.buy_look(who, id):
		progress.save()
		_build()


func _wear_look(who: String, id: String) -> void:
	if progress.wear_look(who, id):
		progress.save()
		_build()


## Rahim Chacha's home: things for it, a phone of his own, the samity.
func _home_shop(page: VBoxContainer) -> void:
	page.add_child(Look.label(s.t("homeShopHelp", {"n": progress.family("rickshaw")}), 15, false, Look.MUTED))
	var grid := _two_columns()
	page.add_child(grid)
	for h in Goods.home_items():
		var parts := _goods_card(str(h.get("icon", "home")), Color("FFF1D6"), s.t("home_" + h.id), s.t("homeHelp_" + h.id))
		if progress.has_home(h.id):
			_owned_pill(parts[1], s.t("owned"))
			if not story.scene("home_" + h.id).is_empty():
				var again := Look.chunky(s.t("homeSceneAgain"), Color.WHITE, Look.OUTLINE, 14, 3, 14)
				again.name = "HomeScene_" + h.id
				again.pressed.connect(_play_home_scene.bind(h.id))
				parts[1].add_child(again)
		else:
			_price_button(parts[1], int(h.price), _buy_home.bind(h.id), "Home_" + h.id)
		grid.add_child(parts[0])
	var phone := Goods.phone()
	var pp := _goods_card(str(phone.get("icon", "voice")), Color("D6ECF7"), s.t("phoneName"), s.t("phoneHelp"))
	if progress.has_phone():
		_owned_pill(pp[1], s.t("owned"))
	else:
		_price_button(pp[1], int(phone.get("price", 0)), _buy_phone, "Phone")
	grid.add_child(pp[0])
	page.add_child(_samity_card())


func _buy_home(id: String) -> void:
	if progress.buy_home(id):
		progress.save()
		_build()
		_play_home_scene(id)


## A family's scene, once, when their feeling is high or low (and no
## story is open already).
func _family_scene() -> void:
	for c in get_children():
		if c is StoryPlayer and not c.is_queued_for_deletion():
			return
	var id := progress.family_scene_due()
	if id == "" or story.scene(id).is_empty():
		return
	progress.scene_shown(id)
	progress.save()
	var player := StoryPlayer.new()
	player.setup(story, story.scene(id), s)
	add_child(player)


## The family's little scene for a thing bought for the home.
func _play_home_scene(id: String) -> void:
	var c := story.scene("home_" + id)
	if c.is_empty():
		return
	var player := StoryPlayer.new()
	player.setup(story, c, s)
	player.finished.connect(func(_id, _effects): _build())
	add_child(player)


func _buy_phone() -> void:
	if progress.buy_phone():
		progress.save()
		_build()


## The samity: a little put in at the end of every day, paid back with a
## bonus after a round.
func _samity_card() -> Control:
	var rules := Goods.samity()
	var sm: Dictionary = progress.data.samity
	var daily := int(rules.get("daily", 30))
	var rounds := int(rules.get("rounds", 10))
	var panel := _card(Color.WHITE, 20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(Look.icon(str(rules.get("icon", "ledger")), 40, Look.OUTLINE))
	top.add_child(Look.label(s.t("samityName"), 19, true))
	col.add_child(top)
	col.add_child(Look.label(s.t("samityHelp", {"daily": daily, "rounds": rounds, "bonus": int(rules.get("bonus", 0))}), 14, false, Color("4A423A")))
	var joined := bool(sm.get("in", false))
	if joined:
		col.add_child(Look.label(s.t("samityPaid", {"n": int(sm.get("paid", 0)), "all": daily * rounds}), 15, true))
		col.add_child(Look.bar(int(sm.get("paid", 0)), daily * rounds, Look.PARROT, 16))
	var act := Look.chunky(s.t("samityLeave" if joined else "samityJoin"), Color.WHITE if joined else Look.PARROT, Look.OUTLINE if joined else Color.WHITE, 16, 4, 14)
	act.name = "Samity"
	act.custom_minimum_size = Vector2(0, 50)
	act.pressed.connect(_set_samity.bind(not joined))
	col.add_child(act)
	return panel


func _set_samity(join: bool) -> void:
	progress.set_samity(join)
	progress.save()
	_build()


func _pick_shop(who: String) -> void:
	_shop_who = who
	_build()


## One thing to buy: its picture, name, what it does, and its price (or
## that it is bought, or how much more is needed).
func _upgrade_card(id: String, who: String) -> Control:
	var panel := _card(Color.WHITE, 20)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", Look.card(_tint_of(who), 14, 0))
	tile.custom_minimum_size = Vector2(0, 86)
	var center := CenterContainer.new()
	center.add_child(Look.icon(UPGRADE_ICONS.get(id, "bag"), 54, Look.OUTLINE))
	tile.add_child(center)
	col.add_child(tile)
	col.add_child(Look.label(s.t("up_" + id), 18, true))
	var help := Look.label(s.t("upHelp_" + id), 14, false, Color("4A423A"))
	help.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(help)
	if progress.has_upgrade(id, who):
		var owned := Look.pill("check", s.t("owned"), Color("E6F4EC"), Look.OUTLINE, 16)
		var c := CenterContainer.new()
		c.add_child(owned)
		col.add_child(c)
	else:
		var cost := progress.price(id, who)
		var short := cost - int(progress.data.taka)
		var buy := Look.chunky(str(cost), Look.YELLOW, Look.OUTLINE, 18, 5, 14)
		buy.name = "Buy_" + id
		buy.icon = Look.icon_texture("coin", 24)
		Look.true_colours(buy)
		buy.add_theme_constant_override("icon_max_width", 24)
		buy.custom_minimum_size = Vector2(0, 52)
		buy.disabled = short > 0
		buy.pressed.connect(_buy_for.bind(id, who))
		col.add_child(buy)
		if short > 0:
			var more := Look.label(s.t("needMore", {"n": short}), 13, true, Look.MUTED)
			more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(more)
	return panel


func _buy_for(id: String, who: String) -> void:
	if progress.buy(id, who):
		progress.save()
		_build()


# --- The mohalla fund ----------------------------------------------------------


func _fund_page(page: VBoxContainer) -> void:
	page.add_child(_page_title(s.t("fundPageTitle")))
	var panel := _card(Color.WHITE, 20)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	col.add_child(Look.label(s.t("fundHelp"), 15, false, Color("4A423A")))
	var now: String = progress.data.fundProject
	var done: Array = progress.data.mohalla.projectsDone
	for p in Progress.PROJECTS:
		col.add_child(_dash())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var is_done: bool = done.has(p)
		var is_now: bool = p == now and not is_done
		row.add_child(_icon_tile(PROJECT_ICONS.get(p, "town"), Look.PARROT_DARK if is_done else (Look.YELLOW if is_now else Look.SAND), Color.WHITE if is_done else Look.OUTLINE))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 4)
		row.add_child(text)
		var top := HBoxContainer.new()
		var name_label := Look.label(s.t("project_" + p), 18, true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_label)
		var state := s.t("projectIsDone") if is_done else (s.t("projectNow") if is_now else s.t("projectNext"))
		var st := Look.label(state, 14, true, Look.PARROT_DARK if is_done else Look.MUTED)
		st.autowrap_mode = TextServer.AUTOWRAP_OFF
		top.add_child(st)
		text.add_child(top)
		var goal := int(b.n("fund_projects.%s.cost" % p))
		if is_now:
			text.add_child(Look.label("%s / %s" % [s.t("takaN", {"n": int(progress.data.fund)}), s.t("takaN", {"n": progress.fund_goal()})], 15, true))
			text.add_child(Look.bar(int(progress.data.fund), progress.fund_goal(), Look.YELLOW, 16))
		elif not is_done:
			text.add_child(Look.label(s.t("takaN", {"n": goal}), 15, false, Look.MUTED))
		col.add_child(row)
	page.add_child(panel)
	page.add_child(_caption(s.t("recentDays")))
	var days := _card(Color.WHITE, 18)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	days.add_child(list)
	if progress.data.history.is_empty():
		list.add_child(Look.label(s.t("noDaysYet"), 15))
	for h in progress.data.history:
		var line := s.t("historyLine", {"day": int(h.day), "money": int(h.earned), "trips": int(h.get("trips", 0)), "stars": h.get("stars", 0)})
		if h.get("who", "") == "tea":
			line = s.t("teaHistoryLine", {"day": int(h.day), "money": int(h.earned), "served": int(h.get("served", 0))})
		elif h.get("who", "") == "fuchka":
			line = s.t("fuchkaHistoryLine", {"day": int(h.day), "money": int(h.earned), "served": int(h.get("served", 0))})
		elif h.get("who", "") == "delivery":
			line = s.t("deliveryHistoryLine", {"day": int(h.day), "money": int(h.earned), "orders": int(h.get("orders", 0))})
		elif h.get("who", "") == "hawker":
			line = s.t("hawkerHistoryLine", {"day": int(h.day), "money": int(h.earned), "sold": int(h.get("sold", 0))})
		elif h.get("who", "") == "boat":
			line = s.t("boatHistoryLine", {"day": int(h.day), "money": int(h.earned), "carried": int(h.get("carried", 0))})
		elif h.get("who", "") == "bus":
			line = s.t("busHistoryLine", {"day": int(h.day), "money": int(h.earned), "riders": int(h.get("riders", 0))})
		list.add_child(Look.label(line, 15, h.met, Look.PARROT_DARK if h.met else Look.OUTLINE))
	page.add_child(days)


# --- The story book --------------------------------------------------------------


func _story_page(page: VBoxContainer) -> void:
	page.add_child(_page_title(s.t("storyTitle"), s.t("chaptersRead", {"n": story.read(progress.data).size(), "all": story.chapters.size()})))
	var waiting := story.waiting(progress.data)
	var next_id: String = waiting[0].id if not waiting.is_empty() else ""
	for c in story.chapters:
		var read: bool = progress.seen(c.id)
		var is_next: bool = c.id == next_id
		var panel := _card(Look.MAGENTA if is_next else (Color.WHITE if read else Look.SAND), 18)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		var num := Look.title(str(int(c.n)), 34, Color.WHITE if is_next else (Look.MAGENTA if read else Look.MUTED), false)
		num.custom_minimum_size = Vector2(34, 0)
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(num)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		var ink: Color = Color.WHITE if is_next else Look.OUTLINE
		text.add_child(Look.label(s.t(_name_key(c.who)), 13, true, ink if is_next else Look.MUTED))
		var title: String = c.title[s.lang] if (read or is_next) else s.t("chapterLocked", {"n": int(c.n)})
		text.add_child(Look.label(title, 17, true, ink))
		if is_next:
			var go := Look.chunky(s.t("readChapter"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
			go.autowrap_mode = TextServer.AUTOWRAP_OFF
			go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			go.pressed.connect(_play_chapter.bind(c.id, ""))
			row.add_child(go)
		elif read:
			var again := Look.chunky(s.t("readAgain"), Color.WHITE, Look.OUTLINE, 14, 3, 14)
			again.autowrap_mode = TextServer.AUTOWRAP_OFF
			again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			again.pressed.connect(_reread.bind(c.id))
			row.add_child(again)
		else:
			row.add_child(Look.icon("lock", 24, Look.MUTED))
		page.add_child(panel)


# --- The neighbours ------------------------------------------------------------


func _people_page(page: VBoxContainer) -> void:
	page.add_child(_page_title(s.t("notebook")))
	page.add_child(Look.label(s.t("notebookHelp"), 15, false, Look.MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for p in neighbours.people:
		var rel := progress.relation(p.id)
		var met: bool = progress.data.npcs.has(p.id)
		var panel := _card(Color.WHITE if met else Look.SAND, 16)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		panel.add_child(row)
		var face := "meh"
		var fill := Color("FFE9A8")
		var mood := s.t("mood_ok")
		if not met:
			fill = Look.SAND
			mood = s.t("notMet")
		elif rel > 0:
			face = "smile"
			fill = Color("E6F4EC")
			mood = s.t("mood_good")
		elif rel < 0:
			face = "frown"
			fill = Color("FDE2DC")
			mood = s.t("mood_bad")
		# Their picture, with how they feel as a small face on its corner.
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(62, 62)
		holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pic := _person_tile(str(p.get("face", "")), fill, 56, not met)
		holder.add_child(pic)
		var badge := _icon_tile(face, fill, Look.OUTLINE, 26)
		badge.position = Vector2(38, 38)
		holder.add_child(badge)
		row.add_child(holder)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", -2)
		row.add_child(text)
		text.add_child(Look.label(p[s.lang], 16, true))
		text.add_child(Look.label(p.role[s.lang], 13, false, Look.MUTED))
		text.add_child(Look.label(mood, 13, true, Look.PARROT_DARK if met and rel > 0 else (Color("B3261E") if met and rel < 0 else Look.MUTED)))
		# The whole card opens their page.
		var open := Button.new()
		open.name = "Neighbour_" + str(p.id)
		open.flat = true
		# A finger dragging over the cards scrolls the page.
		open.mouse_filter = Control.MOUSE_FILTER_PASS
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			open.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		open.pressed.connect(_neighbour_page.bind(str(p.id)))
		panel.add_child(open)
		grid.add_child(panel)
	if not progress.data.log.is_empty():
		page.add_child(_caption(s.t("lately")))
		var card := _card(Color.WHITE, 18)
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 6)
		card.add_child(list)
		var shown := 0
		for e in progress.data.log:
			if shown >= 8:
				break
			shown += 1
			var change := int(e.delta)
			list.add_child(Look.label(s.t("logLine", {"name": neighbours.name_of(e.id, s.lang), "what": s.t("log_" + str(e.what)),
				"n": ("+" if change > 0 else "") + str(change)}), 14))
		page.add_child(card)


# --- Friends (friends.gd) ------------------------------------------------------------


## On the mohalla page: friends at a glance, and the way in.
func _friends_card() -> Control:
	if not cloud.enabled():
		return null
	var f := Friends.of(progress.data)
	var panel := _card(Color("FFF4D6"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("people", Look.MAGENTA, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("friendsTitle"), 18, true))
	var line := s.t("friendsStart")
	if str(f.code) != "":
		var rows := Friends.board(progress.data, cloud.uid, progress.date())
		var rank := 1
		for i in rows.size():
			if rows[i].me:
				rank = i + 1
		line = s.t("friendsSummary", {"n": f.list.size(), "rank": rank})
	if not _friends_news.is_empty():
		line = _friends_news[0]
	text.add_child(Look.label(line, 14, false, Look.MUTED))
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "FriendsOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("friends"))
	row.add_child(go)
	return panel


func _friends_page(page: VBoxContainer) -> void:
	var f := Friends.of(progress.data)
	var back := Look.chunky(s.t("friendsBack"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	back.name = "FriendsBack"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_page.bind("hub"))
	page.add_child(back)
	page.add_child(_page_title(s.t("friendsTitle")))
	if not cloud.enabled():
		page.add_child(Look.label(s.t("friendsOff"), 15, false, Look.MUTED))
		return
	_friends_note = Look.label("", 14, true, Look.VERMILION)
	_friends_note.visible = false
	for news in _friends_news:
		var news_card := _card(Look.YELLOW, 16)
		news_card.add_child(Look.label(str(news), 15, true))
		page.add_child(news_card)
	if str(f.code) == "":
		page.add_child(_friends_start())
		page.add_child(_friends_note)
		return
	page.add_child(_my_code_card(f))
	page.add_child(_friends_note)
	page.add_child(_add_friend_card())
	if not (f.mail as Array).is_empty() or int(f.tea) > 0:
		page.add_child(_mail_card(f))
	page.add_child(_caption(s.t("friendsWeek")))
	page.add_child(_board_card())
	page.add_child(_caption(s.t("relayTitle")))
	page.add_child(_relay_card())
	page.add_child(_caption(s.t("jointTitle")))
	page.add_child(_joint_card())
	page.add_child(Look.label(s.t("friendsSafety"), 13, false, Look.MUTED))


## The first time: choose a name, get a code.
func _friends_start() -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(Look.label(s.t("friendsHelp"), 15))
	var name_edit := LineEdit.new()
	name_edit.name = "FriendName"
	name_edit.placeholder_text = s.t("friendsNameHint")
	name_edit.max_length = Friends.NAME_LENGTH
	name_edit.custom_minimum_size = Vector2(0, 48)
	box.add_child(name_edit)
	var go := Look.chunky(s.t("friendsMakeCode"), Look.MAGENTA, Color.WHITE, 17, 5, 14)
	go.name = "FriendMakeCode"
	go.custom_minimum_size = Vector2(0, 54)
	go.pressed.connect(_make_code.bind(name_edit, go))
	box.add_child(go)
	return panel


func _my_code_card(f: Dictionary) -> Control:
	var panel := _card(Look.MAGENTA, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Look.label(s.t("friendsYourCode", {"name": str(f.name)}), 15, true, Color.WHITE))
	var code := Look.title(str(f.code), 44, Look.YELLOW, true)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(code)
	box.add_child(Look.label(s.t("friendsShareHelp"), 13, false, Color.WHITE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	var copy := Look.chunky(s.t("friendsCopy"), Look.YELLOW, Look.OUTLINE, 15, 4, 14)
	copy.name = "FriendCopy"
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.pressed.connect(_copy_code.bind(str(f.code)))
	grid.add_child(copy)
	var rename := Look.chunky(s.t("friendsRename"), Color.WHITE, Look.OUTLINE, 15, 4, 14)
	rename.name = "FriendRename"
	rename.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rename.pressed.connect(_rename_form)
	grid.add_child(rename)
	box.add_child(grid)
	return panel


func _add_friend_card() -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(Look.label(s.t("friendsAdd"), 16, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var edit := LineEdit.new()
	edit.name = "FriendCode"
	edit.placeholder_text = s.t("friendsCodeHint")
	edit.max_length = 8
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 48)
	row.add_child(edit)
	var go := Look.chunky(s.t("friendsAddGo"), Look.PARROT, Color.WHITE, 16, 4, 14)
	go.name = "FriendAdd"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.pressed.connect(_add_friend.bind(edit, go))
	row.add_child(go)
	box.add_child(row)
	return panel


## What friends sent lately; tea waiting for Rahim Chacha's next day.
func _mail_card(f: Dictionary) -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Look.label(s.t("friendsMail"), 16, true))
	if int(f.tea) > 0:
		var cups := mini(int(f.tea), int(b.n("friends.tea_cap")))
		box.add_child(Look.label(s.t("friendsTeaWaiting", {"n": int(f.tea), "energy": int(cups * b.n("friends.tea_energy"))}), 14, true, Look.PARROT_DARK))
	for m in f.mail:
		var what := s.t("gift_" + str(m.kind)) if m.kind != "sticker" else "\"%s\"" % s.t("sticker_" + str(m.sticker))
		box.add_child(Look.label(s.t("friendsMailLine", {"name": str(m.name), "what": what}), 14))
	return panel


## This week's list, with gifts, stickers and the rest for each friend.
func _board_card() -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var rows := Friends.board(progress.data, cloud.uid, progress.date())
	if rows.size() == 1:
		box.add_child(Look.label(s.t("friendsNone"), 14, false, Look.MUTED))
	box.add_child(Look.label(s.t("friendsLeft", {"gifts": Friends.left_today(progress.data, b, "gift", progress.date()),
		"stickers": Friends.left_today(progress.data, b, "sticker", progress.date())}), 13, false, Look.MUTED))
	for i in rows.size():
		var r: Dictionary = rows[i]
		if i > 0:
			box.add_child(_dash())
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		var rank := Look.title(str(i + 1), 28, Look.MAGENTA if i == 0 else Look.MUTED, false)
		rank.custom_minimum_size = Vector2(28, 0)
		rank.autowrap_mode = TextServer.AUTOWRAP_OFF
		top.add_child(rank)
		var who := Look.label(s.t("friendsYou") if r.me else str(r.name), 17, true, Look.MAGENTA if r.me else Look.OUTLINE)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(who)
		var money := Look.label(s.t("takaN", {"n": int(r.taka)}), 16, true)
		money.autowrap_mode = TextServer.AUTOWRAP_OFF
		top.add_child(money)
		box.add_child(top)
		if r.me:
			continue
		var acts := GridContainer.new()
		acts.columns = 4
		acts.add_theme_constant_override("h_separation", 6)
		for kind in ["tea", "paan", "sticker", "more"]:
			var label := s.t("gift_" + kind) if kind != "sticker" and kind != "more" else s.t("friends_" + kind)
			var btn := Look.chunky(label, Look.YELLOW if kind == "tea" else Color.WHITE, Look.OUTLINE, 13, 3, 12)
			btn.name = "Friend_%s_%d" % [kind, i]
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 44)
			match kind:
				"sticker":
					btn.pressed.connect(_sticker_form.bind(str(r.uid), str(r.name)))
				"more":
					btn.pressed.connect(_friend_more.bind(str(r.uid), str(r.name)))
				_:
					btn.pressed.connect(_send.bind(str(r.uid), kind, ""))
			acts.add_child(btn)
		box.add_child(acts)
	box.add_child(Look.label(s.t("friendsPrizeHelp"), 13, false, Look.MUTED))
	return panel


## Today's relay: who played the morning stall, the noon rickshaw and the
## evening bus, and what each good leg gives the next.
func _relay_card() -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Look.label(s.t("relayHelp"), 14))
	var theirs := Friends.relay(progress.data, progress.date())
	var f := Friends.of(progress.data)
	var mine: Dictionary = f.legs if f.legs_date == progress.date() else {}
	for leg in Friends.LEGS:
		box.add_child(_dash())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.add_child(_icon_tile({"tea": "monir", "rickshaw": "rahim", "bus": "babu"}[leg], _colour_of(leg), Color.WHITE, 40))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		text.add_child(Look.label(s.t("relayLeg_" + leg), 15, true))
		var names := []
		if mine.has(leg):
			names.append(s.t("friendsYou"))
		if theirs.has(leg):
			names.append(s.t("relayWho", {"name": str(theirs[leg].name), "stars": snappedf(float(theirs[leg].stars), 0.1)}))
		var played := ", ".join(PackedStringArray(names)) if not names.is_empty() else s.t("relayNobody")
		text.add_child(Look.label(played, 14, false, Look.PARROT_DARK if not names.is_empty() else Look.MUTED))
		box.add_child(row)
	box.add_child(Look.label(s.t("relayReward", {"n": int(b.n("friends.relay_tara"))}), 13, false, Look.MUTED))
	return panel


## Everyone's gifts to their mohalla funds, together, for big things.
func _joint_card() -> Control:
	var panel := _card(Color.WHITE, 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(Look.label(s.t("jointHelp"), 14))
	box.add_child(Look.label(s.t("jointTotal", {"n": Friends.joint_total(progress.data)}), 16, true))
	for p in Friends.joint(progress.data, b):
		box.add_child(_dash())
		var top := HBoxContainer.new()
		var name_label := Look.label(s.t("joint_" + str(p.id)), 16, true)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_label)
		var st := Look.label(s.t("projectIsDone") if p.done else s.t("takaN", {"n": int(p.cost)}), 14, true, Look.PARROT_DARK if p.done else Look.MUTED)
		st.autowrap_mode = TextServer.AUTOWRAP_OFF
		top.add_child(st)
		box.add_child(top)
		if not p.done:
			box.add_child(Look.bar(int(p.got), int(p.cost), Look.YELLOW, 14))
	return panel


func _say_friends(text: String, bad := true) -> void:
	if is_instance_valid(_friends_note):
		_friends_note.add_theme_color_override("font_color", Look.VERMILION if bad else Look.PARROT_DARK)
		_friends_note.text = text
		_friends_note.visible = text != ""


func _friends_err(e: String) -> String:
	for k in ["friendsErr_" + e, "cloudErr_" + e]:
		if s.has(k):
			return s.t(k)
	return s.t("cloudErrOther", {"e": e})


func _make_code(name_edit: LineEdit, go: Button) -> void:
	var chosen := Friends.clean_name(name_edit.text)
	if chosen == "":
		_say_friends(s.t("friendsNeedName"))
		return
	go.disabled = true
	_say_friends(s.t("cloudWorking"), false)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var e := "ALREADY_EXISTS"
	var code := ""
	for i in 5:
		code = Friends.make_code(rng)
		e = await cloud.claim_code(code)
		if e != "ALREADY_EXISTS":
			break
	if not is_instance_valid(go):
		return
	go.disabled = false
	if e != "":
		_say_friends(_friends_err(e))
		return
	var f := Friends.of(progress.data)
	f.name = chosen
	f.code = code
	progress.save()
	await cloud.publish_card(Leaderboard.card(progress.data, progress.date()))
	_build()


func _rename_form() -> void:
	var rows := []
	var edit := LineEdit.new()
	edit.name = "FriendNewName"
	edit.text = str(Friends.of(progress.data).name)
	edit.max_length = Friends.NAME_LENGTH
	edit.custom_minimum_size = Vector2(0, 48)
	rows.append(edit)
	var go := Look.chunky(s.t("friendsRenameGo"), Look.MAGENTA, Color.WHITE, 16, 5, 14)
	go.pressed.connect(_rename_go.bind(edit))
	rows.append(go)
	_overlay(s.t("friendsRename"), rows)


func _rename_go(edit: LineEdit) -> void:
	var chosen := Friends.clean_name(edit.text)
	if chosen == "":
		return
	Friends.of(progress.data).name = chosen
	progress.save()
	cloud.publish_card(Leaderboard.card(progress.data, progress.date()))
	_build()


func _copy_code(code: String) -> void:
	DisplayServer.clipboard_set(code)
	_say_friends(s.t("friendsCopied"), false)


func _add_friend(edit: LineEdit, go: Button) -> void:
	var code := Friends.clean_code(edit.text)
	if not Friends.valid_code(code):
		_say_friends(s.t("friendsBadCode"))
		return
	go.disabled = true
	_say_friends(s.t("cloudWorking"), false)
	var uid := await cloud.find_code(code)
	if not is_instance_valid(go):
		return
	go.disabled = false
	if uid == "":
		_say_friends(s.t("friendsNoCode"))
		return
	var got := await cloud.cards([uid])
	var card: Dictionary = got.get(uid, {})
	var why := Friends.add(progress.data, b, uid, code, str(card.get("name", code)), cloud.uid)
	if why != "":
		_say_friends(s.t("friendsAdd_" + why))
		return
	Friends.take_cards(progress.data, got)
	progress.save()
	_friends_news = [s.t("friendsAdded", {"name": Friends.clean_name(str(card.get("name", code)))})]
	_build()


## Sends a gift or a sticker, within today's limits.
func _send(uid: String, kind: String, sticker: String) -> void:
	var item := Friends.send(progress.data, b, cloud.uid, kind, sticker, progress.date())
	if item.is_empty():
		_say_friends(s.t("friendsLimit"))
		return
	_say_friends(s.t("cloudWorking"), false)
	var e := await cloud.send_item(uid, item)
	if e != "":
		Friends.unsend(progress.data, kind, progress.date())
		_say_friends(_friends_err(e))
		return
	progress.save()
	_friends_news = [s.t("friendsSent", {"what": s.t("gift_" + kind) if kind != "sticker" else "\"%s\"" % s.t("sticker_" + sticker)})]
	_build()


func _sticker_form(uid: String, friend_name: String) -> void:
	var rows := []
	rows.append(Look.label(s.t("stickerHelp", {"name": friend_name}), 15))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var tones := [Look.MAGENTA, Look.PARROT, Look.SKY_DARK, Look.VERMILION, Look.YELLOW, Look.PARROT_DARK]
	for i in Friends.STICKERS.size():
		var id: String = Friends.STICKERS[i]
		var fill: Color = tones[i % tones.size()]
		var btn := Look.chunky(s.t("sticker_" + id), fill, Look.OUTLINE if fill == Look.YELLOW else Color.WHITE, 17, 5, 18)
		btn.name = "Sticker_" + id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 70)
		btn.pressed.connect(_send.bind(uid, "sticker", id))
		grid.add_child(btn)
	rows.append(grid)
	_overlay(s.t("friends_sticker"), rows)


## Removing a friend, or blocking them.
func _friend_more(uid: String, friend_name: String) -> void:
	var rows := []
	rows.append(Look.label(s.t("friendsMoreHelp", {"name": friend_name}), 15))
	var remove := Look.chunky(s.t("friendsRemove"), Color.WHITE, Look.OUTLINE, 16, 4, 14)
	remove.name = "FriendRemove"
	remove.pressed.connect(_friend_drop.bind(uid, false))
	rows.append(remove)
	var block := Look.chunky(s.t("friendsBlock"), Look.VERMILION, Color.WHITE, 16, 4, 14)
	block.name = "FriendBlock"
	block.pressed.connect(_friend_drop.bind(uid, true))
	rows.append(block)
	rows.append(Look.label(s.t("friendsBlockHelp"), 13, false, Look.MUTED))
	_overlay(friend_name, rows)


func _friend_drop(uid: String, and_block: bool) -> void:
	if and_block:
		Friends.block(progress.data, uid)
	else:
		Friends.remove(progress.data, uid)
	progress.save()
	_build()


## Brings friends up to date: my card out; their cards, gifts and
## stickers in; the week's prize, joint projects. Rebuilds if anything
## changed, or the friends page is open.
func _refresh_friends() -> void:
	var f := Friends.of(progress.data)
	if _friends_busy or not cloud.enabled():
		return
	_friends_busy = true
	await cloud.publish_card(Leaderboard.card(progress.data, progress.date()))
	var news := []
	if str(f.code) != "":
		var uids := []
		for p in f.list:
			uids.append(p.uid)
		var got := await cloud.cards(uids)
		Friends.take_cards(progress.data, got)
		# Customers friends' rickshaws brought to my stall.
		for v in Friends.claim_visits(progress.data, b, cloud.uid):
			news.append(s.t("shopVisits", {"name": v.name, "n": v.n, "taka": v.taka}))
		var items := await cloud.take_inbox()
		if Friends.receive(progress.data, b, items) > 0:
			news.append(s.t("friendsGotMail", {"n": items.size()}))
		var won := Friends.claim_week(progress.data, b, progress.date())
		if won != "":
			news.append(s.t("friendsWon_" + won, {"n": int(b.n("friends.week_tara"))}))
		for id in Friends.claim_joint(progress.data, b):
			news.append(s.t("jointDone", {"name": s.t("joint_" + id), "n": int(b.n("friends.joint_tara"))}))
	# The leaderboards just over: stars for a place in the top three.
	var board_news := []
	for check in Leaderboard.to_check(progress.data, progress.date()):
		var top3 := await cloud.top(str(check.field), 3)
		if top3.is_empty():
			continue
		var rank := 0
		for i in top3.size():
			if top3[i].uid == cloud.uid:
				rank = i + 1
		var stars := Leaderboard.settle(progress.data, b, check, rank)
		if stars > 0:
			board_news.append(s.t("lbWon", {"rank": rank, "period": s.t("lbPast_" + str(check.period)), "who": s.t("lbWho_" + str(check.who)), "n": stars}))
	# Last week's area league: who won (once a week).
	var last := Friends.last_week(progress.date())
	if not (League.of(progress.data).claimed as Array).has(last):
		var sides := {}
		for a in League.AREAS:
			var st := await cloud.stats_of(League.field(a, last))
			if st.is_empty():
				sides = {}
				break
			sides[a] = st
		if not sides.is_empty():
			var won := League.winner(b, sides)
			var stars := League.settle(progress.data, b, progress.date(), won)
			if stars > 0:
				board_news.append(s.t("leagueWon", {"area": s.t("area_" + won), "n": stars}))
			elif won != "":
				board_news.append(s.t("leagueResult", {"area": s.t("area_" + won)}))
	progress.save()
	_friends_busy = false
	if not news.is_empty():
		_friends_news = news
	if not board_news.is_empty():
		_board_news = board_news
	if not news.is_empty() or not board_news.is_empty() or _page == "friends":
		_build()


# --- Leaderboards (leaderboard.gd) ---------------------------------------------------


# --- Playing together on one phone (together.gd) ----------------------------------------


## On the mohalla page: the stories to play together, and the way in.
func _together_card() -> Control:
	var panel := _card(Color("FDEFE3"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("book", Look.VERMILION, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("tgTitle"), 18, true))
	var open := progress.open_characters().has("bus")
	var line := Look.label(s.t("tgCardLine") if open else s.t("tgLocked"), 14, false, Look.MUTED)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(line)
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "TogetherOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("together"))
	row.add_child(go)
	return panel


## On the mohalla page: playing at the same time on friends' phones.
func _online_card() -> Control:
	var panel := _card(Color("E6F0FA"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("people", Look.SKY_DARK, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("onTitle"), 18, true))
	var line := Look.label(s.t("onCardLine"), 14, false, Look.MUTED)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(line)
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "OnlineOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(_go.bind("res://scenes/online.tscn"))
	row.add_child(go)
	return panel


func _together_page(page: VBoxContainer) -> void:
	var back := Look.chunky(s.t("friendsBack"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	back.name = "TogetherBack"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_page.bind("hub"))
	page.add_child(back)
	page.add_child(_page_title(s.t("tgTitle")))
	var help := Look.label(s.t("tgHelp"), 14, false, Look.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(help)
	var t := Together.new()
	var chars := progress.open_characters()
	var best: Dictionary = Together.of(progress.data).best
	var tara: Array = b.at("together.tara")
	for st in t.stories:
		var panel := _card(Color.WHITE, 18)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		panel.add_child(col)
		col.add_child(Look.label(str(st.title.get(s.lang, st.title.en)), 19, true, Look.MAGENTA))
		var about := Look.label(str(st.about.get(s.lang, st.about.en)), 14)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(about)
		var open := t.is_open(progress.data, chars, str(st.id))
		if best.has(st.id):
			col.add_child(Look.label(s.t("tgBest", {"ending": s.t("tgEndName_%d" % int(best[st.id]))}), 14, true, Look.PARROT_DARK))
		else:
			col.add_child(Look.label(s.t("tgPrize", {"n": int(tara.back())}), 14, true, Look.PARROT_DARK))
		if open:
			var go := Look.chunky(s.t("tgPlay"), Look.YELLOW, Look.OUTLINE, 17, 4, 14)
			go.name = "TogetherPlay_" + str(st.id)
			go.pressed.connect(func():
				Together.next = str(st.id)
				_go("res://scenes/together.tscn"))
			col.add_child(go)
		else:
			var why := s.t("tgLocked") if not chars.has("bus") else s.t("tgAfter", {"name": str(t.story(str(st.after)).title.get(s.lang, ""))})
			col.add_child(Look.label(why, 14, true, Look.MUTED))
		page.add_child(panel)


## On the mohalla page: the leaderboards, and the way in.
## The weekly tournament: this week's rank and points, how far to the
## next rank, the days left and the prize; last week's prize when it was
## just paid; and the area league, a tap away.
func _ranked_card() -> Control:
	var panel := _card(Color("2B1B4D"), 20)
	panel.name = "RankedCard"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var points := Ranked.points(progress.data, progress.date())
	var i := Ranked.rank_of(b, points)
	var rank := s.t("rank_" + Ranked.rank_id(b, i))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_icon_tile("star", Look.YELLOW, Look.OUTLINE))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	titles.add_child(Look.label(s.t("rankedTitle"), 18, true, Look.YELLOW))
	titles.add_child(Look.label(s.t("rankedNow", {"rank": rank, "n": points}), 15, true, Color.WHITE))
	top.add_child(titles)
	col.add_child(top)
	var left := Ranked.to_next(b, points)
	if left > 0:
		var next_at := points + left
		var from := int(Ranked.ranks(b)[i].points)
		col.add_child(Look.bar(points - from, next_at - from, Look.YELLOW, 14))
		col.add_child(Look.label(s.t("rankedNext", {"rank": s.t("rank_" + Ranked.rank_id(b, i + 1)), "n": left}), 14, false, Color("E9DDFB")))
	else:
		col.add_child(Look.label(s.t("rankedTop"), 14, true, Look.YELLOW))
	var prize := int(Ranked.ranks(b)[i].tara)
	var when := s.t("rankedDays", {"n": Ranked.days_left(progress.date())})
	if prize > 0:
		when += " · " + s.t("rankedPrize", {"n": prize})
	var when_label := Look.label(when, 13, false, Color("C9B8EE"))
	when_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(when_label)
	if not _rank_paid.is_empty():
		var paid := Look.label(s.t("rankedPaid", {"rank": s.t("rank_" + Ranked.rank_id(b, int(_rank_paid.rank))), "n": int(_rank_paid.tara)}), 15, true, Look.PARROT)
		paid.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(paid)
	var how := Look.label(s.t("rankedHow"), 12, false, Color("C9B8EE"))
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(how)
	if cloud.enabled():
		var league := Look.chunky(s.t("rankedLeague"), Look.MAGENTA, Color.WHITE, 15, 4, 14)
		league.name = "RankedLeague"
		league.pressed.connect(show_page.bind("board"))
		col.add_child(league)
	return panel


func _leader_card() -> Control:
	if not cloud.enabled():
		return null
	var panel := _card(Color("E8F1FB"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("star", Look.SKY_DARK, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("lbTitle"), 18, true))
	var line: String = _board_news[0] if not _board_news.is_empty() else s.t("lbCardLine")
	text.add_child(Look.label(line, 14, not _board_news.is_empty(), Look.PARROT_DARK if not _board_news.is_empty() else Look.MUTED))
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "BoardOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("board"))
	row.add_child(go)
	return panel


func _board_page(page: VBoxContainer) -> void:
	page.add_child(_page_title(s.t("lbTitle")))
	if not cloud.enabled():
		page.add_child(_ranked_card())
		page.add_child(Look.label(s.t("friendsOff"), 15, false, Look.MUTED))
		return
	for news in _board_news:
		var news_card := _card(Look.YELLOW, 16)
		news_card.add_child(Look.label(str(news), 15, true))
		page.add_child(news_card)
	page.add_child(_board_me())
	# Which list: the time (tabs), then whose days (faces).
	page.add_child(_board_tabs())
	page.add_child(_board_faces())
	if _lb_period == "ever":
		page.add_child(Look.label(s.t("lbNoPrize"), 13, false, Look.MUTED))
	else:
		page.add_child(Look.label(s.t("lbPrizes", {"a": Leaderboard.prize(b, _lb_period, 1), "b": Leaderboard.prize(b, _lb_period, 2), "c": Leaderboard.prize(b, _lb_period, 3)}), 13, true, Look.PARROT_DARK))
	if _lb_state != "ok":
		var wait := _card(Color.WHITE, 18)
		wait.add_child(Look.label(s.t("lbLoading") if _lb_state == "loading" else s.t("lbEmpty"), 15, false, Look.MUTED))
		page.add_child(wait)
	else:
		page.add_child(_podium())
		if _lb_rows.size() > 3:
			var panel := _card(Color.WHITE, 18)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 6)
			panel.add_child(box)
			for i in range(3, _lb_rows.size()):
				if i > 3:
					box.add_child(_dash())
				box.add_child(_board_row(i))
			page.add_child(panel)
	page.add_child(_caption(s.t("lbMore")))
	page.add_child(_ranked_card())
	page.add_child(_league_card())
	page.add_child(_school_card())
	page.add_child(Look.label(s.t("lbHelp"), 13, false, Look.MUTED))


## On top: me in this list, my rank big, my name and how to change it.
func _board_me() -> Control:
	var panel := _card(Color("1C3E7B"), 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var mine := Leaderboard.mine(progress.data, _lb_period, _lb_who, progress.date())
	var rank := Look.title("#" + s.num(str(_lb_rank)) if _lb_rank > 0 else "–", 44, Look.YELLOW, false)
	rank.autowrap_mode = TextServer.AUTOWRAP_OFF
	rank.custom_minimum_size = Vector2(84, 0)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(rank)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var my_name := str(Friends.of(progress.data).name)
	col.add_child(Look.label(my_name if my_name != "" else s.t("lbNameHint"), 18, true, Color.WHITE if my_name != "" else Look.YELLOW))
	col.add_child(Look.label(s.t("takaN", {"n": mine}) if mine > 0 else s.t("lbYouNone"), 15, true, Color("CFE0FF")))
	var rename := Look.chunky(s.t("friendsRename") if my_name != "" else s.t("lbSetName"), Color.WHITE, Look.OUTLINE, 13, 3, 12)
	rename.name = "BoardName"
	rename.autowrap_mode = TextServer.AUTOWRAP_OFF
	rename.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rename.pressed.connect(_rename_form)
	col.add_child(rename)
	return panel


## Today, this week, this month, ever: one row of tabs.
func _board_tabs() -> Control:
	var bar := PanelContainer.new()
	var st := Look.card(Color("E9E1D2"), 18, 0)
	st.content_margin_left = 4
	st.content_margin_right = 4
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	bar.add_child(row)
	for id in Leaderboard.PERIODS:
		var on: bool = id == _lb_period
		var tab := Button.new()
		tab.name = "BoardPeriod_" + str(id)
		tab.text = s.t("lbPeriod_" + str(id))
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size = Vector2(0, 42)
		tab.add_theme_font_override("font", Look.font(Look.BOLD))
		tab.add_theme_font_size_override("font_size", Look.px(14))
		for state in ["normal", "hover", "pressed", "focus"]:
			var sb := Look.card(Color.WHITE if on else Color(0, 0, 0, 0), 14, 2 if on else 0)
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			tab.add_theme_stylebox_override(state, sb)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			tab.add_theme_color_override(c, Look.OUTLINE if on else Look.MUTED)
		tab.pressed.connect(_pick_board.bind(str(id), true))
		row.add_child(tab)
	return bar


## Everyone, or one of the seven: a row of faces (the picked one ringed).
func _board_faces() -> Control:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, 86)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	scroll.add_child(row)
	for id in Leaderboard.WHO:
		var on: bool = id == _lb_who
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.mouse_filter = Control.MOUSE_FILTER_PASS
		var tile: Control
		if id == "all":
			tile = _icon_tile("people", Look.SKY_DARK if on else Color.WHITE, Color.WHITE if on else Look.OUTLINE, 52)
		else:
			tile = _face_tile(str(CAST_FACE[id]), 52)
		tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not on:
			tile.modulate = Color(1, 1, 1, 0.55)
		col.add_child(tile)
		var l := Look.label(s.t("lbWho_" + str(id)), 11, on, Look.OUTLINE if on else Look.MUTED)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(l)
		var wrap := MarginContainer.new()
		wrap.add_child(col)
		var tap := Button.new()
		tap.name = "BoardWho_" + str(id)
		tap.flat = true
		tap.mouse_filter = Control.MOUSE_FILTER_PASS
		for state in ["normal", "hover", "pressed", "focus"]:
			tap.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		tap.pressed.connect(_pick_board.bind(str(id), false))
		wrap.add_child(tap)
		row.add_child(wrap)
	return scroll


## The first three on steps: second, first (tallest), third.
func _podium() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in [1, 0, 2]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_END
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)
		if i >= _lb_rows.size():
			continue
		var r: Dictionary = _lb_rows[i]
		var me: bool = r.uid == cloud.uid
		var medal := _icon_tile("star", [Look.YELLOW, Color("C9CED6"), Color("D98C4A")][i], Look.OUTLINE, 44 if i == 0 else 36)
		medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(medal)
		var who := Look.label((s.t("friendsYou") + " · " if me else "") + Leaderboard.shown_name(str(r.name), str(r.uid), s.t("lbAnon")), 14, true, Look.MAGENTA if me else Look.OUTLINE)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(who)
		var money := Look.label(s.t("takaN", {"n": int(r.value)}), 13, true, Look.MUTED)
		money.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		money.autowrap_mode = TextServer.AUTOWRAP_OFF
		col.add_child(money)
		var step := PanelContainer.new()
		step.add_theme_stylebox_override("panel", Look.card([Color("F6C343"), Color("DDE2E8"), Color("EFC29A")][i], 12, 3))
		step.custom_minimum_size = Vector2(0, [96, 70, 54][i])
		var n := Look.title(s.num(str(i + 1)), 34, Look.OUTLINE, false)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		step.add_child(n)
		col.add_child(step)
	return row


## One place in the list below the steps; mine marked.
func _board_row(i: int) -> Control:
	var r: Dictionary = _lb_rows[i]
	var me: bool = r.uid == cloud.uid
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var rank := PanelContainer.new()
	var rs := Look.card(Look.MAGENTA if me else Color("EFE8DC"), 18, 2)
	rs.content_margin_left = 0
	rs.content_margin_right = 0
	rs.content_margin_top = 0
	rs.content_margin_bottom = 0
	rank.add_theme_stylebox_override("panel", rs)
	rank.custom_minimum_size = Vector2(36, 36)
	rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var num := Look.label(s.num(str(i + 1)), 15, true, Color.WHITE if me else Look.OUTLINE)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.autowrap_mode = TextServer.AUTOWRAP_OFF
	rank.add_child(num)
	row.add_child(rank)
	var who := Look.label((s.t("friendsYou") + " · " if me else "") + Leaderboard.shown_name(str(r.name), str(r.uid), s.t("lbAnon")), 16, true, Look.MAGENTA if me else Look.OUTLINE)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(who)
	var money := Look.label(s.t("takaN", {"n": int(r.value)}), 15, true)
	money.autowrap_mode = TextServer.AUTOWRAP_OFF
	money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(money)
	return row


## The area league this week: each side's average, my trips, last
## week's winner.
func _league_card() -> Control:
	var panel := _card(Color("FFF1F6"), 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	box.add_child(Look.label(s.t("leagueTitle"), 17, true, Look.MAGENTA))
	if _league_state != "ok":
		box.add_child(Look.label(s.t("leagueLoading"), 14, false, Look.MUTED))
	else:
		for a in League.AREAS:
			var st: Dictionary = _league_now.get(a, {})
			var name := s.t("area_" + a)
			if int(st.get("count", 0)) > 0:
				box.add_child(Look.label(s.t("leagueSide", {"area": name, "avg": "%.1f" % League.average(st), "n": int(st.count)}), 15, true))
			else:
				box.add_child(Look.label(s.t("leagueSideNone", {"area": name}), 15, false, Look.MUTED))
	var area := progress.rickshaw_area()
	var mine := League.mine(progress.data, area, progress.date())
	box.add_child(Look.label(s.t("leagueMine", {"area": s.t("area_" + area), "n": mine}) if mine > 0 else s.t("leagueMineNone"), 14, true, Look.PARROT_DARK))
	var w: Dictionary = League.of(progress.data).winner
	if str(w.get("week", "")) == Friends.last_week(progress.date()):
		box.add_child(Look.label(s.t("leagueLast", {"area": s.t("area_" + str(w.area))}), 14, false, Look.OUTLINE))
	var help := Look.label(s.t("leagueHelp", {"n": int(b.n("league.win_tara"))}), 13, false, Look.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	return panel


## This week's league, fetched once per visit to the page.
func _load_league() -> void:
	if _league_state != "" or not cloud.enabled():
		return
	_league_state = "loading"
	var week := Friends.week_of(progress.date())
	var now := {}
	for a in League.AREAS:
		now[a] = await cloud.stats_of(League.field(a, week))
	_league_now = now
	_league_state = "ok"
	if _page == "board":
		_build()


func _pick_board(id: String, is_period: bool) -> void:
	if is_period:
		_lb_period = id
	else:
		_lb_who = id
	_load_board()


## Fetches the list showing (my card goes out first, so I am in it).
func _load_board() -> void:
	if not cloud.enabled():
		return
	var field := Leaderboard.field(_lb_period, _lb_who, progress.date())
	_lb_state = "loading"
	_lb_rows = []
	_lb_rank = 0
	_build()
	await cloud.publish_card(Leaderboard.card(progress.data, progress.date()))
	_load_league()
	_load_schools()
	var rows := await cloud.top(field, int(b.n("leaderboard.top")))
	var mine := Leaderboard.mine(progress.data, _lb_period, _lb_who, progress.date())
	var rank := await cloud.rank_of(field, mine)
	# Another list asked for meanwhile: this one is stale.
	if field != Leaderboard.field(_lb_period, _lb_who, progress.date()):
		return
	_lb_rows = rows
	_lb_rank = rank
	_lb_state = "ok" if not rows.is_empty() else "empty"
	if _page == "board":
		_build()


## A neighbour's page in the notebook: who they are, how they feel about
## you, how much of their story has opened, and what happened lately.
func _neighbour_page(id: String) -> void:
	var p: Dictionary = {}
	for x in neighbours.people:
		if x.id == id:
			p = x
	if p.is_empty():
		return
	var rows := []
	var met: bool = progress.data.npcs.has(id)
	# Their picture, big.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	top.add_child(_person_tile(str(p.get("face", "")), Color("E6F4EC") if met else Look.SAND, 112, not met))
	var who_box := VBoxContainer.new()
	who_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who_box.alignment = BoxContainer.ALIGNMENT_CENTER
	who_box.add_child(Look.label(p[s.lang], 22, true))
	who_box.add_child(Look.label(p.role[s.lang], 16, true, Look.MUTED))
	top.add_child(who_box)
	rows.append(top)
	var rel := progress.relation(id)
	var feel := s.t("notMet") if not met else s.t("neighbourFeel", {"n": ("+" if rel > 0 else "") + str(rel)})
	rows.append(Look.label(feel, 16, true, Look.PARROT_DARK if met and rel > 0 else (Color("B3261E") if met and rel < 0 else Look.OUTLINE)))
	rows.append(Look.label(s.t("neighbourHelp"), 14, false, Look.MUTED))
	# Their story: chapters they appear in.
	var theirs := []
	for c in story.chapters:
		var in_it := false
		for panel in c.panels:
			for line in panel.lines:
				if line.by == id:
					in_it = true
		if in_it:
			theirs.append(c)
	if not theirs.is_empty():
		var read := theirs.filter(func(c): return progress.seen(c.id))
		rows.append(_caption(s.t("neighbourStory", {"n": read.size(), "all": theirs.size()})))
		for c in theirs:
			var seen_it := progress.seen(c.id)
			var line_text: String = s.t(_name_key(c.who)) + " · " + (str(c.title[s.lang]) if seen_it else s.t("chapterLocked", {"n": int(c.n)}))
			rows.append(Look.label("• " + line_text, 15, seen_it, Look.OUTLINE if seen_it else Look.MUTED))
	var lately := (progress.data.log as Array).filter(func(e): return e.id == id)
	if not lately.is_empty():
		rows.append(_caption(s.t("lately")))
		for e in lately.slice(0, 5):
			var change := int(e.delta)
			rows.append(Look.label(s.t("logLine", {"name": p[s.lang], "what": s.t("log_" + str(e.what)), "n": ("+" if change > 0 else "") + str(change)}), 14))
	_overlay(p[s.lang], rows)


# --- Reading aloud what is held -------------------------------------------------


## With reading aloud on, a finger held still on a card or a button for a
## moment reads its words out (and the button is not pressed by it).
func _input(event: InputEvent) -> void:
	if not _read_aloud:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_hold_at = Time.get_ticks_msec() / 1000.0
			_hold_pos = event.position
		else:
			if _hold_at == -2.0:
				# This hold was read out: the lift does not press anything.
				get_viewport().set_input_as_handled()
			_hold_at = -1.0
	elif event is InputEventMouseMotion and _hold_at >= 0.0 and event.position.distance_to(_hold_pos) > 24.0:
		_hold_at = -1.0


func _process(_dt: float) -> void:
	if _hold_at >= 0.0 and Time.get_ticks_msec() / 1000.0 - _hold_at > 0.6:
		_hold_at = -2.0
		ReadAloud.say(_words_at(_hold_pos), s.lang)


## The words of the smallest card or button under a point.
func _words_at(pos: Vector2) -> String:
	var best: Control = null
	var best_area := INF
	var stack: Array = [self]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is Control) or not (n as Control).is_visible_in_tree():
			continue
		var ctl := n as Control
		if not (ctl is PanelContainer or ctl is Button or ctl is Label) or not ctl.get_global_rect().has_point(pos):
			continue
		var area := ctl.size.x * ctl.size.y
		if area < best_area and _words_in(ctl) != "":
			best = ctl
			best_area = area
	return _words_in(best) if best != null else ""


func _words_in(ctl: Control) -> String:
	var words := []
	if ctl is Label:
		return (ctl as Label).text.strip_edges()
	if ctl is Button and (ctl as Button).text != "":
		words.append((ctl as Button).text)
	for l in ctl.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.strip_edges() != "":
			words.append((l as Label).text)
	for btn in ctl.find_children("*", "Button", true, false):
		if (btn as Button).is_visible_in_tree() and (btn as Button).text != "":
			words.append((btn as Button).text)
	return "। ".join(PackedStringArray(words))


# --- Small parts ----------------------------------------------------------------


func _card(fill := Color.WHITE, radius := 18) -> PanelContainer:
	var panel := PanelContainer.new()
	var st := Look.card(fill, radius, 3)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)
	return panel


## A square of colour with an icon in it.
func _icon_tile(icon_name: String, fill: Color, tint: Color, px := 48) -> Control:
	var tile := PanelContainer.new()
	var st := Look.card(fill, 14, 3)
	st.content_margin_left = 0
	st.content_margin_right = 0
	st.content_margin_top = 0
	st.content_margin_bottom = 0
	tile.add_theme_stylebox_override("panel", st)
	tile.custom_minimum_size = Vector2(px, px)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(Look.icon(icon_name, int(px * 0.56), tint))
	tile.add_child(c)
	return tile


func _name_key(who: String) -> String:
	return {"rickshaw": "rickshawName", "tea": "teaName", "bus": "busName", "fuchka": "fuchkaName", "delivery": "deliveryName", "hawker": "hawkerName", "boat": "boatName"}[who]


func _role_key(who: String) -> String:
	return {"rickshaw": "rickshawRole", "tea": "teaRole", "bus": "busRole", "fuchka": "fuchkaRole", "delivery": "deliveryRole", "hawker": "hawkerRole", "boat": "boatRole"}[who]


## Each character's colour.
func _colour_of(who: String) -> Color:
	return {"rickshaw": Look.MAGENTA, "tea": Look.PARROT, "bus": Look.SKY, "fuchka": Look.VERMILION, "delivery": Color("F26B1D"), "hawker": Color("A0722F"), "boat": Color("1F6E8C")}[who]


## Their colour dark enough for white words on it.
func _deep_of(who: String) -> Color:
	return {"rickshaw": Look.MAGENTA, "tea": Look.PARROT_DARK, "bus": Look.SKY_DARK, "fuchka": Color("B3261E"), "delivery": Color("B84A0E"), "hawker": Color("6E4A1E"), "boat": Color("134B60")}.get(who, Look.VERMILION)


## A pale wash of their colour, behind pictures.
func _tint_of(who: String) -> Color:
	return {"rickshaw": Color("FDE7F0"), "tea": Color("E6F4EC"), "bus": Color("D6ECF7"), "fuchka": Color("FDE2DC"), "delivery": Color("FEEBDD"), "hawker": Color("F4E8D4"), "boat": Color("DCEEF3")}.get(who, Color("FFF1D6"))


## What opens a character ("tea_stall" for the tea stall).
func _unlock_of(who: String) -> String:
	return {"rickshaw": "", "tea": "tea_stall", "bus": "bus", "fuchka": "fuchka", "delivery": "delivery", "hawker": "hawker", "boat": "boat"}[who]


func _unlock_early(what: String) -> void:
	if progress.unlock_early(what):
		progress.save()
		_build()


## Cards, rows and labels stopped a finger dragging the page: the touch
## ended at the card. Let everything but buttons and text boxes pass
## touches on, so the page scrolls from anywhere.
static func _let_scroll(node: Node) -> void:
	for c in node.get_children():
		if c is Control and not (c is BaseButton or c is LineEdit or c is ScrollContainer):
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		# A see-through button over a whole card: taps open it, drags scroll.
		elif c is Button and (c as Button).flat:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		_let_scroll(c)


## Shown after a run that ended suddenly: a note and a button that copies
## the log, so the player can send it.
func _crash_card() -> Control:
	var panel := _card(Color("FDECEA"), 16)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Look.label(s.t("crashTitle"), 16, true, Look.VERMILION))
	box.add_child(Look.label(s.t("crashHelp"), 14))
	if _lowered:
		box.add_child(Look.label(s.t("graphicsLowered"), 14, true))
	var copy := Look.chunky(s.t("copyLog"), Look.OUTLINE, Color.WHITE, 15, 3, 12)
	copy.pressed.connect(_copy_log.bind(copy))
	box.add_child(copy)
	return panel


func _copy_log(button: Button) -> void:
	DisplayServer.clipboard_set(_crash)
	button.text = s.t("copied")


# --- Settings ------------------------------------------------------------------


## Settings, over the page: language, graphics, music, the online copy.
func _open_settings() -> void:
	_settings_open = true
	_settings()


func _settings() -> void:
	var rows := []
	# Playing.
	var play := _settings_section("play", s.t("setSecPlay"))
	play.add_child(_switch_row(s.t("easyDriving"), s.t("easyDrivingHelp"), Driving.easy(), func(on): _set_easy(on), "Easy"))
	play.add_child(_switch_row(s.t("hands"), "", Activity.wanted(), func(on): _set_hands(on), "Hands"))
	play.add_child(_switch_row(s.t("reminder"), s.t("reminderHelp"), Reminder.wanted(), func(on): _set_reminder(on), "Reminder"))
	rows.append(play.get_parent().get_parent())
	# Sound.
	var sound := _settings_section("sound", s.t("setSecSound"))
	sound.add_child(_switch_row(s.t("music").trim_suffix(":"), "", Music.wanted(), func(on): _set_music(on), "Music"))
	sound.add_child(_switch_row(s.t("voices").trim_suffix(":"), "", Voice.wanted(), func(on): _set_voices(on), "Voices"))
	for bus in Volumes.BUSES:
		sound.add_child(_volume_row(bus))
	var check := Look.chunky(s.t("voiceCheck"), Look.SKY, Color.WHITE, 15, 4, 14)
	check.name = "VoiceCheck"
	check.custom_minimum_size = Vector2(0, 50)
	check.pressed.connect(_open_voice_check)
	sound.add_child(check)
	rows.append(sound.get_parent().get_parent())
	# Seeing and reading.
	var look := _settings_section("look", s.t("setSecLook"))
	var codes := ["bn", "en"]
	look.add_child(_segment_row(s.t("languageLabel"), ["বাংলা", "English"], codes.find(s.lang), func(i): _set_language(codes[i]), "Language_", codes))
	look.add_child(_switch_row(s.t("setBanglish"), s.t("setBanglishHelp"), Prefs.banglish(), func(on): _set_pref("banglish", on), "Banglish"))
	look.add_child(_segment_row(s.t("setText"), [s.t("textNormal"), s.t("textBig"), s.t("textBigger")], Prefs.SCALES.find(Prefs.text_scale()), func(i): _set_pref("text_scale", Prefs.SCALES[i]), "Text_", ["1", "2", "3"]))
	look.add_child(_segment_row(s.t("setTheme"), [s.t("themeAuto"), s.t("themeDay"), s.t("themeNight")], Prefs.THEMES.find(Prefs.theme()), func(i): _set_pref("theme", Prefs.THEMES[i]), "Theme_", Prefs.THEMES))
	look.add_child(_segment_row(s.t("setHand"), [s.t("handRight"), s.t("handLeft")], 1 if Prefs.left_hand() else 0, func(i): _set_pref("left_hand", i == 1), "Hand_", ["right", "left"]))
	var levels := ["high", "low"]
	look.add_child(_segment_row(s.t("graphics"), [s.t("graphics_high"), s.t("graphics_low")], levels.find(Graphics.level()), func(i): _set_graphics(levels[i]), "Graphics_", levels))
	look.add_child(_help(s.t("graphicsHelp")))
	look.add_child(_switch_row(s.t("readAloud"), s.t("readAloudHelp"), ReadAloud.wanted(), func(on): _set_read_aloud(on), "ReadAloud"))
	look.add_child(_switch_row(s.t("setTaps"), "", Prefs.taps(), func(on): _set_pref("taps", on), "Taps"))
	rows.append(look.get_parent().get_parent())
	# Online.
	rows.append(_cloud_card())
	# Thanks: who made the sounds and photographs (their licences ask to be
	# named), behind one button.
	var thanks := Look.chunky(s.t("setThanksHide") if _credits_open else s.t("setThanks"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	thanks.name = "Credits"
	thanks.custom_minimum_size = Vector2(0, 48)
	thanks.pressed.connect(func():
		_credits_open = not _credits_open
		_build())
	rows.append(thanks)
	if _credits_open:
		var credits := Sfx.credits()
		if not credits.is_empty():
			rows.append(Look.label(s.t("soundCredits"), 14, true))
			for line in credits:
				rows.append(Look.label(line, 12, false, Look.MUTED))
		var stops := StopView.sources()
		if not stops.is_empty():
			rows.append(Look.label(s.t("stopCredits"), 14, true))
			for id in stops:
				rows.append(Look.label("%s · %s · %s" % [s.t("stop_" + str(id)), str(stops[id].get("author", "")), str(stops[id].get("license", ""))], 12, false, Look.MUTED))
		var card_sources := CardArt.sources()
		if not card_sources.is_empty():
			rows.append(Look.label(s.t("cardCredits"), 14, true))
			for id in card_sources:
				var c := Cards.card(str(id))
				rows.append(Look.label("%s · %s · %s" % [str(c.get("name", {}).get(s.lang, id)), str(card_sources[id].get("author", "")), str(card_sources[id].get("license", ""))], 12, false, Look.MUTED))
	var version := Look.label("%s · %s" % [s.t("testBuild"), ProjectSettings.get_setting("application/config/version", "dev")], 12, false, Color("8A8178"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.append(version)
	_overlay(s.t("settings"), rows, _close_settings)


## A white card with a heading (icon and words); returns the column inside
## (its card is col.get_parent().get_parent()).
func _settings_section(icon_key: String, title: String) -> VBoxContainer:
	var panel := _card(Color.WHITE, 16)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	var inner := MarginContainer.new()
	inner.add_child(col)
	panel.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(Look.icon({"play": "rickshaw", "sound": "voice", "look": "sun"}.get(icon_key, "gear"), 24, Look.MAGENTA))
	var t := Look.label(title, 17, true, Look.MAGENTA)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	col.add_child(head)
	return col


func _help(text: String) -> Label:
	var l := Look.label(text, 12, false, Look.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A setting that is on or off: its name (and a line on it), a switch.
func _switch_row(title: String, help: String, on: bool, then: Callable, name: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(title.trim_suffix(":"), 15, true))
	if help != "":
		text.add_child(_help(help))
	var sw := Button.new()
	sw.name = name + ("_off" if on else "_on")
	sw.text = s.t("musicOn") if on else s.t("musicOff")
	sw.custom_minimum_size = Vector2(76, 40)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.add_theme_font_override("font", Look.font(Look.BOLD))
	sw.add_theme_font_size_override("font_size", Look.px(14))
	for state in ["normal", "hover", "pressed", "focus"]:
		var sb := Look.card(Look.PARROT if on else Color("DDD5C7"), 20, 2)
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		sw.add_theme_stylebox_override(state, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		sw.add_theme_color_override(c, Color.WHITE if on else Look.OUTLINE)
	sw.pressed.connect(func():
		Juice.tap()
		then.call(not on))
	row.add_child(sw)
	return row


## A setting with a few choices: its name, then the choices as one bar.
func _segment_row(title: String, options: Array, picked: int, then: Callable, prefix: String, ids: Array) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.add_child(Look.label(title.trim_suffix(":"), 15, true))
	var bar := PanelContainer.new()
	var st := Look.card(Color("EFE8DC"), 16, 0)
	st.content_margin_left = 3
	st.content_margin_right = 3
	st.content_margin_top = 3
	st.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", st)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	bar.add_child(row)
	for i in options.size():
		var on := i == picked
		var b := Button.new()
		b.name = prefix + str(ids[i])
		b.text = str(options[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_override("font", Look.font(Look.BOLD))
		b.add_theme_font_size_override("font_size", Look.px(14))
		for state in ["normal", "hover", "pressed", "focus"]:
			var sb := Look.card(Look.MAGENTA if on else Color(0, 0, 0, 0), 13, 0)
			sb.content_margin_top = 4
			sb.content_margin_bottom = 4
			b.add_theme_stylebox_override(state, sb)
		for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, Color.WHITE if on else Look.OUTLINE)
		b.pressed.connect(then.bind(i))
		row.add_child(b)
	box.add_child(bar)
	return box


func _close_settings() -> void:
	_settings_open = false


# --- The first-day guide -----------------------------------------------------------


## Over everything, the first time only: Rahim Chacha, in his own picture
## and voice, says in four steps how the game goes (voices.json "guide").
func _guide() -> void:
	var shade := ColorRect.new()
	shade.name = "Guide"
	shade.color = Color(0.08, 0.09, 0.11, 0.9)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var room := Look.safe_insets(get_viewport())
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 18
	col.offset_right = -18
	col.offset_top = room.x + 18
	col.offset_bottom = -room.y - 18
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 12)
	shade.add_child(col)
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	for k in GUIDE_STEPS:
		var bar := ColorRect.new()
		bar.color = Look.YELLOW if k <= _guide_at else Color(1, 1, 1, 0.25)
		bar.custom_minimum_size = Vector2(0, 4)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.add_child(bar)
	col.add_child(bars)
	var pic := TextureRect.new()
	pic.texture = People.picture("rickshaw")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(pic)
	var panel := PanelContainer.new()
	var st := Look.chunky_style(Look.CREAM, 22, 6, 4)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", st)
	col.add_child(panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	inner.add_child(Look.label(s.t("rickshawName"), 18, true, Look.MAGENTA))
	var said := Look.label(s.t("guide_%d" % _guide_at), 19, true)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inner.add_child(said)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	var skip := Look.chunky(s.t("guideSkip"), Color.WHITE, Look.OUTLINE, 17, 4, 16)
	skip.name = "GuideSkip"
	skip.autowrap_mode = TextServer.AUTOWRAP_OFF
	skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	skip.custom_minimum_size = Vector2(0, 60)
	skip.pressed.connect(_guide_done)
	nav.add_child(skip)
	var last := _guide_at >= GUIDE_STEPS - 1
	var next := Look.chunky(s.t("guideGo") if last else s.t("storyNext"), Look.YELLOW, Look.OUTLINE, 17, 4, 16)
	next.name = "GuideNext"
	next.autowrap_mode = TextServer.AUTOWRAP_OFF
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next.custom_minimum_size = Vector2(0, 60)
	next.pressed.connect(func():
		if _guide_at >= GUIDE_STEPS - 1:
			_guide_done()
		else:
			_guide_at += 1
			Juice.tap()
			_build())
	nav.add_child(next)
	col.add_child(nav)
	# His own voice for the step.
	if _guide_voice == null:
		_guide_voice = Voice.new()
		add_child(_guide_voice)
	_guide_voice.play("guide_%d" % _guide_at, true)


func _guide_done() -> void:
	_guide_at = -1
	if _guide_voice != null:
		_guide_voice.stop()
	progress.data["guided"] = true
	progress.save()
	_build()


# --- The voice check ---------------------------------------------------------------


## The seven, then the people round them, as the voice check lists them.
const CHECK_HEROES := {"rahim": "rickshawName", "monir": "teaName", "babu": "busName", "julekha": "fuchkaName",
		"ratul": "deliveryName", "kashem": "hawkerName", "haripada": "boatName"}
const CHECK_STREET := ["man", "man2", "woman", "woman2", "student", "child", "oldman", "oldwoman", "police",
		"checker", "ostad"]


func _open_voice_check() -> void:
	_voice_check_open = true
	_build()


func _close_voice_check() -> void:
	_voice_check_open = false
	_check_queue.clear()
	if _check_player != null:
		_check_player.stop()


## Everyone's voice in one place: a row each, a tap plays their next line
## (and shows it); "one from each" plays the whole cast one after another.
## Plays even with the voices turned off for the day.
func _voice_check() -> void:
	if _check_player == null:
		_check_player = AudioStreamPlayer.new()
		add_child(_check_player)
		_check_player.bus = "Voice"
		_check_player.finished.connect(_check_next)
	var rows := []
	var help := Look.label(s.t("voiceCheckHelp"), 14, false, Look.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.append(help)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var all := Look.chunky(s.t("voiceAll"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	all.name = "VoiceAll"
	all.autowrap_mode = TextServer.AUTOWRAP_OFF
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(all)
	var stop := Look.chunky(s.t("voiceStop"), Color.WHITE, Look.OUTLINE, 16, 4, 14)
	stop.name = "VoiceStop"
	stop.autowrap_mode = TextServer.AUTOWRAP_OFF
	stop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stop.pressed.connect(func():
		_check_queue.clear()
		_check_player.stop())
	top.add_child(stop)
	rows.append(top)
	var everyone: Array = []
	for who in CHECK_HEROES:
		everyone.append([who, s.t(CHECK_HEROES[who])])
	for who in CHECK_STREET:
		everyone.append([who, s.t("vw_" + who)])
	var firsts: Array = []
	for pair in everyone:
		var who := str(pair[0])
		var lines := Voice.lines_of(who)
		if lines.is_empty():
			continue
		firsts.append(lines[0])
		var panel := _card(Color.WHITE, 12)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		panel.add_child(row)
		if CHECK_HEROES.has(who):
			row.add_child(_face_tile(who, 44))
		else:
			row.add_child(_icon_tile("voice", Look.SKY, Color.WHITE, 44))
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		row.add_child(text)
		text.add_child(Look.label("%s · %s" % [str(pair[1]), s.t("voiceLines", {"n": lines.size()})], 16, true))
		var said := Look.label("", 13, false, Look.MUTED)
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(said)
		var play := Look.chunky(s.t("voicePlay"), Look.PARROT, Color.WHITE, 15, 3, 12)
		play.name = "VoicePlay_" + who
		play.autowrap_mode = TextServer.AUTOWRAP_OFF
		play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		play.pressed.connect(func():
			var k := int(_check_at.get(who, 0)) % lines.size()
			_check_at[who] = k + 1
			said.text = "“%s” (%s/%s)" % [str(lines[k].text), s.num(str(k + 1)), s.num(str(lines.size()))]
			_check_queue.clear()
			_check_play(str(lines[k].id)))
		row.add_child(play)
		rows.append(panel)
	all.pressed.connect(func():
		_check_queue = firsts.map(func(x): return str(x.id))
		_check_player.stop()
		_check_next())
	_overlay(s.t("voiceCheckTitle"), rows, _close_voice_check)


func _check_play(id: String) -> void:
	_check_player.stop()
	_check_player.stream = load(Voice.path_of(id))
	_check_player.play()


func _check_next() -> void:
	if not _check_queue.is_empty():
		_check_play(str(_check_queue.pop_front()))


## A neighbour's picture (people/faces/<face>.png) on a coloured tile;
## greyed for one not met yet. A plain smile when there is none.
func _person_tile(face: String, fill: Color, px := 56, faint := false) -> Control:
	var tile := PanelContainer.new()
	var st := Look.card(fill, 14, 3)
	st.content_margin_left = 0
	st.content_margin_right = 0
	st.content_margin_top = 0
	st.content_margin_bottom = 0
	tile.add_theme_stylebox_override("panel", st)
	tile.custom_minimum_size = Vector2(px, px)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.clip_contents = true
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := "res://people/faces/%s.png" % face
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if face != "" and ResourceLoader.exists(path):
		pic.texture = load(path) as Texture2D
	else:
		pic.texture = Look.icon_texture("smile", px)
	if faint:
		pic.modulate = Color(1, 1, 1, 0.45)
	tile.add_child(pic)
	return tile


## A character's own small picture (head and shoulders, filling the tile)
## on their colour.
func _face_tile(who: String, px := 44) -> Control:
	var colours := {"rahim": "C2185B", "monir": "2E9E6B", "babu": "2D8BD6", "julekha": "E2432A", "ratul": "F26B1D",
			"kashem": "A0722F", "haripada": "1F6E8C"}
	var tile := PanelContainer.new()
	var st := Look.card(Color(str(colours.get(who, "2D8BD6"))), 12, 3)
	st.content_margin_left = 0
	st.content_margin_right = 0
	st.content_margin_top = 0
	st.content_margin_bottom = 0
	tile.add_theme_stylebox_override("panel", st)
	tile.custom_minimum_size = Vector2(px, px)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.clip_contents = true
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := TextureRect.new()
	face.texture = Look.icon_texture(who, px)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(face)
	return tile


func _set_hands(value: bool) -> void:
	Activity.save_wanted(value)
	_build()


## One of the player's own ways (prefs.gd), then the page again.
func _set_pref(key: String, value) -> void:
	match key:
		"taps":
			Prefs.save_taps(value)
		"left_hand":
			Prefs.save_left_hand(value)
		"text_scale":
			Prefs.save_text_scale(value)
		"banglish":
			Prefs.save_banglish(value)
			s.banglish = value
		"theme":
			Prefs.save_theme(value)
	_build()


func _set_read_aloud(value: bool) -> void:
	ReadAloud.save_wanted(value)
	_read_aloud = value
	if value:
		ReadAloud.say(s.t("readAloudOn"), s.lang)
	_build()


func _set_easy(value: bool) -> void:
	Driving.save_easy(value)
	_build()


## A slider for one bus (Volumes: "Music", "Voice", "Street"), saved as it moves.
func _volume_row(bus: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name := Look.label(s.t("vol_" + bus), 15, false)
	name.custom_minimum_size = Vector2(110, 0)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(name)
	var slider := HSlider.new()
	slider.name = "Volume_" + bus
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = roundf(Volumes.level(bus) * 100.0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 40)
	var grab := Look.icon_texture("coin", 28)
	slider.add_theme_icon_override("grabber", grab)
	slider.add_theme_icon_override("grabber_highlight", grab)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("E3D7BF")
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	slider.add_theme_stylebox_override("slider", track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Look.PARROT
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var shown := Look.label(s.num(str(int(slider.value))), 15, true)
	shown.custom_minimum_size = Vector2(36, 0)
	shown.autowrap_mode = TextServer.AUTOWRAP_OFF
	slider.value_changed.connect(func(v: float):
		Volumes.save_level(bus, v / 100.0)
		shown.text = s.num(str(int(v))))
	row.add_child(slider)
	row.add_child(shown)
	return row


func _set_reminder(value: bool) -> void:
	Reminder.save_wanted(value)
	if value:
		Reminder.ask()
	Reminder.apply(s)
	_build()


func _set_voices(value: bool) -> void:
	Voice.save_wanted(value)
	_build()


func _set_music(value: bool) -> void:
	music.switch(value)
	_build()


func _set_graphics(level: String) -> void:
	Graphics.save_level(level)
	_build()


func _set_language(code: String) -> void:
	s.lang = code
	Strings.save_lang(s.lang)
	_build()


## The online copy: when it was last made, and the email to move phones.
func _cloud_card() -> Control:
	var panel := _card(Color("EEF2F5"), 16)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(Look.icon("cloud", 26, Look.SKY_DARK))
	var t := Look.label(s.t("cloudTitle"), 17, true)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	box.add_child(head)
	var status := s.t("cloudOff")
	if cloud.enabled():
		status = s.t("cloudNever") if cloud.last_time == "" else s.t("cloudLast", {"time": cloud.last_time.substr(0, 16), "n": cloud.last_day + 1})
	box.add_child(Look.label(status, 14))
	if not cloud.enabled():
		return panel
	if cloud.email != "":
		box.add_child(Look.label(s.t("cloudLinkedGoogle" if cloud.provider == "google" else "cloudLinked", {"email": cloud.email}), 14, true, Look.PARROT_DARK))
		# Signed in already: the copy online can be brought back here.
		var back := Look.chunky(s.t("cloudRestore"), Color.WHITE, Look.OUTLINE, 15, 4, 14)
		back.name = "CloudRestore"
		back.pressed.connect(_restore_form)
		box.add_child(back)
	else:
		box.add_child(Look.label(s.t("cloudHelp"), 13))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		var keep := Look.chunky(s.t("cloudKeep"), Look.SKY_DARK, Color.WHITE, 15, 4, 14)
		keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		keep.pressed.connect(_email_form.bind(true))
		grid.add_child(keep)
		var fetch := Look.chunky(s.t("cloudFetch"), Color.WHITE, Look.OUTLINE, 15, 4, 14)
		fetch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fetch.pressed.connect(_email_form.bind(false))
		grid.add_child(fetch)
		box.add_child(grid)
	# The account and everything kept online can be deleted from here (as
	# the Play Store asks of apps with accounts).
	var drop := Look.chunky(s.t("cloudDelete"), Color.WHITE, Look.VERMILION, 14, 3, 12)
	drop.name = "CloudDelete"
	drop.pressed.connect(_delete_form)
	box.add_child(drop)
	return panel


## Deleting the account online: what it means, then a button to do it.
func _delete_form() -> void:
	var note := Look.label("", 14, true, Look.OUTLINE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var help := Look.label(s.t("cloudDeleteHelp"), 14)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var go := Look.chunky(s.t("cloudDeleteGo"), Look.VERMILION, Color.WHITE, 16, 5, 14)
	go.name = "CloudDeleteGo"
	go.pressed.connect(func():
		go.disabled = true
		_working(note)
		var f := Friends.of(progress.data)
		var e: String = await cloud.delete_account(str(f.get("code", "")))
		if e == "":
			cloud.forget()
			f["code"] = ""
			progress.save()
			note.add_theme_color_override("font_color", Look.PARROT_DARK)
			note.text = s.t("cloudDeleted")
		else:
			note.add_theme_color_override("font_color", Look.VERMILION)
			note.text = s.t("cloudDeleteFailed", {"error": e})
			go.disabled = false)
	_overlay(s.t("cloudDelete"), [help, go, note], _build)


## Asks for an email and password: to tie this phone's progress to them
## (keep), or to bring progress from another phone (fetch).
func _email_form(keep: bool) -> void:
	var rows := []
	rows.append(Look.label(s.t("cloudKeepHelp" if keep else "cloudFetchHelp"), 14))
	var note := Look.label("", 14, true, Look.VERMILION)
	# Google first, where the phone and the build can do it.
	if cloud.google_ready():
		cloud.web_google_preload()
		var google := Look.chunky(s.t("cloudGoogleKeep" if keep else "cloudGoogleFetch"), Color("1A73E8"), Color.WHITE, 17, 5, 14)
		google.custom_minimum_size = Vector2(0, 56)
		google.pressed.connect(_google_go.bind(keep, note, google))
		rows.append(google)
		rows.append(Look.label(s.t("cloudOrEmail"), 14, true))
	var address := LineEdit.new()
	address.placeholder_text = s.t("cloudEmail")
	address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	address.custom_minimum_size = Vector2(0, 48)
	rows.append(address)
	var password := LineEdit.new()
	password.placeholder_text = s.t("cloudPassword")
	password.secret = true
	password.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
	password.custom_minimum_size = Vector2(0, 48)
	rows.append(password)
	var go := Look.chunky(s.t("cloudEmailKeep" if keep else "cloudEmailFetch"), Look.SKY_DARK, Color.WHITE, 16, 5, 14)
	go.pressed.connect(_email_go.bind(keep, address, password, note, go))
	rows.append(go)
	rows.append(note)
	_overlay(s.t("cloudTitle"), rows)


func _email_go(keep: bool, address: LineEdit, password: LineEdit, note: Label, go: Button) -> void:
	go.disabled = true
	_working(note)
	var e := ""
	if keep:
		e = await cloud.link_email(address.text.strip_edges(), password.text)
	else:
		e = await cloud.sign_in(address.text.strip_edges(), password.text)
	go.disabled = false
	await _signed_in(keep, e, note, go)


func _google_go(keep: bool, note: Label, go: Button) -> void:
	go.disabled = true
	_working(note)
	var e := await cloud.google(keep)
	go.disabled = false
	if e == "CANCELLED":
		note.text = ""
		return
	await _signed_in(keep, e, note, go)


func _working(note: Label) -> void:
	note.add_theme_color_override("font_color", Look.OUTLINE)
	note.text = s.t("cloudWorking")


## After signing in either way: when keeping, copy this phone's progress
## up; when fetching, show what is kept online and offer to take it.
func _signed_in(keep: bool, e: String, note: Label, go: Button) -> void:
	if e == "" and keep:
		e = await cloud.upload(progress.data)
	if e != "":
		note.add_theme_color_override("font_color", Look.VERMILION)
		note.text = s.t("cloudErr_" + e) if s.has("cloudErr_" + e) else s.t("cloudErrOther", {"e": e})
		return
	if keep:
		_build()
		return
	var back := await cloud.download()
	if back.is_empty():
		note.text = s.t("cloudNothing")
		return
	note.text = s.t("cloudFound", {"n": int(back.day) + 1, "taka": int(back.save.get("taka", 0))})
	go.text = s.t("cloudUse")
	for c in go.pressed.get_connections():
		go.pressed.disconnect(c.callable)
	go.pressed.connect(_restore.bind(back.save))


## On a phone already signed in: looks up the copy online and offers it.
func _restore_form() -> void:
	var note := Look.label("", 14, true, Look.OUTLINE)
	var go := Look.chunky(s.t("cloudRestore"), Look.SKY_DARK, Color.WHITE, 16, 5, 14)
	go.disabled = true
	_overlay(s.t("cloudTitle"), [Look.label(s.t("cloudRestoreHelp"), 14), go, note])
	_working(note)
	await _signed_in(false, "", note, go)
	go.disabled = false


## Takes the progress from online in place of this phone's.
func _restore(save: Dictionary) -> void:
	var base := Progress.fresh()
	for k in save:
		base[k] = save[k]
	progress.data = base
	progress.save()
	cloud.last_day = int(base.day)
	cloud._remember()
	Juice.tap()
	_build()


## A panel over the screen: a title, rows, and a close button.
func _overlay(title: String, rows: Array, on_close := Callable()) -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.12, 0.15, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var panel := PanelContainer.new()
	var st := Look.chunky_style(Look.CREAM, 24, 6, 4)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 16
	st.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", st)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 14
	panel.offset_right = -14
	var room := Look.safe_insets(get_viewport())
	panel.offset_top = 18 + room.x
	panel.offset_bottom = -(18 + room.y)
	shade.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var t := Look.title(title, 36, Look.OUTLINE, false)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var close := _square_button("close", s.t("close"))
	close.name = "Close"
	close.pressed.connect(shade.queue_free)
	if on_close.is_valid():
		close.pressed.connect(on_close)
	head.add_child(close)
	col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.scroll_deadzone = 12
	scroll.add_child(list)
	# Built again after a change (a switch in the settings): it stays where
	# it was scrolled to, not back at the top.
	scroll.get_v_scroll_bar().value_changed.connect(func(v: float): _overlay_scroll[title] = v)
	if _overlay_scroll.has(title):
		var keep := float(_overlay_scroll[title])
		get_tree().process_frame.connect(func(): if is_instance_valid(scroll): scroll.scroll_vertical = int(keep), CONNECT_ONE_SHOT)
	for r in rows:
		list.add_child(r)
	_let_scroll(list)


# --- The story, and into the day ---------------------------------------------------


## Plays a chapter over the screen; `then` is a scene to go to afterwards
## (an opening chapter before a character's first day), or "".
func _play_chapter(id: String, then: String) -> void:
	_then_scene = then
	var player := StoryPlayer.new()
	player.setup(story, story.chapter(id), s)
	player.finished.connect(_chapter_done)
	add_child(player)


func _chapter_done(id: String, effects: Dictionary) -> void:
	# What the chapter changes in the next days (a choice's own first).
	var c := story.chapter(id)
	if not effects.has("after") and c.has("after"):
		effects["after"] = (c.after as Dictionary).duplicate()
	if effects.has("after"):
		effects.after["who"] = str(c.get("who", ""))
	progress.finish_chapter(id, effects)
	progress.save()
	if _then_scene != "":
		_go(_then_scene)
	else:
		_build()


func _reread(id: String) -> void:
	_then_scene = ""
	var player := StoryPlayer.new()
	player.setup(story, story.chapter(id), s)
	add_child(player)


## Before a character's first day, their opening chapter.
func _start(who: String, scene: String) -> void:
	var opening := story.opening(who, progress.data)
	if not opening.is_empty():
		_play_chapter(opening.id, scene)
	else:
		_go(scene)


func _go(scene: String) -> void:
	CrashWatch.start(scene.get_file().get_basename())
	if progress.quick() and not scene.ends_with("bus.tscn"):
		_quick_sign()
	# A few pictures of the day, for its reel.
	var section: String = {"rickshaw": "rickshaw", "night": "night", "delivery": "delivery", "tea": "tea_stall", "fuchka": "fuchka",
		"hawker": "hawker", "boat": "boat"}.get(scene.get_file().get_basename(), "")
	Moments.start(get_tree().root, b.n(section + ".day_seconds") if section != "" else 300.0)
	# A day under way: paused if the phone takes the game away, lighter
	# graphics if the phone is slow (day_guard.gd).
	DayGuard.start(get_tree().root, s)
	get_tree().change_scene_to_file.call_deferred(scene)


## Over the day's first seconds: this is a one-minute day. On the root,
## so it outlives the change of scene.
func _quick_sign() -> void:
	var layer := CanvasLayer.new()
	layer.name = "QuickSign"
	layer.layer = 50
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Look.PARROT
	style.border_color = Look.OUTLINE
	style.set_border_width_all(3)
	style.set_corner_radius_all(22)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 120 + Look.safe_insets(get_viewport()).y
	var text := Look.label(s.t("quickSign"), 20, true, Color.WHITE)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	layer.add_child(box)
	get_tree().root.add_child(layer)
	var fade := layer.create_tween()
	fade.tween_interval(4.5)
	fade.tween_property(box, "modulate:a", 0.0, 0.8)
	fade.tween_callback(layer.queue_free)


# --- The Dhaka card album ------------------------------------------------------


## On the mohalla page: how much of the album is filled, and a way in.
func _album_card() -> Control:
	var panel := _card(Color("FFF6E0"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("book", Look.YELLOW, Look.OUTLINE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("cardsTitle"), 18, true))
	text.add_child(Look.label(s.t("cardsCount", {"n": (Cards.of(progress.data).owned as Array).size(), "all": Cards.count()}), 14, false, Look.MUTED))
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "CardsOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("cards"))
	row.add_child(go)
	return panel


## The album: each set with its cards, held ones in colour with their fact,
## the rest as a "?".
func _cards_page(page: VBoxContainer) -> void:
	var back := Look.chunky(s.t("friendsBack"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	back.name = "CardsBack"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_page.bind("hub"))
	page.add_child(back)
	page.add_child(_caption(s.t("cardsTitle")))
	var how := Look.label(s.t("cardsHow", {"n": int(b.n("cards.set_tara"))}), 14, false, Look.MUTED)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(how)
	for set_info in Cards.sets():
		var held := Cards.held_in(progress.data, str(set_info.id))
		var all := (set_info.cards as Array).size()
		page.add_child(Look.label("%s · %s" % [str(set_info.name.get(s.lang, set_info.name.en)), s.num("%d/%d" % [held, all])], 17, true, Color(str(set_info.colour))))
		# What the whole set gives, with its picture.
		var gift := Cards.gift_of(str(set_info.id))
		if gift.size() == 2:
			var gift_row := HBoxContainer.new()
			gift_row.add_theme_constant_override("separation", 8)
			gift_row.add_child(_prize_picture({"look": gift}, 36))
			var paid: bool = (Cards.of(progress.data).sets_paid as Array).has(str(set_info.id))
			var gl := Look.label(s.t("setGiftGot" if paid else "setGiftWill", {"what": s.t("look_" + str(gift[1]))}), 14, true, Look.PARROT_DARK if paid else Look.MUTED)
			gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			gift_row.add_child(gl)
			page.add_child(gift_row)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		page.add_child(grid)
		for c in set_info.cards:
			grid.add_child(_album_tile(c, set_info))


func _album_tile(c: Dictionary, set_info: Dictionary) -> Control:
	var have := Cards.owned(progress.data, str(c.id))
	var colour := Color(str(set_info.colour))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Look.card(colour if have else Color("E9E3D8"), 14, 3))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 150)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var pic: Control = CardArt.picture(str(c.id), Vector2(0, 74)) if have else null
	if pic != null:
		col.add_child(pic)
	else:
		var icon := Look.icon(str(set_info.icon) if have else "lock", 34, Color.WHITE if have else Look.MUTED)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(icon)
	var name := Look.label(str(c.name.get(s.lang, c.name.en)) if have else "?", 14, true, Color.WHITE if have else Look.MUTED)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name)
	if have:
		var fact := Look.label(str(c.fact.get(s.lang, c.fact.en)), 11, false, Color(1, 1, 1, 0.92))
		fact.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(fact)
	return panel


## Eid: the family's salami, shown once on the mohalla page.
func _salami_card() -> Control:
	var panel := _card(Color("E8F7EE"), 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("coin", Look.PARROT, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(Look.label(s.t("salamiTitle"), 18, true, Look.PARROT_DARK))
	var line := Look.label(s.t("salamiLine", {"taka": int(_salami.taka), "tara": int(_salami.tara)}), 14, false)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(line)
	panel.ready.connect(func(): Juice.celebrate(self, "sparkle"))
	return panel


# --- The free season pass --------------------------------------------------------


## On the mohalla page: this month's pass, the tier reached, prizes waiting.
func _pass_card() -> Control:
	var panel := _card(Color("1C3E7B"), 20)
	panel.name = "SeasonCard"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var date := progress.date()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.add_child(_icon_tile("star", Look.YELLOW, Look.OUTLINE))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	titles.add_child(Look.label(s.t("seasonTitle"), 18, true, Look.YELLOW))
	titles.add_child(Look.label(s.t("seasonTier", {"n": Season.open_tiers(progress.data, date), "all": Season.tiers().size()}), 15, true, Color.WHITE))
	top.add_child(titles)
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "SeasonOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("season"))
	top.add_child(go)
	col.add_child(top)
	var into := Season.points(progress.data, date) % Season.per_tier()
	if Season.open_tiers(progress.data, date) < Season.tiers().size():
		col.add_child(Look.bar(into, Season.per_tier(), Look.YELLOW, 14))
	var waiting := Season.waiting(progress.data, date)
	if waiting > 0:
		col.add_child(Look.label(s.t("seasonWaiting", {"n": waiting}), 14, true, Look.PARROT))
	return panel


## The pass: every tier's prize, claimed, to claim, or still locked.
func _season_page(page: VBoxContainer) -> void:
	var back := Look.chunky(s.t("friendsBack"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	back.name = "SeasonBack"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_page.bind("hub"))
	page.add_child(back)
	page.add_child(_caption(s.t("seasonTitle")))
	var how := Look.label(s.t("seasonHow", {"n": Season.per_tier()}), 14, false, Look.MUTED)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(how)
	var date := progress.date()
	var open := Season.open_tiers(progress.data, date)
	for t in range(1, Season.tiers().size() + 1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var panel := _card(Color.WHITE if t <= open else Color("ECE6DA"), 14)
		panel.add_child(row)
		var num := Look.label(s.num(str(t)), 20, true, Look.SKY_DARK if t <= open else Look.MUTED)
		num.custom_minimum_size = Vector2(36, 0)
		row.add_child(num)
		var pic := _prize_picture(Season.tiers()[t - 1])
		if t > open:
			pic.modulate = Color(1, 1, 1, 0.55)
		row.add_child(pic)
		var what := Look.label(_prize_text(Season.tiers()[t - 1]), 15, true, Look.OUTLINE if t <= open else Look.MUTED)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(what)
		if Season.claimed(progress.data, date, t):
			row.add_child(Look.icon("check", 28, Look.PARROT))
		elif t <= open:
			var take := Look.chunky(s.t("seasonClaim"), Look.PARROT, Color.WHITE, 15, 3, 12)
			take.name = "SeasonClaim_%d" % t
			take.autowrap_mode = TextServer.AUTOWRAP_OFF
			take.pressed.connect(_claim_tier.bind(t))
			row.add_child(take)
		else:
			row.add_child(Look.icon("lock", 24, Look.MUTED))
		page.add_child(panel)


## A prize, small: the rickshaw plate's own picture, the character in the
## outfit's colours, a card, a photo frame, or stars.
func _prize_picture(prize: Dictionary, px := 52) -> Control:
	if prize.has("look"):
		var who := str(prize.look[0])
		var l := Goods.look(who, str(prize.look[1]))
		if l.has("picture") and ResourceLoader.exists("res://textures/ui/%s.png" % str(l.picture)):
			return _icon_tile(str(l.picture), Look.CREAM, Color.WHITE, px)
		var tile := PanelContainer.new()
		var st := Look.card(Color(str(l.get("shirt", "F4F1E8"))), 14, 3)
		st.content_margin_left = 0
		st.content_margin_right = 0
		st.content_margin_top = 0
		st.content_margin_bottom = 0
		tile.add_theme_stylebox_override("panel", st)
		tile.custom_minimum_size = Vector2(px, px)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.clip_contents = true
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lower := ColorRect.new()
		lower.color = Color(str(l.get("lower", l.get("shirt", "F4F1E8"))))
		lower.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lower.offset_top = -px * 0.36
		lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(lower)
		var face := TextureRect.new()
		face.texture = Look.icon_texture(str(CAST_FACE.get(who, "rahim")), px)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.set_anchors_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(face)
		tile.add_child(holder)
		return tile
	if prize.has("frame"):
		return _icon_tile("bunting", Look.MAGENTA, Color.WHITE, px)
	if prize.has("card"):
		return _icon_tile("plate_tiger", Look.SKY, Color.WHITE, px)
	return _icon_tile("star", Look.YELLOW, Look.OUTLINE, px)


func _prize_text(prize: Dictionary) -> String:
	var parts := PackedStringArray()
	if prize.has("look"):
		parts.append(s.t("look_" + str(prize.look[1])))
	if prize.has("frame"):
		parts.append(s.t("seasonFrame", {"name": s.t(str(prize.frame))}))
	if prize.has("card"):
		parts.append(s.t("seasonCard"))
	if prize.has("tara"):
		parts.append(s.t("seasonStars", {"n": int(prize.tara)}))
	return " + ".join(parts)


func _claim_tier(t: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var got := Season.claim(progress.data, b, progress.date(), t, rng)
	if got.is_empty():
		return
	progress.save()
	Juice.celebrate(self, "sparkle")
	_build()


# --- Stickers ----------------------------------------------------------------------


func _stickers_card() -> Control:
	var panel := _card(Color("F0F7FF"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	row.add_child(_icon_tile("smile", Look.SKY_DARK, Color.WHITE))
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Look.label(s.t("stickersTitle"), 18, true))
	text.add_child(Look.label(s.t("stickersLine"), 14, false, Look.MUTED))
	var go := Look.chunky(s.t("friendsOpen"), Look.YELLOW, Look.OUTLINE, 16, 4, 14)
	go.name = "StickersOpen"
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(show_page.bind("stickers"))
	row.add_child(go)
	return panel


## The stickers: tap one to send it (Messenger, WhatsApp, or save it).
func _stickers_page(page: VBoxContainer) -> void:
	var back := Look.chunky(s.t("friendsBack"), Color.WHITE, Look.OUTLINE, 15, 3, 14)
	back.name = "StickersBack"
	back.autowrap_mode = TextServer.AUTOWRAP_OFF
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(show_page.bind("hub"))
	page.add_child(back)
	page.add_child(_caption(s.t("stickersTitle")))
	var how := Look.label(s.t("stickersHow"), 14, false, Look.MUTED)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(how)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for st in Stickers.LIST:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var view := Stickers.view(str(st[0]), s.t(str(st[1])), Color(str(st[2])), 200.0)
		var holder := CenterContainer.new()
		holder.add_child(view)
		cell.add_child(holder)
		var send := Look.chunky(s.t("stickerSend"), Look.PARROT, Color.WHITE, 15, 3, 12)
		send.name = "Sticker_" + str(st[1])
		send.pressed.connect(_send_sticker.bind(st))
		cell.add_child(send)
		grid.add_child(cell)


func _send_sticker(st: Array) -> void:
	var img: Image = await Stickers.picture(self, str(st[0]), s.t(str(st[1])), Color(str(st[2])))
	if not Share.image(img, "sticker", s.t("stickerShareLine")):
		_open_whatsapp_text(s.t("stickerShareLine"))


func _open_whatsapp_text(text: String) -> void:
	OS.shell_open("https://wa.me/?text=" + text.uri_encode())


# --- The Dhaka traffic challenge -------------------------------------------------


## Today's one-minute ride, the same for everyone: my friends' times and
## mine, fastest first, and the way in.
func _traffic_card() -> Control:
	var panel := _card(Color("FFF0E6"), 20)
	panel.name = "TrafficCard"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	col.add_child(Look.label(s.t("trafficTitle"), 18, true, Look.VERMILION))
	var about := Look.label(s.t("trafficAbout"), 14, false, Look.MUTED)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	var board := Race.board(progress.data, progress.date())
	if board.is_empty():
		col.add_child(Look.label(s.t("trafficNobody"), 14, true, Look.OUTLINE))
	for i in mini(board.size(), 5):
		var r: Dictionary = board[i]
		var who: String = s.t("onYou") if r.me else str(r.name)
		col.add_child(Look.label(s.t("trafficRow", {"n": i + 1, "name": who, "s": s.num("%.1f" % float(r.time))}), 15, true, Look.PARROT_DARK if r.me else Look.OUTLINE))
	var go := Look.chunky(s.t("trafficGo"), Look.VERMILION, Color.WHITE, 17, 4, 14)
	go.name = "TrafficGo"
	go.pressed.connect(func():
		Race.next = true
		_go("res://scenes/rickshaw.tscn"))
	col.add_child(go)
	return panel


# --- The school league --------------------------------------------------------------


## Where I study (to pick), and the week's board of places.
func _school_card() -> Control:
	var panel := _card(Color("EEF3FF"), 18)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Look.label(s.t("instTitle"), 17, true, Look.SKY_DARK))
	var pick := OptionButton.new()
	pick.name = "SchoolPick"
	pick.add_theme_font_override("font", Look.font(Look.BOLD))
	pick.add_item(s.t("instNone"))
	var ids := [""]
	for sc in School.list():
		pick.add_item(str(sc.get(s.lang, sc.en)))
		ids.append(str(sc.id))
	pick.selected = maxi(0, ids.find(School.mine(progress.data)))
	pick.item_selected.connect(func(i: int):
		School.choose(progress.data, ids[i])
		progress.save()
		if cloud.enabled():
			cloud.publish_card(Leaderboard.card(progress.data, progress.date()))
		_school_state = ""
		_load_schools())
	box.add_child(pick)
	if _school_state == "loading":
		box.add_child(Look.label(s.t("leagueLoading"), 14, false, Look.MUTED))
	elif _school_rows.is_empty():
		box.add_child(Look.label(s.t("instEmpty"), 14, false, Look.MUTED))
	for i in mini(_school_rows.size(), 8):
		var r: Dictionary = _school_rows[i]
		var mine := str(r.id) == School.mine(progress.data)
		box.add_child(Look.label(s.t("instRow", {"n": i + 1, "name": School.name_of(str(r.id), s.lang), "points": int(r.points), "players": int(r.players)}),
			15, true, Look.PARROT_DARK if mine else Look.OUTLINE))
	var help := Look.label(s.t("instHelp"), 13, false, Look.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(help)
	return panel


## This week's points of every place, fetched once per visit to the page.
func _load_schools() -> void:
	if _school_state != "" or not cloud.enabled():
		return
	_school_state = "loading"
	var week := Friends.week_of(progress.date())
	var stats := {}
	for sc in School.list():
		stats[str(sc.id)] = await cloud.stats_of(School.field(str(sc.id), week))
	_school_rows = School.board(stats)
	_school_state = "ok"
	if _page == "board":
		_build()
