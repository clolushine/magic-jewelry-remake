extends SceneTree
const Rules=preload("res://core/jewel_rules.gd")
const Main=preload("res://magic_jewelry.tscn")
var s:Variant

func _initialize()->void:
	call_deferred("_run")

func key(code:Key, down:bool=true, ctrl:bool=false, echo:bool=false)->void:
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=down
	ev.ctrl_pressed=ctrl
	ev.echo=echo
	s._unhandled_input(ev)

func pad(button:JoyButton,down:bool=true)->void:
	var ev:=InputEventJoypadButton.new()
	ev.device=9
	ev.button_index=button
	ev.pressed=down
	s._unhandled_input(ev)

func ready()->void:
	while s.switching:
		await process_frame
	s._backgrounded=false
	s.paused=false

func loss(score:int=123456)->void:
	var g:Variant=s.game
	g.score=score
	g.cleared=3810
	g.stage=54
	g.speed_index=54
	g.progress=30
	g.pending_score=0
	g.cells.fill(0)
	g.cells[3]=4
	g.entrance.fill(0)
	g.entrance[Rules.WIDTH+3]=2
	g._magic_lock=false
	g._finish_lock()
	assert(g.phase==Rules.Phase.LOST)
	for i in 182:
		g.step(false)
	assert(g.ticks==182)
	s._sync_harbor(true)
	s._sync_music()

func assert_progress(expected_score:int=123456)->void:
	var g:Variant=s.game
	assert(g.score==expected_score and g.cleared==3810 and g.stage==54 and g.speed_index==54 and g.progress==30)

func assert_resume(expected_score:int=123456)->void:
	assert_progress(expected_score)
	var g:Variant=s.game
	assert(g.phase==Rules.Phase.FALLING and g.cells.count(0)==g.cells.size() and g.entrance.count(0)==g.entrance.size())
	assert(g.active.size()==3 and g.upcoming.size()==3 and g.pending_score==0 and g.combo==0 and g.chain==0)
	assert(s.screen==s.Screen.PLAY and s.sky.visible and s._continued_run and not s._continue_pending and not s._continue_logo.visible)
	assert(s.sky.palette==54%8 and s._slot==54%16 and s.sky.landmark==s.sky.landmark_for_track(54%16))

func config_best()->int:
	var cfg:=ConfigFile.new()
	assert(cfg.load(s._profile_path())==OK)
	return int(cfg.get_value("records","endless"))

func shot(name:String)->void:
	if DisplayServer.get_name()=="headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var folder:=OS.get_cmdline_user_args()[-1]
	assert(root.get_texture().get_image().save_png(folder.path_join(name+".png"))==OK)

func _run()->void:
	s=Main.instantiate()
	root.add_child(s)
	current_scene=s
	assert(s._profile_path().contains("qa"))
	s.title.music_gain=0
	s.title.fx_gain=0
	s.muted=false
	s.title.muted=false
	s._choose(0)
	await ready()
	s.set_physics_process(false)
	loss()
	assert(s.records[1]==123456)
	key(KEY_CTRL,true,true)
	key(KEY_RIGHT,true,true)
	key(KEY_ENTER,true,true)
	assert(s._continue_pending and s._continue_logo.visible and not s.switching)
	assert(not s._music.playing and not s._music_out.playing and s.paused)
	assert_progress()
	await shot("hidden-logo")
	key(KEY_ENTER,true,true,true)
	key(KEY_ENTER,false,true)
	key(KEY_ENTER,true,true)
	assert(not s.switching and not s._continue_released)
	key(KEY_ENTER,false,true)
	key(KEY_RIGHT,false,true)
	key(KEY_CTRL,false,false)
	assert(s._continue_released)
	key(KEY_ENTER,true)
	assert(s.switching)
	key(KEY_ENTER,false)
	await ready()
	assert_resume()
	await shot("continued-board")
	assert(s.records[1]==123456 and config_best()==123456)
	s.game.score=999999
	s._save_progress()
	assert(s.records[1]==123456 and config_best()==123456)
	# A second loss and secret revival also remains assisted.
	loss(999999)
	s._clear_joypad()
	pad(JOY_BUTTON_BACK)
	assert(not s.switching)
	pad(JOY_BUTTON_DPAD_RIGHT)
	pad(JOY_BUTTON_START)
	assert(s._continue_pending and not s.switching)
	pad(JOY_BUTTON_START) # duplicate pressed event cannot bypass release guard
	pad(JOY_BUTTON_START,false)
	pad(JOY_BUTTON_START)
	assert(not s.switching and not s._continue_released)
	pad(JOY_BUTTON_START,false)
	pad(JOY_BUTTON_DPAD_RIGHT,false)
	pad(JOY_BUTTON_BACK,false)
	assert(s._continue_released)
	pad(JOY_BUTTON_START)
	assert(s.switching)
	pad(JOY_BUTTON_START,false)
	await ready()
	assert_resume(999999)
	assert(config_best()==123456)
	print("PASS keyboard and original pad chord, release guard, five counters, board reset and repeated assisted continue")
	# Normal retry starts fresh, and a later legitimate score is eligible.
	key(KEY_R)
	await ready()
	assert(s.game.score==0 and s.game.stage==0 and not s._continued_run)
	s.game.score=234567
	s._save_progress()
	assert(config_best()==234567)
	loss(234567)
	s._clear_joypad()
	pad(JOY_BUTTON_BACK)
	assert(not s.switching)
	pad(JOY_BUTTON_BACK,false)
	assert(s.switching)
	await ready()
	assert(s.screen==s.Screen.MENU and not s._continue_pending and not s._continued_run)
	# Expedition does not expose the secret, even after a loss.
	s._choose(1)
	await ready()
	loss(345678)
	assert(s.game.expedition and not s.game.continue_after_loss())
	key(KEY_CTRL,true,true)
	key(KEY_RIGHT,true,true)
	key(KEY_ENTER,true,true)
	assert(not s._continue_pending and s.switching)
	key(KEY_ENTER,false,true)
	key(KEY_RIGHT,false,true)
	key(KEY_CTRL,false)
	await ready()
	assert(s.screen==s.Screen.MENU and s.records[0]==345678)
	assert(config_best()==234567)
	print("PASS ordinary retry, normal Back, legitimate records, expedition exclusion")
	s.queue_free()
	await process_frame
	quit(0)
