extends RefCounted
const Rules = preload("res://core/jewel_rules.gd")

func peak(tap: AudioEffectCapture) -> float:
	var count := tap.get_frames_available()
	var result := 0.0
	if count>0:
		for v in tap.get_buffer(count):
			result = maxf(result,maxf(absf(v.x),absf(v.y)))
	return result

func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Variant = tree.current_scene
	scene.set_physics_process(false)
	scene.muted=false
	scene.paused=false
	scene.screen=2
	scene.game.reset(0xadad)
	var tap := AudioEffectCapture.new()
	AudioServer.add_bus()
	var bus := AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"QA Harbor")
	AudioServer.add_bus_effect(bus,tap)
	AudioServer.set_bus_volume_db(bus,-80.0)
	scene._music.bus="QA Harbor"
	scene._music_out.bus="QA Harbor"
	for voice in scene._voices:
		voice.bus="QA Harbor"
	var peaks := []
	for slot in 16:
		scene.game.speed_index=slot
		scene._sync_music()
		await tree.create_timer(0.09).timeout
		tap.clear_buffer()
		await tree.create_timer(0.12).timeout
		peaks.append(snappedf(peak(tap),0.0001))
		assert(scene._slot==slot and scene._music.playing and scene._music.stream.loop)
	ctx.log("Music peaks %s" % [peaks])
	await tree.create_timer(scene.MUSIC_FADE_SECONDS+0.1).timeout
	assert(not scene._music_out.playing)
	scene._music.seek(scene._music.stream.get_length()-0.08)
	await tree.create_timer(0.35).timeout
	assert(scene._music.playing and scene._music.get_playback_position()<1.0)
	scene.paused=true
	assert(scene._music.stream_paused)
	scene.paused=false
	scene._music.stop()
	await tree.create_timer(0.16).timeout
	var sounds := []
	for key in [&"cycle",&"contact",&"pulse",&"fill"]:
		tap.clear_buffer()
		scene._effect(key)
		await tree.create_timer(0.28).timeout
		sounds.append(snappedf(peak(tap),0.0001))
	ctx.log("SFX peaks %s" % [sounds])
	scene.muted=true
	scene._sync_music()
	await tree.create_timer(0.12).timeout
	tap.clear_buffer()
	scene._effect(&"cycle")
	await tree.create_timer(0.18).timeout
	var silent := peak(tap)
	scene._music.bus="Master"
	scene._music_out.bus="Master"
	for voice in scene._voices:
		voice.bus="Master"
	AudioServer.remove_bus(bus)
	scene.screen=0
	scene._sync_music()
	scene.set_physics_process(true)
	assert(peaks.min()>0 and sounds.min()>0 and silent<0.00001)
	var game := Rules.new()
	var events := []
	game.effect.connect(func(cue: StringName) -> void: events.append(cue))
	var sequence: Array[PackedInt32Array] = [PackedInt32Array([1,1,1])]
	game.reset(17,sequence)
	game.rotate(1)
	for i in 12:
		game.move(Vector2i.DOWN)
	for i in 10:
		game.step(false)
	game.drop()
	for i in Rules.CLEAR_TICKS:
		game.step(false)
	assert(events.count(&"cycle")==1 and events.count(&"contact")==1 and events.count(&"pulse")==6)
	game.reset(0xadad)
	for y in range(1,13):
		game.cells[y*6+3]=1+y%4
	game.drop()
	for i in 200:
		game.step(false)
	assert(events.count(&"fill")==12)
	ctx.log("PASS: audio signal, loop, pause, mute, 1 rotation, 1 contact, 6 pulses, 12 fill")
