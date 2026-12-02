## The evening reminder (settings, off unless the player turns it on): the
## phone shows "Rahim Chacha is waiting" at half past seven in the evening
## on a day not yet played. Made by the Android plugin (android-plugin:
## Reminder.kt); elsewhere nothing happens.
extends RefCounted

const SETTINGS := "user://settings.cfg"
const HOUR := 19
const MINUTE := 31


static func wanted() -> bool:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		return bool(c.get_value("reminder", "on", false))
	return false


static func save_wanted(value: bool) -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	c.set_value("reminder", "on", value)
	c.save(SETTINGS)


static func _plugin() -> Object:
	if not Engine.has_singleton("GoogleSignIn"):
		return null
	var p := Engine.get_singleton("GoogleSignIn")
	return p if p.has_method("setReminder") else null


## The alarm as the setting says, with the words in the player's language.
static func apply(s: Object) -> void:
	var p := _plugin()
	if p == null:
		return
	if wanted():
		p.setReminder(HOUR, MINUTE, s.t("reminderTitle"), s.t("reminderText"), s.t("reminder"))
	else:
		p.cancelReminder()


## Turned on: ask the phone to allow notifications (Android 13 and later).
static func ask() -> void:
	var p := _plugin()
	if p != null:
		p.askNotifications()


## A day was started: no reminder tonight.
static func played() -> void:
	var p := _plugin()
	if p != null:
		p.markPlayed()
