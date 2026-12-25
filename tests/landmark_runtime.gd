extends SceneTree
const Main = preload("res://magic_jewelry.tscn")
const Rules = preload("res://core/jewel_rules.gd")
const WANT := [0,1,1,0,2,0,2,0,0,1,1,1,0,1,1,0]

func _initialize() -> void:
	call_deferred("_run")

func advance_stage(scene: Variant) -> void:
	var g: Variant=scene.game
	var prev: int=g.speed_index
	g.progress=67
	g.active=PackedInt32Array([1,1,1])
	g.drop()
	for j in 102:
		g.step(false)
	assert(g.active[0]==Rules.MAGIC and g.speed_index==prev)
	g.drop()
	for j in 86:
		g.step(false)
	assert(g.speed_index==(prev+1)%256)

func shot(scene: Variant, name: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	scene.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var folder:=OS.get_cmdline_user_args()[-1]
	assert(root.get_texture().get_image().save_png(folder.path_join(name))==OK)

func set_anim(scene: Variant, t: float) -> void:
	scene.sky._animal_seconds=t
	scene.sky.paint.set_shader_parameter("animal_seconds",t)

func _run() -> void:
	var scene: Variant=Main.instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	var gpu:=DisplayServer.get_name()!="headless"
	scene.title.music_gain=0
	scene.title.fx_gain=0
	scene.muted=false
	scene._choose(0)
	while scene.switching:
		await process_frame
	scene.set_physics_process(false)
	scene.paused=false
	scene._backgrounded=false
	assert(scene._slot==0 and scene.sky.landmark==0)
	assert(scene.sky._landmark_weights==Vector3(1,0,0))
	assert(scene.sky.GREAT_WALL_WIDE.get_size()==Vector2(1672,941) and scene.sky.PARIS_WIDE.get_size()==Vector2(1672,941))
	if gpu:
		await shot(scene,"01-new-york.png")
	for i in range(1,17):
		var last: Vector3=scene.sky._landmark_weights
		advance_stage(scene)
		assert(scene._slot==i%16 and scene.sky.palette==i%8)
		assert(scene.sky.landmark==WANT[i%16])
		assert(scene._music.stream.packet_sequence==scene.TRACKS[i%16].packet_sequence)
		assert(scene.sky._landmark_weights.is_equal_approx(last))
		if i==1:
			await create_timer(0.30).timeout
			var w: Vector3=scene.sky._landmark_weights
			assert(w.x>0.0 and w.y>0.0 and is_equal_approx(w.x+w.y+w.z,1.0))
			if gpu:
				await shot(scene,"02-mid-fade.png")
			scene.paused=true
			w=scene.sky._landmark_weights
			await create_timer(0.25).timeout
			assert(scene.sky._landmark_weights.is_equal_approx(w))
			scene.paused=false
		var target:=Vector3.ZERO
		target[WANT[i%16]]=1.0
		# GUI verification may lose focus while the owner uses another app.
		# Resume only the isolated QA instance; production pause remains intact.
		for tick in range(60):
			if scene._backgrounded or scene.paused:
				scene._backgrounded=false
				scene.paused=false
				scene.sky.pause_palette(false)
			await create_timer(0.035).timeout
			if scene.sky._landmark_weights.is_equal_approx(target):
				break
		assert(scene.sky._landmark_weights.is_equal_approx(target))
		for j in range(45):
			if scene._backgrounded or scene.paused:
				scene._backgrounded=false
				scene.paused=false
				scene.sky.pause_palette(false)
			await create_timer(0.025).timeout
			if scene.sky._palette_colors==scene.sky._target_colors(i%8):
				break
		assert(scene.sky._palette_colors.size()==7)
		for j in 7:
			assert(scene.sky._palette_colors[j].is_equal_approx(scene.sky._target_colors(i%8)[j]))
		if gpu:
			await shot(scene,"palette-stage-%02d.png"%i)
		if gpu and i==1:
			set_anim(scene,0.5)
			await shot(scene,"02-great-wall-head-up.png")
			set_anim(scene,1.85)
			await shot(scene,"02-great-wall-preen.png")
		if gpu and i==3:
			await shot(scene,"04-new-york-color-fire.png")
		if gpu and i==4:
			set_anim(scene,0.75)
			await shot(scene,"05-paris-peck.png")
			set_anim(scene,3.25)
			await shot(scene,"05-paris-walk.png")
			# Test the actual desktop wide and portrait transforms without
			# changing the user's persistent full-screen preferences.
			root.size=Vector2i(1281,720)
			await process_frame
			scene._layout()
			assert(scene.sky.paint.get_shader_parameter("wide_extension"))
			await shot(scene,"05-paris-wide.png")
			scene.position=Vector2.ZERO
			scene.mobile_layout=true
			scene.title.pad_mode=1
			root.size=Vector2i(512,1024)
			await process_frame
			scene._layout()
			assert(scene._portrait_play() and scene.sky.position==Vector2.ZERO)
			await shot(scene,"05-paris-portrait.png")
			scene.mobile_layout=false
			scene.title.pad_mode=0
			root.size=Vector2i(1024,960)
			await process_frame
			scene._layout()
		if gpu and i==9:
			root.size=Vector2i(1281,720)
			await process_frame
			scene._layout()
			assert(scene.sky.paint.get_shader_parameter("wide_extension"))
			set_anim(scene,1.85)
			await shot(scene,"10-great-wall-wide.png")
			scene.position=Vector2.ZERO
			scene.mobile_layout=true
			scene.title.pad_mode=1
			root.size=Vector2i(512,1024)
			await process_frame
			scene._layout()
			assert(scene._portrait_play() and scene.sky.position==Vector2.ZERO)
			await shot(scene,"10-great-wall-portrait.png")
			scene.mobile_layout=false
			scene.title.pad_mode=0
			root.size=Vector2i(1024,960)
			await process_frame
			scene._layout()
	print("PASS all 16 original tracks and wrap; landmark map ",WANT,"; 0.85 s fade, pause/resume; sound mapping intact")
	# Retarget without resetting the current blend, including muting.
	scene.sky.sync_landmark(1)
	await create_timer(0.20).timeout
	var before:Vector3=scene.sky._landmark_weights
	scene.sky.sync_landmark(4)
	assert(scene.sky._landmark_weights.is_equal_approx(before))
	await create_timer(0.92).timeout
	assert(scene.sky._landmark_weights.is_equal_approx(Vector3(0,0,1)))
	scene.muted=true
	scene._reset_round()
	assert(scene.sky.landmark==0 and scene.sky._landmark_weights==Vector3(1,0,0))
	print("PASS interrupted fade, restart resets landmark, original audio sequence and pause semantics")
	scene.queue_free()
	await process_frame
	await process_frame
	quit(0)
