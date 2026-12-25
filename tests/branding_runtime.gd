extends SceneTree
const Main = preload("res://magic_jewelry.tscn")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	assert(not ProjectSettings.get_setting("application/boot_splash/show_image"))
	assert(ProjectSettings.get_setting("application/config/icon")=="res://assets/branding/icon.png")
	var scene:Variant=Main.instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	scene.muted=true
	scene.title.muted=true
	scene.title.mode_bests=[75823,1869]
	var title:Variant=scene.title
	assert(title.REMAKE_CREDIT=="Remake by Shine Zhong · 2026")
	var args:=OS.get_cmdline_user_args()
	var dir: String=args[args.find("--capture")+1]
	for dims in [Vector2i(1024,960),Vector2i(540,960)]:
		root.size=dims
		scene.mobile_layout=dims.x<dims.y
		scene._layout()
		title.queue_redraw()
		await create_timer(0.4).timeout
		assert(title._menu_rect(6).end.y<title._home_record_y()-4.0)
		assert(title._layout_offset().y+title._home_record_y()+15.0<title.layout_size.y)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(dir.path_join("title-%d.png"%dims.x))==OK)
		print("PASS title ",dims," layout ",title.layout_size," credit ",title._home_record_y()+15.0)
	quit(0)
