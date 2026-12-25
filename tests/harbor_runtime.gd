extends RefCounted

func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var scene: Variant = tree.current_scene
	var game: Variant = scene.game
	scene.muted = true
	scene.screen = 2
	scene.paused = false
	scene.meteor.reset()
	var pieces: Array[PackedInt32Array] = [PackedInt32Array([2,3,1]),PackedInt32Array([4,5,6])]
	game.reset(17,pieces,false)
	assert(game.cells.size()==78 and game.origin==Vector2i(3,-2))
	assert(game.landing_row()==10)
	while game.move(Vector2i.RIGHT):
		pass
	assert(game.origin.x==5 and not game.move(Vector2i.RIGHT))
	game.drop()
	assert(game.cells[77]==1)
	game.reset(17,pieces,false)
	while game.move(Vector2i.LEFT):
		pass
	assert(game.origin.x==0 and not game.move(Vector2i.LEFT))
	var blocked := preload("res://core/jewel_rules.gd").new()
	blocked.reset(17,pieces)
	for y in range(1,13):
		blocked.cells[y*6+3] = y%4+1
	blocked.drop()
	assert(blocked.phase==blocked.Phase.LOST)
	game.reset(17,pieces,false)
	for i in 16:
		game.speed_index = i
		scene._sync_music()
		assert(scene._slot==i and scene._music.stream.loop)
		scene._sync_harbor()
		assert(scene.sky.palette == i%8 and scene.sky.labels.visible)
		assert(scene.FLASH[i%8].get_width() == 256)
		await ctx.frame(0)
	for tex in scene.GEMS:
		assert(tex.get_width()==256)
	game.reset(17,pieces,true)
	scene._sync_music()
	game.progress = 69
	game.cells[73] = 3
	game.cells[74] = 3
	game.cells[76] = 1
	game.cells[77] = 1
	game.drop()
	scene._sync_harbor()
	assert(scene.sky.palette==0 and game.marked.size()==3)
	scene.paused = true
	await ctx.frame(0)
	await ctx.capture("stage",512)
	scene.paused = false
	for i in range(game.CLEAR_TICKS-game.ticks):
		game.step(false)
	assert(game.chain == 2 and scene.meteor.awarded==1)
	scene.paused = true
	scene.queue_redraw()
	await ctx.frame(0)
	var a: Image = await ctx.frame(0)
	var board := Rect2i(208,36,440,888)
	for i in 100:
		scene.meteor.advance()
		if i%5==0:
			var b: Image = await ctx.frame(0)
			assert(a.get_region(board).get_data()==b.get_region(board).get_data())
	for i in range(game.CLEAR_TICKS+game.REWARD_TICKS):
		game.step(false)
	assert(game.active[0]==7 and game.stage==1 and game.speed_index==0)
	game.drop()
	for i in 500:
		if game.phase==game.Phase.FALLING:
			break
		game.step(false)
	scene._sync_harbor()
	assert(scene.sky.palette==1 and scene._slot==1)
	scene.screen = 0
	scene.paused = false
	scene._sync_harbor()
	assert(not scene.sky.labels.visible)
	ctx.log("PASS HD: six gems, eight palettes, clear, stage, chain, paused board, menu")
