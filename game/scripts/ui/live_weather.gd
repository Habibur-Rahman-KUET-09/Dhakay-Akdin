## Whether Dhaka really had fog this morning, so the game's winter fog
## comes on the days it is really there (and not on a clear one). Asked
## once a day of Open-Meteo (free, no key, nothing about the player is
## sent) when the home screen opens; kept in the settings with its date.
## Without an answer (no internet), the game goes by the month's chance as
## before (Calendar.fog_chance).
extends Node

const SETTINGS := "user://settings.cfg"
const URL := "https://api.open-meteo.com/v1/forecast?latitude=23.81&longitude=90.41&hourly=visibility,weather_code&timezone=Asia%2FDhaka&forecast_days=1"
## Fog in the morning: these hours, Dhaka's time.
const MORNING := [5, 6, 7, 8, 9]
## Fog or mist: WMO codes 45 and 48, or under this many metres to see.
const FOG_CODES := [45, 48]
const SEE_UNDER := 1000.0


## 1 if Dhaka had fog on `date` ("YYYY-MM-DD"), 0 if not, -1 if not known.
static func fog_on(date: String) -> int:
	var c := ConfigFile.new()
	if c.load(SETTINGS) != OK or str(c.get_value("weather", "date", "")) != date:
		return -1
	return int(c.get_value("weather", "fog", -1))


## From Open-Meteo's answer: 1 fog in the morning, 0 none, -1 cannot tell.
static func decide(data: Dictionary) -> int:
	var hourly: Dictionary = data.get("hourly", {})
	var times: Array = hourly.get("time", [])
	var codes: Array = hourly.get("weather_code", [])
	var see: Array = hourly.get("visibility", [])
	var seen := 0
	for i in times.size():
		var hour := int(str(times[i]).substr(11, 2))
		if not MORNING.has(hour):
			continue
		seen += 1
		var code := int(codes[i]) if i < codes.size() and codes[i] != null else -1
		var metres := float(see[i]) if i < see.size() and see[i] != null else 1e9
		if FOG_CODES.has(code) or metres < SEE_UNDER:
			return 1
	return 0 if seen > 0 else -1


## Asks once for `date`, if not asked yet; quietly, in the background.
static func refresh(parent: Node, date: String) -> void:
	if fog_on(date) >= 0 or OS.has_feature("editor_hint"):
		return
	var w: Node = (load("res://scripts/ui/live_weather.gd") as GDScript).new()
	parent.add_child(w)
	w._ask(date)


func _ask(date: String) -> void:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	if http.request(URL) != OK:
		queue_free()
		return
	var reply: Array = await http.request_completed
	if int(reply[0]) == HTTPRequest.RESULT_SUCCESS and int(reply[1]) == 200:
		var parsed = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8())
		var fog := decide(parsed) if typeof(parsed) == TYPE_DICTIONARY else -1
		if fog >= 0:
			var c := ConfigFile.new()
			c.load(SETTINGS)
			c.set_value("weather", "date", date)
			c.set_value("weather", "fog", fog)
			c.save(SETTINGS)
	queue_free()
