extends RefCounted

const Rules = preload("res://core/jewel_rules.gd")


func _put(game: RefCounted, x: int, y: int, value: int) -> void:
	game.cells[y * Rules.WIDTH + x] = value


func _key(code: Key, pressed: bool = true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.shift_pressed = code == KEY_Z
	event.pressed = pressed
	Input.parse_input_event(event)


func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene := tree.current_scene
	assert(scene.get("screen") == 0, "Starts in title menu")
	_key(KEY_ENTER)
	_key(KEY_ENTER, false)
	await ctx.frame(0)
	while scene.get("switching"):
		await tree.process_frame
	assert(scene.get("screen") == 2, "Classic starts")
	var game: RefCounted = scene.get("game")
	assert(not game.expedition, "Classic selected")
	assert(scene.get("muted") != scene.get("_music").playing, "Music follows mute in play")
	var sequence: Array[PackedInt32Array] = [
		PackedInt32Array([2, 3, 1]), PackedInt32Array([1, 4, 5])
	]
	game.reset(17, sequence)
	_key(KEY_LEFT)
	_key(KEY_LEFT, false)
	await ctx.frame(0)
	assert(game.origin.x == 2, "Left input")
	_key(KEY_X)
	_key(KEY_X, false)
	await ctx.frame(0)
	assert(game.active == PackedInt32Array([1, 2, 3]), "Cycle input")
	_key(KEY_Z)
	_key(KEY_Z, false)
	await ctx.frame(0)
	assert(game.active == sequence[0], "Reverse cycle input")
	_key(KEY_P)
	_key(KEY_P, false)
	await ctx.frame(0)
	assert(scene.get("paused"), "Pause input")
	scene.set("paused", false)

	game.reset(17, sequence)
	for i in range(Rules.FALL_TICKS):
		game.step(false)
	assert(game.origin.y == -1, "Gravity interval")
	for i in range(3):
		game.step(true)
	assert(game.origin.y == 0, "Soft drop interval")
	while game.move(Vector2i.LEFT):
		pass
	assert(game.origin.x == 0 and not game.move(Vector2i.LEFT), "Wall boundary")

	game.reset(17, sequence)
	_put(game, 1, 12, 3)
	_put(game, 2, 12, 3)
	_put(game, 4, 12, 1)
	_put(game, 5, 12, 1)
	_key(KEY_SPACE)
	_key(KEY_SPACE, false)
	await ctx.frame(0)
	assert(game.chain == 1 and game.marked.size() == 3 and game.pending_score == 300, "First clear")
	assert(scene.get("last_cue") == &"clear", "Clear sound cue")
	for i in range(Rules.CLEAR_TICKS - game.ticks):
		game.step(false)
	assert(game.chain == 2 and game.marked.size() == 3 and game.score == 300 and game.pending_score == 600, "Gravity then second clear")
	scene.queue_redraw()
	await ctx.capture("two-round-chain", 768)

	var fixture := Rules.new()
	var triples: Array[PackedInt32Array] = [PackedInt32Array([1, 1, 1])]
	fixture.reset(17, triples)
	_put(fixture, 1, 12, 1)
	_put(fixture, 2, 12, 1)
	fixture.drop()
	assert(fixture.marked.size() == 5 and fixture.pending_score == 800, "Cross marks each tile once")

	for direction in [-1, 1]:
		fixture.reset(17, sequence)
		_put(fixture, 3 + direction, 11, 1)
		_put(fixture, 3 + direction, 12, 5)
		_put(fixture, 3 + 2*direction, 10, 1)
		_put(fixture, 3 + 2*direction, 11, 4)
		_put(fixture, 3 + 2*direction, 12, 5)
		fixture.drop()
		assert(fixture.marked.size() == 3 and fixture.pending_score == 300, "Diagonal match")

	fixture.reset(17, sequence)
	for y in range(1,13):
		_put(fixture,3,y,y%4+1)
	fixture.drop()
	assert(fixture.phase == Rules.Phase.LOST, "Blocked spawn")
	for i in range(Rules.CLEAR_TICKS-game.ticks):
		game.step(false)
	assert(game.score==900)
	_key(KEY_R)
	_key(KEY_R, false)
	await ctx.frame(0)
	assert(game.score == 0 and game.phase == Rules.Phase.FALLING, "Restart input")
	for campaign in [true,false]:
		fixture.reset(17,triples,campaign)
		fixture.progress = 69
		fixture.speed_index = 4
		fixture.drop()
		for i in Rules.CLEAR_TICKS+Rules.REWARD_TICKS:
			fixture.step(false)
		assert(fixture.stage==1 and fixture.active[0]==7)
		fixture.drop()
		for i in Rules.CLEAR_TICKS:
			fixture.step(false)
		assert(fixture.fall_interval()==25)
		assert(fixture.phase==(Rules.Phase.WON if campaign else Rules.Phase.FALLING))
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE, false)
	await ctx.frame(0)
	assert(scene.get("screen")==2 and scene.get("paused") and not scene.get("switching"), "First Esc pauses")
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE, false)
	await ctx.frame(0)
	while scene.get("switching"):
		await tree.process_frame
	assert(scene.get("screen") == 0, "Return to title")
	_key(KEY_M)
	_key(KEY_M, false)
	await ctx.frame(0)
	assert(not scene.get("_music").playing, "Silent title")
	var persisted := ConfigFile.new()
	assert(persisted.load(scene.call("_profile_path")) == OK, "Save written")
	assert(persisted.get_value("audio", "muted") == scene.get("muted"), "Mute persisted")
	assert(int(persisted.get_value("records", "endless", 0)) >= 900, "Record persisted")
	_key(KEY_M)
	_key(KEY_M, false)
	await ctx.frame(0)
	ctx.log("PASS: menu, expedition win, endless, difficulty, audio routing and persistence")
	ctx.log("PASS: keyboard, gravity, soft drop, wall, both diagonals, cross, chain, score, loss and restart")
