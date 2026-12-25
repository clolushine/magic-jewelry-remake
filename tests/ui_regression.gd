extends SceneTree

const Rules = preload("res://core/jewel_rules.gd")
const Main = preload("res://magic_jewelry.tscn")

func _initialize() -> void:
	call_deferred("_run")

func key(scene: Node, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.echo = echo
	scene._unhandled_input(event)

func joy(scene: Variant, code: JoyButton, pressed: bool, device:=1000) -> void:
	var ev := InputEventJoypadButton.new()
	ev.device=device
	ev.button_index=code
	ev.pressed=pressed
	scene._unhandled_input(ev)

func tap_joy(scene: Variant, code: JoyButton) -> void:
	joy(scene,code,true)
	joy(scene,code,false)

func axis(scene: Variant, code: JoyAxis, value: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.device=1000
	ev.axis=code
	ev.axis_value=value
	scene._unhandled_input(ev)

func touch(scene: Variant, pressed: bool, button:=8) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = pressed
	event.position = scene.position + scene.pad_centers()[button]
	scene._unhandled_input(event)

func _run() -> void:
	var scene: Variant = Main.instantiate()
	root.add_child(scene)
	current_scene = scene
	assert(scene._profile_path().contains("qa"))
	# Real title input route: static help must not play any cursor sound.
	var title: Variant = scene.title
	title.muted=false
	title.fx_gain=100
	title.cursor=4
	key(scene,KEY_ENTER)
	assert(title.page==title.Page.HELP)
	title.click_sound.stop()
	title.click_sound.stream=null
	for direction in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		key(scene,direction)
		assert(title.page==title.Page.HELP and title.cursor==4)
		assert(title.click_sound.stream==null and not title.click_sound.playing)
	key(scene,KEY_ESCAPE)
	assert(title.page==title.Page.HOME and title.click_sound.stream.resource_path.ends_with("contact.wav"))
	key(scene,KEY_UP)
	assert(title.cursor==3 and title.click_sound.stream.resource_path.ends_with("rotate.wav"))
	title.click_sound.stop()
	title.cursor=0
	print("PASS: help directions silent; help return confirmation and home cursor sound preserved")
	scene.muted = true
	scene.title.muted = true
	# Gamepad events traverse the same main input entry as keyboard/touch.
	if DisplayServer.get_name()!="headless":
		await create_timer(2.0).timeout
	print("SYSTEM JOYPADS: ",Input.get_connected_joypads())
	for device in Input.get_connected_joypads():
		print("JOYPAD ",device," ",Input.get_joy_name(device)," mapped=",Input.is_joy_known(device))
	tap_joy(scene,JOY_BUTTON_DPAD_DOWN)
	assert(title.cursor==1)
	axis(scene,JOY_AXIS_LEFT_Y,-0.8)
	assert(title.cursor==0)
	axis(scene,JOY_AXIS_LEFT_Y,-0.45)
	assert(title.cursor==0 and scene._joy_direction().y==-1)
	axis(scene,JOY_AXIS_LEFT_Y,0.2)
	assert(scene._joy_direction()==Vector2i.ZERO)
	joy(scene,JOY_BUTTON_DPAD_RIGHT,true,1001)
	assert(title.cursor==0)
	joy(scene,JOY_BUTTON_DPAD_RIGHT,false,1001)
	tap_joy(scene,JOY_BUTTON_A)
	while scene.switching:
		await process_frame
	assert(scene.screen==2 and not scene.paused)
	var initial_x: int=scene.game.origin.x
	joy(scene,JOY_BUTTON_DPAD_LEFT,true)
	assert(scene.game.origin.x==initial_x-1)
	joy(scene,JOY_BUTTON_DPAD_LEFT,true)
	assert(scene.game.origin.x==initial_x-1)
	for i in 8:
		scene._physics_process(1.0/60.0)
	assert(scene.game.origin.x==initial_x-2)
	joy(scene,JOY_BUTTON_DPAD_LEFT,false)
	assert(scene._joy_direction()==Vector2i.ZERO)
	axis(scene,JOY_AXIS_LEFT_X,0.8)
	assert(scene.game.origin.x==initial_x-1)
	axis(scene,JOY_AXIS_LEFT_X,0.0)
	var initial_y: int=scene.game.origin.y
	joy(scene,JOY_BUTTON_DPAD_DOWN,true)
	scene._physics_process(1.0/60.0)
	assert(scene.game.origin.y>initial_y)
	joy(scene,JOY_BUTTON_DPAD_DOWN,false)
	scene.game.active=PackedInt32Array([1,2,3])
	tap_joy(scene,JOY_BUTTON_A)
	assert(scene.game.active==PackedInt32Array([3,1,2]))
	tap_joy(scene,JOY_BUTTON_B)
	assert(scene.game.active==PackedInt32Array([1,2,3]))
	tap_joy(scene,JOY_BUTTON_START)
	assert(scene.paused and scene._prompt_keys()==PackedStringArray(["joy_resume","joy_menu"]))
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_gamepad_pause_qa.png")
	key(scene,KEY_LEFT)
	assert(scene.paused and scene._prompt_keys()==PackedStringArray(["resume","menu"]))
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_keyboard_pause_qa.png")
	tap_joy(scene,JOY_BUTTON_START)
	assert(not scene.paused and scene._last_gamepad)
	tap_joy(scene,JOY_BUTTON_X)
	assert(scene.game.cells.count(0)<Rules.WIDTH*Rules.HEIGHT)
	var previous_board: PackedInt32Array=scene.game.cells.duplicate()
	tap_joy(scene,JOY_BUTTON_Y)
	assert(scene.switching and scene.gate.visible and scene.game.cells==previous_board)
	assert(scene.gate_material.get_shader_parameter("vertical_retry"))
	await create_timer(0.20).timeout
	assert(scene.switching and scene.game.cells==previous_board)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_retry_cover_qa.png")
		while float(scene.gate_material.get_shader_parameter("phase"))<0.72:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_retry_reveal_qa.png")
	while scene.switching:
		await process_frame
	assert(scene.game.cells.count(0)==Rules.WIDTH*Rules.HEIGHT and not scene.gate.visible)
	# Game-over has controller-specific retry and return labels too.
	scene.game.phase=Rules.Phase.LOST
	scene.game.ticks=182
	scene.queue_redraw()
	assert(scene._prompt_keys()==PackedStringArray(["joy_retry","joy_menu"]))
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_gamepad_over_qa.png")
	tap_joy(scene,JOY_BUTTON_Y)
	assert(scene.switching)
	while scene.switching:
		await process_frame
	assert(scene.game.phase==Rules.Phase.FALLING)
	joy(scene,JOY_BUTTON_DPAD_LEFT,true)
	scene._joy_connection_changed(1000,false)
	assert(scene._joy_direction()==Vector2i.ZERO and scene._joy_device==-1)
	tap_joy(scene,JOY_BUTTON_BACK)
	assert(scene.paused and not scene.switching)
	tap_joy(scene,JOY_BUTTON_BACK)
	assert(scene.switching)
	while scene.switching:
		await process_frame
	assert(scene.screen==0)
	title.cursor=4
	tap_joy(scene,JOY_BUTTON_A)
	assert(title.page==title.Page.HELP)
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_gamepad_help_qa.png")
	tap_joy(scene,JOY_BUTTON_DPAD_UP)
	assert(title.page==title.Page.HELP)
	tap_joy(scene,JOY_BUTTON_B)
	assert(title.page==title.Page.HOME)
	scene._clear_joypad()
	print("PASS: gamepad menu, D-pad/analog, held repeat, drop, rotation, pause/restart/return, duplicate device and disconnect")
	scene._choose(0)
	while scene.switching:
		await process_frame
	assert(scene.screen==2 and not scene.paused)
	key(scene,KEY_ESCAPE)
	assert(scene.screen==2 and scene.paused and not scene.switching)
	var ticks: int = scene.game.ticks
	await physics_frame
	await physics_frame
	assert(scene.game.ticks==ticks)
	key(scene,KEY_ESCAPE,true)
	assert(scene.paused and not scene.switching)
	key(scene,KEY_P)
	assert(not scene.paused)
	key(scene,KEY_ESCAPE)
	key(scene,KEY_ESCAPE)
	assert(scene.switching)
	while scene.switching:
		await process_frame
	assert(scene.screen==0 and not scene.paused)
	scene.title.pad_mode=1
	scene._choose(0)
	while scene.switching:
		await process_frame
	scene._layout()
	assert(scene.using_pad)
	scene.game.cells[0]=1
	touch(scene,true,7)
	assert(scene.switching and scene.gate.visible and scene.game.cells[0]==1 and not scene._last_gamepad)
	while scene.switching:
		await process_frame
	assert(scene.game.cells.count(0)==Rules.WIDTH*Rules.HEIGHT and not scene.gate.visible)
	touch(scene,false,7)
	touch(scene,true)
	assert(scene.screen==2 and scene.paused and not scene.switching)
	touch(scene,false)
	touch(scene,true)
	assert(scene.switching)
	while scene.switching:
		await process_frame
	assert(scene.screen==0)
	scene._choose(1)
	while scene.switching:
		await process_frame
	scene.game.cells[0]=2
	key(scene,KEY_R)
	assert(scene.switching and scene.gate.visible and scene.game.cells[0]==2)
	while scene.switching:
		await process_frame
	assert(scene.game.expedition and scene.game.cells.count(0)==Rules.WIDTH*Rules.HEIGHT)
	scene.game.phase=Rules.Phase.WON
	key(scene,KEY_ESCAPE)
	assert(scene.switching)
	while scene.switching:
		await process_frame
	assert(scene.screen==0)
	# Check actual artwork center, not merely nominal draw coordinates.
	for i in scene.ui.WORDS.size():
		scene.ui.language=i
		var c: Array[Vector2] = scene.title.best_row_centers("00075823")
		var ink: Vector4 = scene.title.BEST_INK[i]
		var glyph_center: float = c[0].y+((ink.y+ink.w)/2.0-35.0)*0.19
		var digits_center: float = c[1].y+1.5*10.5/78.0
		assert(absf(glyph_center-digits_center)<0.001 and absf(digits_center-228.0)<0.001)
	# Verify existing score rollover without changing the original scoring rules.
	var game := Rules.new()
	for n in [9999999,99999999]:
		game.reset(1)
		game.score=n
		game.phase=Rules.Phase.CLEARING
		game.ticks=Rules.CLEAR_TICKS-2
		game.pending_score=1
		game.step(false)
		assert(game.score==(n+1)%Rules.MODULUS)
		assert("%07d" % (game.score%10000000)=="0000000")
		print("SCORE_BOUNDARY ",n," -> ",game.score," visible=0000000")
	print("PASS: two-step keyboard/touch exit, echo/resume, terminal exit, ten locale score alignment, score rollover")
	quit(0)
