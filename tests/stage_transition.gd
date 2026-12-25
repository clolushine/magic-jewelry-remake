extends SceneTree
const Main = preload("res://magic_jewelry.tscn")
const Rules = preload("res://core/jewel_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func settle() -> void:
	await create_timer(0.95).timeout

func advance_stage(scene: Variant) -> void:
	var g: Variant = scene.game
	var previous: int = g.speed_index
	g.progress=67
	g.active=PackedInt32Array([1,1,1])
	g.drop()
	for j in 102:
		g.step(false)
	assert(g.active[0]==Rules.MAGIC and g.speed_index==previous)
	g.drop()
	for j in 86:
		g.step(false)
	assert(g.speed_index==(previous+1)%256)

func _run() -> void:
	assert(DisplayServer.get_name()=="headless")
	var scene: Variant=Main.instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	scene.title.music_gain=80
	scene.title.fx_gain=0
	scene.muted=false
	scene.title.muted=false
	scene._choose(0)
	while scene.switching:
		await process_frame
	scene.set_physics_process(false)
	var old_player: AudioStreamPlayer = scene._music
	var old_shade: Color = scene.sky.paint.get_shader_parameter("shade")
	assert(scene._slot==0 and old_player.playing and scene.sky._original_mix==1.0)
	advance_stage(scene)
	assert(scene._slot==1 and scene.sky.palette==1)
	assert(scene._music_out==old_player and old_player.playing and scene._music.playing)
	assert(scene._music.volume_linear<0.001 and scene.sky.paint.get_shader_parameter("shade")==old_shade)
	await create_timer(0.31).timeout
	var shade: Color = scene.sky.paint.get_shader_parameter("shade")
	assert(shade!=old_shade and not shade.is_equal_approx(Color(scene.sky.PALETTES[1][0])))
	assert(scene.sky._original_mix>0.0 and scene.sky._original_mix<1.0)
	assert(scene._music.volume_linear>0.0 and scene._music.volume_linear<scene._music_gain())
	assert(scene._music_out.volume_linear>0.0 and scene._music_out.volume_linear<scene._music_gain())
	scene.paused=true
	var gain: float=scene._music.volume_linear
	var frozen: Color=scene.sky._palette_colors[0]
	await create_timer(0.25).timeout
	assert(scene._music.stream_paused and scene._music_out.stream_paused)
	assert(is_equal_approx(gain,scene._music.volume_linear) and scene.sky._palette_colors[0]==frozen)
	scene.paused=false
	await settle()
	assert(not scene._music_out.playing and scene._music.playing and is_equal_approx(scene._music.volume_linear,scene._music_gain()))
	assert(scene.sky._palette_colors[0].is_equal_approx(Color(scene.sky.PALETTES[1][0])) and scene.sky._original_mix==0.0)
	# All original tracks, including 16 -> 01, and the original-paint return.
	for i in range(2,17):
		advance_stage(scene)
		assert(scene._slot==i%16 and scene.sky.palette==i%8)
		assert(scene._music.stream.loop and scene._music.stream.packet_sequence==scene.TRACKS[i%16].packet_sequence)
		await settle()
		assert(not scene._music_out.playing and scene._music.playing)
		assert(is_equal_approx(scene.sky._original_mix,1.0 if i%8==0 else 0.0))
		assert(scene.sky._palette_colors[0].is_equal_approx(Color(scene.sky.PALETTES[i%8][0])))
	print("PASS stage 01-16 and wrap; 8 palettes, original paint blended; paused transition resumes")
	advance_stage(scene)
	await create_timer(0.18).timeout
	var before: Color=scene.sky._palette_colors[0]
	advance_stage(scene)
	assert(scene.sky._palette_colors[0]==before and scene._slot==2)
	scene.muted=true
	scene._sync_music()
	assert(not scene._music.playing and not scene._music_out.playing)
	scene.muted=false
	scene._sync_music()
	assert(scene._music.playing and not scene._music_out.playing and scene._slot==2)
	scene._reset_round()
	assert(scene._slot==0 and scene.sky.palette==0 and scene.sky._original_mix==1.0 and not scene._music_out.playing)
	advance_stage(scene)
	scene._show_menu()
	while scene.switching:
		await process_frame
	assert(scene.screen==0 and not scene._music.playing and not scene._music_out.playing and scene.sky.palette==0)
	print("PASS rapid retarget, mute/unmute, restart, title cleanup")
	quit(0)
