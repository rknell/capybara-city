extends SceneTree

const Town = preload("res://scripts/town.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func loaded(cards: Array) -> int:
	return cards.filter(func(card): return card.icon != null).size()

func run() -> void:
	var town := Town.new()
	var path := "user://dress-loading-%d" % OS.get_process_id()
	town.wardrobe_save_path = path + ".wardrobe"
	town.editor.path = path + ".plots"
	town.home.path = path + ".home"
	root.add_child(town)
	await process_frame
	var hud := town.hud
	town.select_index(0)
	var start := Time.get_ticks_usec()
	town.set_view(Town.View.DRESS)
	print("Dress open: %.1f ms" % ((Time.get_ticks_usec()-start)/1000.0))
	var clothes: Array = hud.creator_cards["Clothes"]
	check(hud.creator.visible and loaded(clothes) == 0,"Dress opens before building any outfit thumbnails")
	clothes[1].pressed.emit()
	check(hud.creator_model.clothes == 1 and clothes[1].button_pressed,
		"outfits can be selected before their thumbnails load")
	var previous := 0
	var card_size := Vector2.ZERO
	for frame in 24:
		await process_frame
		if frame == 1:
			card_size = clothes[0].size
		var count := loaded(clothes)
		check(count-previous <= 1,"at most one thumbnail is built per frame")
		previous = count
	check(previous > 0 and previous < clothes.size(),"visible outfits load while offscreen outfits stay unloaded")
	check(clothes[0].size.is_equal_approx(card_size),"loading images preserves the card layout")
	check(clothes.back().icon == null,"the last outfit is not loaded on opening")
	var cached: Texture2D = clothes[0].icon
	hud.creator_scroll.ensure_control_visible(clothes.back())
	for frame in 24:
		await process_frame
		if clothes.back().icon != null:
			break
	check(clothes.back().icon != null,"scrolling loads newly visible outfits")
	hud.creator_categories["Extras"].pressed.emit()
	hud.creator_categories["Fur"].pressed.emit()
	for frame in 3:
		await process_frame
	check(loaded(hud.creator_cards["Extras"]) == 0,"switching categories cancels obsolete thumbnail work")
	hud.creator_categories["Shoes"].pressed.emit()
	town.set_view(Town.View.TOWN)
	for frame in 3:
		await process_frame
	check(loaded(hud.creator_cards["Shoes"]) == 0,"closing the menu stops pending thumbnail work")
	town.set_view(Town.View.DRESS)
	check(clothes[0].icon == cached,"reopening reuses cached outfit thumbnails")
	for frame in 3:
		await process_frame
	if DisplayServer.get_name() != "headless":
		check(clothes[0].icon is ImageTexture and clothes[0].get_child_count() == 0,
			"rendered thumbnails release their 3D scenes after caching")
	town.free()
	for suffix in [".wardrobe",".plots",".home"]:
		DirAccess.remove_absolute(path+suffix)
	print("Dress loading failures: ",failures)
	quit(int(failures != 0))
