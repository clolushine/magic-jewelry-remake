extends RefCounted

const Rules = preload("res://core/jewel_rules.gd")

func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Variant = tree.current_scene
	var game: RefCounted = scene.game
	var streak: Node2D = scene.meteor
	scene.muted = true
	scene.screen = 2
	scene.paused = false
	streak.reset()
	var pieces: Array[PackedInt32Array] = [PackedInt32Array([2,3,1])]
	game.reset(17,pieces)
	for x in [1,2]:
		game.cells[(Rules.HEIGHT-1)*Rules.WIDTH+x] = 3
	for x in [4,5]:
		game.cells[(Rules.HEIGHT-1)*Rules.WIDTH+x] = 1
	game.drop()
	assert(game.chain == 1 and streak.ticks == 0)
	for i in Rules.CLEAR_TICKS:
		game.step(false)
	assert(game.chain == 2 and streak.ticks == 300)
	streak.advance()
	streak.on_event(&"clear",2,6)
	assert(streak.ticks == 299 and streak.flights.size() == 1)
	scene.paused = true
	scene._physics_process(0.016)
	assert(streak.ticks == 299)
	scene.paused = false
	for i in 96:
		streak.advance()
	assert(streak.ticks == 203 and not streak.flights.is_empty())
	for i in 204:
		streak.advance()
	assert(streak.ticks == 0)
	for count in [5,6]:
		game.reset(17,pieces)
		for x in range(count):
			if x != 3:
				game.cells[(Rules.HEIGHT-1)*Rules.WIDTH+x] = 1
		game.drop()
		assert(game.marked.size() == count)
		assert(streak.ticks == (300 if count == 6 else 0))
	streak.reset()
	streak.on_event(&"stage",1,6)
	assert(streak.ticks == 300)
	streak.on_event(&"clear",3,3)
	assert(streak.flights.size() == 3 and streak.flights[2].y == 396)
	streak.on_event(&"clear",4,12)
	streak.on_event(&"clear",5,15)
	assert(streak.flights.size() == 5)
	for count in [5,6,8,9,11,12,15]:
		streak.reset()
		streak.on_event(&"land",0,0)
		streak.on_event(&"clear",1,count)
		var expected := 5 if count >= 12 else (3 if count >= 9 else (1 if count >= 6 else 0))
		assert(streak.flights.size() == expected)
	streak.on_event(&"land",0,0)
	streak.on_event(&"stage",2,3)
	assert(streak.awarded == 1 and streak.flights.size() == 6)
	for i in 480:
		streak.advance()
	assert(streak.ticks == 0 and streak.flights.is_empty())
	streak.reset()
	streak.on_event(&"clear",4,3)
	assert(streak.flights.size() == 5)
	ctx.log("PASS: 1/3/5, tier upgrades, pause, expiry, boundaries, next landing")
