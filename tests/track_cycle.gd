extends RefCounted
func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Variant = tree.current_scene
	assert(scene._profile_path().contains("qa"))
	scene.title.reset_view()
	scene.muted=false
	scene._choose(0)
	while scene.switching:
		await tree.process_frame
	var g: Variant = scene.game
	var tracks := []
	scene.set_physics_process(false)
	scene._music.volume_db=-60
	for voice in scene._voices:
		voice.volume_db=-60
	for i in 17:
		assert(g.speed_index==i and scene._slot==i%16)
		await tree.create_timer(0.14).timeout
		assert(scene._music.playing and scene._music.get_playback_position()>0.0)
		assert(scene._music.stream.packet_sequence==scene.TRACKS[i%16].packet_sequence)
		tracks.append(scene._slot+1)
		if i==16:
			break
		g.progress=67
		g.active=PackedInt32Array([1,1,1])
		g.drop()
		for j in 102:
			g.step(false)
		assert(g.active[0]==7 and g.stage==i+1 and scene._slot==i%16)
		g.drop()
		for j in 86:
			g.step(false)
	ctx.log("PASS switched via magic drops %s" % [tracks])
	scene.set_physics_process(true)
	await tree.physics_frame
	await tree.physics_frame
	var cfg:=ConfigFile.new()
	assert(cfg.load(scene._profile_path())==OK and cfg.get_value("records","endless")==g.score)
	var high: int=g.score
	scene._reset_round()
	assert(scene.records[1]==high and g.score==0)
	scene._show_menu()
	while scene.switching:
		await tree.process_frame
	assert(scene.title.mode_bests[0]==high and not scene._music.playing)
	ctx.log("PASS saved in play and retained after restart, best=%d" % high)