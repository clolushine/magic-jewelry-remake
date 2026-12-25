extends SceneTree
const Main = preload("res://magic_jewelry.tscn")
const UI = preload("res://jewel_ui.gd")
var scene:Variant
var capture_dir:=""
var png_count:=0
func _initialize() -> void:
	call_deferred("_run")
func key(code: Key) -> void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	scene._unhandled_input(ev)
func joy(code:JoyButton) -> void:
	var ev:=InputEventJoypadButton.new()
	ev.device=1234
	ev.button_index=code
	ev.pressed=true
	scene._unhandled_input(ev)
	ev.pressed=false
	scene._unhandled_input(ev)
func shot(name:String) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name()=="headless":
		return
	scene.title.queue_redraw()
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(capture_dir.path_join(name+".png"))==OK)
	png_count+=1
func open_language() -> void:
	scene.title.reset_view()
	scene.title.cursor=2
	key(KEY_ENTER)
	assert(scene.title.page==scene.title.Page.LANGUAGE)
func _run() -> void:
	var args:=OS.get_cmdline_user_args()
	if args.has("--capture"):
		capture_dir=args[args.find("--capture")+1]
	scene=Main.instantiate()
	root.add_child(scene)
	current_scene=scene
	scene.muted=true
	scene.title.muted=true
	assert(scene._profile_path().contains("qa"))
	assert(UI.WORDS.size()==10 and scene.title.BEST_INK.size()==10)
	assert(scene.title.LANGUAGE_ORDER==[0,8,2,3,1,5,6,9,4,7])
	for i in UI.WORDS.size():
		var texture:Texture2D=UI.WORDS[i]
		assert(texture.get_size()==Vector2(960,4060))
		var im:=texture.get_image()
		for row in UI.KEYS.size()+8:
			var part:=im.get_region(Rect2i(0,row*70,960,70))
			assert(part.get_used_rect().has_area(),"empty row %d locale %d"%[row,i])
		open_language()
		scene.title.choice=i
		key(KEY_ENTER)
		assert(scene.ui.language==i and scene.title.ui.language==i)
		var cfg:=ConfigFile.new()
		assert(cfg.load(scene._profile_path())==OK and cfg.get_value("display","locale")==i)
		var centers:Array[Vector2]=scene.title.best_row_centers("00075823")
		var ink:Vector4=scene.title.BEST_INK[i]
		assert(absf(centers[0].y+((ink.y+ink.w)/2-35)*0.19-228.0)<0.001)
	# Geometry shared by drawing and mouse picking, including the new last row.
	open_language()
	for i in 10:
		var r:Rect2=scene.title._language_rect(i)
		assert(r.position.y>=85 and r.end.y<=183 and r.has_point(r.get_center()))
		assert(scene.title._language_at_point(r.get_center())==scene.title.LANGUAGE_ORDER[i])
		for j in range(i+1,10):
			assert(not r.intersects(scene.title._language_rect(j)))
	scene.title.choice=7
	key(KEY_RIGHT)
	assert(scene.title.choice==0)
	key(KEY_RIGHT)
	assert(scene.title.choice==8)
	key(KEY_LEFT)
	assert(scene.title.choice==0)
	key(KEY_UP)
	assert(scene.title.choice==4)
	key(KEY_DOWN)
	assert(scene.title.choice==0)
	scene.title.choice=5
	joy(JOY_BUTTON_DPAD_DOWN)
	assert(scene.title.choice==9)
	joy(JOY_BUTTON_A)
	assert(scene.ui.language==9)
	open_language()
	await shot("ten-languages")
	key(KEY_ESCAPE)
	for i in [8,9]:
		open_language()
		scene.title.choice=i
		key(KEY_ENTER)
		await shot("home-%d"%i)
		scene.title.cursor=4
		key(KEY_ENTER)
		await shot("help-%d"%i)
		key(KEY_ESCAPE)
		scene.title.cursor=5
		key(KEY_ENTER)
		await shot("settings-%d"%i)
		key(KEY_ESCAPE)
		scene.title.cursor=0
		key(KEY_ENTER)
		while scene.switching:
			await process_frame
		scene.set_physics_process(false)
		scene.paused=false
		scene._backgrounded=false
		await shot("board-%d"%i)
		scene.paused=true
		scene._last_gamepad=true
		await shot("pause-%d"%i)
		scene.paused=false
		scene._show_menu()
		while scene.switching:
			await process_frame
		scene.set_physics_process(true)
	# New language must be restored when the application opens the same settings file.
	var qa_path:String=scene._qa_path
	var another:Variant=Main.instantiate()
	another._qa_path=qa_path
	scene.queue_free()
	await process_frame
	root.add_child(another)
	current_scene=another
	another.muted=true
	another.title.muted=true
	assert(another.ui.language==9 and another.title.ui.language==9)
	scene=another
	root.size=Vector2i(512,1024)
	scene.mobile_layout=true
	scene.title.pad_mode=1
	scene._layout()
	open_language()
	await shot("ten-languages-portrait")
	key(KEY_ESCAPE)
	scene.title.cursor=0
	key(KEY_ENTER)
	while scene.switching:
		await process_frame
	scene.set_physics_process(false)
	scene._layout()
	assert(scene._portrait_play())
	await shot("russian-portrait")
	print("PASS all ten locale textures and labels, persisted options, keyboard and gamepad wrap, shared click geometry, desktop and portrait. PNGs=",png_count)
	quit(0)
