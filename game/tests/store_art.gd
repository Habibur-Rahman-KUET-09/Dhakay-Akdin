extends SceneTree
## The Play Store art: OUT/feature.png (1024x500) and OUT/icon.png (512):
##   OUT=dir godot --path game --resolution 1024x500 -s res://tests/store_art.gd
func _initialize():
	_run.call_deferred()
func _run():
	var Look = load("res://scripts/ui/look.gd")
	var out := OS.get_environment("OUT")
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 500)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color("FFE7A8")
	bg.size = Vector2(1024, 500)
	vp.add_child(bg)
	var sun := ColorRect.new()
	sun.color = Color("F6B800")
	sun.size = Vector2(1024, 150)
	sun.position = Vector2(0, 350)
	vp.add_child(sun)
	var stripe := ColorRect.new()
	stripe.color = Look.MAGENTA
	stripe.size = Vector2(1024, 14)
	stripe.position = Vector2(0, 336)
	vp.add_child(stripe)
	var who := ["kashem", "julekha", "monir", "rahim", "babu", "haripada", "ratul"]
	var tall := [300.0, 290.0, 315.0, 330.0, 320.0, 305.0, 315.0]
	var x := 425.0
	for i in who.size():
		var t := load("res://people/pictures/%s.png" % who[i]) as Texture2D
		var r := TextureRect.new()
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var h: float = tall[i] * 1.25
		var w := h * t.get_width() / t.get_height()
		r.size = Vector2(w, h)
		r.position = Vector2(x - w / 2, 500 - h + 18)
		vp.add_child(r)
		x += 86.0
	var name_label: Label = Look.title("প্রাণের ঢাকা", 96, Look.MAGENTA)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.position = Vector2(34, 60)
	vp.add_child(name_label)
	var tag: Label = Look.label("ঢাকার পথে পথে একদিন", 34, true, Look.OUTLINE)
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.position = Vector2(44, 215)
	vp.add_child(tag)
	for i in 12: await process_frame
	vp.get_texture().get_image().save_png(out + "/feature.png")
	vp.queue_free()
	var img := Image.new()
	var svg := FileAccess.get_file_as_string("res://icon.svg")
	img.load_svg_from_string(svg, 4.0)
	var icon := img
	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	img.save_png(out + "/icon.png")
	print("icon source ", icon.get_width())
	quit()
