extends SceneTree
const Rules = preload("res://core/jewel_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene: Variant=preload("res://magic_jewelry.tscn").instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	scene.muted=false
	scene.title.muted=false
	scene.title.fx_gain=0
	var t: Variant=scene.title
	# Music room: pause current and outgoing streams and their fade, preserving track.
	t.cursor=3
	t._accept()
	t._accept()
	await create_timer(0.20).timeout
	assert(t.page==t.Page.MUSIC and t.player.playing)
	var stream: AudioStream=t.player.stream
	if DisplayServer.get_name()!="headless":
		# Minimize the actual QA window; no simulated notification for this check.
		root.mode=Window.MODE_MINIMIZED
		await create_timer(0.35).timeout
		print("REAL MINIMIZE background=",scene._backgrounded," music paused=",t.player.stream_paused)
		assert(scene._backgrounded and t.player.stream_paused)
		root.mode=Window.MODE_WINDOWED
		root.grab_focus()
		await create_timer(0.35).timeout
		assert(not scene._backgrounded and not t.player.stream_paused and t.player.stream==stream)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	print("title pause flags ",t.player.stream_paused," ",t.outgoing.playing," ",t.outgoing.stream_paused," fade running=",t.fading.is_running())
	assert(t.player.stream_paused and (not t.outgoing.playing or t.outgoing.stream_paused) and not t.fading.is_running())
	var gain: float=t.player.volume_linear
	var pos: float=t.player.get_playback_position()
	await create_timer(0.25).timeout
	assert(is_equal_approx(gain,t.player.volume_linear) and absf(t.player.get_playback_position()-pos)<0.07)
	# Mobile pause and desktop focus flags are independent.
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(t.player.stream_paused)
	scene._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(not t.player.stream_paused and t.player.stream==stream)
	await create_timer(0.15).timeout
	assert(t.player.playing and t.player.get_playback_position()>=pos)
	t.track=1
	t._play()
	await create_timer(0.1).timeout
	assert(t.player.playing and t.outgoing.playing)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(t.player.stream_paused and t.outgoing.stream_paused and not t.fading.is_running())
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(not t.player.stream_paused and not t.outgoing.stream_paused)
	t.reset_view()
	await create_timer(0.4).timeout
	scene._choose(0)
	while scene.switching:
		await process_frame
	assert(scene.screen==2 and not scene.paused and scene._music.playing)
	scene.set_physics_process(false)
	await create_timer(0.15).timeout
	var original: AudioStream=scene._music.stream
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(scene.paused and scene._music.stream_paused and (not scene._music_out.playing or scene._music_out.stream_paused))
	pos=scene._music.get_playback_position()
	await create_timer(0.25).timeout
	assert(absf(scene._music.get_playback_position()-pos)<0.07)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(scene.paused and scene._music.stream_paused and scene._music.stream==original)
	scene.paused=false
	assert(not scene._music.stream_paused and scene._music.stream==original)
	await create_timer(0.15).timeout
	assert(scene._music.get_playback_position()>=pos)
	# Gameplay crossfade freezes both layers and the fade tween.
	scene.game.speed_index=1
	scene._sync_music()
	await create_timer(0.2).timeout
	assert(scene._music.playing and scene._music_out.playing and scene._music_fade.is_running())
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	gain=scene._music.volume_linear
	await create_timer(0.2).timeout
	assert(scene._music.stream_paused and scene._music_out.stream_paused and is_equal_approx(gain,scene._music.volume_linear))
	scene._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(scene.paused and scene._music.stream_paused)
	scene.paused=false
	await create_timer(0.9).timeout
	assert(scene._music.playing and not scene._music_out.playing)
	# Game-over music also halts, without changing the terminal game state.
	scene.game.phase=Rules.Phase.LOST
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not scene.paused and scene._music.stream_paused)
	scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(not scene._music.stream_paused and scene.game.phase==Rules.Phase.LOST)
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	scene._reset_round()
	assert(scene.paused and scene._music.stream_paused)
	scene._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(scene.paused and scene._music.stream_paused)
	scene._stop_music(true)
	t.player.stop()
	t.outgoing.stop()
	stream=null
	original=null
	scene.queue_free()
	await process_frame
	print("PASS background audio: music room, app suspend/focus, crossfades, terminal state, restart, resume from current position")
	quit(0)
