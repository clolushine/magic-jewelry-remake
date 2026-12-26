extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func key(scene: Node, code: Key, alt := false) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.pressed=true
	e.alt_pressed=alt
	scene._unhandled_input(e)

func _run() -> void:
	var scene: Variant = preload("res://magic_jewelry.tscn").instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	var t: Variant=scene.title
	t.cursor=5
	key(scene,KEY_ENTER)
	assert(t.page==t.Page.SETTINGS and t._setting_count()==5)
	for i in 3:
		key(scene,KEY_DOWN)
	assert(t.setting==3)
	key(scene,KEY_RIGHT)
	await create_timer(0.55).timeout
	assert(t.fullscreen)
	var cfg:=ConfigFile.new()
	assert(cfg.load(scene._profile_path())==OK and cfg.get_value("display","fullscreen")==true)
	if DisplayServer.get_name()!="headless":
		assert(root.mode==Window.MODE_FULLSCREEN)
		assert(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP)
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		image.save_png("user://prism_fullscreen_qa.png")
		print("FULLSCREEN ",root.size," viewport ",root.content_scale_size)
		assert(absf(float(root.size.x)/root.size.y-float(root.content_scale_size.x)/root.content_scale_size.y)<0.01)
		key(scene,KEY_ESCAPE)
		scene._choose(0)
		while scene.switching:
			await process_frame
		await create_timer(0.6).timeout
		assert(scene.screen==2)
		await RenderingServer.frame_post_draw
		scene.set_physics_process(false)
		root.get_texture().get_image().save_png("user://prism_fullscreen_board_qa.png")
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_fullscreen_board_cloud_qa.png")
		scene.set_physics_process(true)
		scene._show_menu()
		while scene.switching:
			await process_frame
		t.cursor=5
		key(scene,KEY_ENTER)
	key(scene,KEY_F11)
	await create_timer(0.55).timeout
	assert(not t.fullscreen)
	if DisplayServer.get_name()!="headless":
		assert(root.mode==Window.MODE_WINDOWED)
		print("RESTORED ",root.size)
		key(scene,KEY_ESCAPE)
		scene._choose(0)
		while scene.switching:
			await process_frame
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		scene.set_physics_process(false)
		root.get_texture().get_image().save_png("user://prism_window_statue_qa.png")
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_window_statue_b_qa.png")
		scene.set_physics_process(true)
		scene._show_menu()
		while scene.switching:
			await process_frame
		t.cursor=5
		key(scene,KEY_ENTER)
	key(scene,KEY_ENTER,true)
	await create_timer(0.3).timeout
	assert(t.fullscreen)
	key(scene,KEY_ENTER,true)
	await create_timer(0.3).timeout
	assert(not t.fullscreen)
	assert(cfg.load(scene._profile_path())==OK and cfg.get_value("display","fullscreen")==false)
	assert(t.page==t.Page.SETTINGS)
	print("PASS display settings, save, F11, Alt+Enter and aspect preservation")
	quit(0)
