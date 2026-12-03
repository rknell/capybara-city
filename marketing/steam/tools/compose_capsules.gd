extends SceneTree
## Deterministic platform exports from approved splash-style key art.
const FONT = preload("res://assets/plot/sign-editor/DejaVuSerif.ttf")
const OUT = "res://marketing/steam/assets/capsules/"
const SOURCE = "res://marketing/steam/assets/key-art/splash-key-art-v2.png"

class Surface extends Control:
	var art: Texture2D
	var source: Rect2
	func _draw() -> void:
		if art != null:
			draw_texture_rect_region(art,Rect2(Vector2.ZERO,size),source)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var art := ImageTexture.create_from_image(Image.load_from_file(SOURCE))
	for spec in [
		["header",920,430], ["small",462,174], ["main",1232,706],
		["vertical",748,896], ["library-capsule",600,900],
		["library-header",920,430], ["library-hero",3840,1240],
		["library-logo",1280,720]]:
		var kind: String = spec[0]
		var size := Vector2(spec[1],spec[2])
		var viewport := SubViewport.new()
		viewport.size = Vector2i(size)
		viewport.transparent_bg = kind == "library-logo"
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		var background := ColorRect.new()
		background.color = Color("401026")
		background.size = size
		background.visible = kind != "library-logo"
		viewport.add_child(background)
		if kind != "library-logo":
			var surface := Surface.new()
			surface.art = art
			surface.size = size
			if kind in ["header","library-header"]:
				surface.source = Rect2(0,250,1536,1536/size.x*size.y)
			elif kind == "small":
				surface.position.x = 288
				surface.size = Vector2(174,174)
				surface.source = Rect2(570,360,650,650)
			elif kind == "main":
				surface.source = Rect2(0,100,1536,1536/size.x*size.y)
			elif kind == "library-hero":
				# Keep the face inside Steam's central 860 x 380 crop-safe area.
				surface.position = Vector2(990,-50)
				surface.size = Vector2(1860,1240)
				surface.source = Rect2(0,0,1536,1024)
				var fade := Shader.new()
				fade.code = "shader_type canvas_item; void fragment(){ vec4 c=texture(TEXTURE,UV); c.a*=smoothstep(0.0,0.18,UV.x)*(1.0-smoothstep(0.82,1.0,UV.x))*(1.0-smoothstep(0.82,1.0,UV.y)); COLOR=c; }"
				var material := ShaderMaterial.new()
				material.shader = fade
				surface.material = material
			else:
				var width := 1024/size.y*size.x
				surface.source = Rect2(850-width/2,0,width,1024)
			viewport.add_child(surface)
			if kind in ["header","library-header"]:
				var shade := TextureRect.new()
				var texture := GradientTexture2D.new()
				texture.gradient = Gradient.new()
				texture.gradient.colors = PackedColorArray([Color("401026e8"),Color("40102600")])
				texture.fill_from = Vector2.ZERO
				texture.fill_to = Vector2(.7,0)
				shade.texture = texture
				shade.size = size
				viewport.add_child(shade)
		if kind != "library-hero":
			var label := Label.new()
			label.text = "Capybara\nCity"
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_font_override("font",FONT)
			label.add_theme_color_override("font_color",Color("ffebbf"))
			label.add_theme_color_override("font_shadow_color",Color("40102690"))
			label.add_theme_constant_override("shadow_offset_y",2)
			label.size = size
			var font_size := 150
			if kind in ["header","library-header"]:
				font_size = 78
				label.size = Vector2(455,300)
				label.position = Vector2(5,30)
			elif kind == "small":
				font_size = 52
				label.size = Vector2(288,174)
			elif kind == "main":
				label.text = "Capybara City"
				font_size = 118
				label.size.y = 220
			elif kind in ["vertical","library-capsule"]:
				font_size = 118 if kind == "vertical" else 98
				label.size.y = 300
			else:
				font_size = 230
			label.add_theme_font_size_override("font_size",font_size)
			label.add_theme_constant_override("line_spacing",-int(font_size*.15))
			viewport.add_child(label)
		await process_frame
		await RenderingServer.frame_post_draw
		var result := viewport.get_texture().get_image().save_png(OUT+kind+".png")
		if result != OK:
			printerr("Could not save "+kind)
			quit(1)
			return
		print("Exported "+kind)
		viewport.queue_free()
		await process_frame
	quit()
