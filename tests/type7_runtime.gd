extends SceneTree
const Main = preload("res://magic_jewelry.tscn")
const Rules = preload("res://core/jewel_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func snapshot(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var directory := OS.get_cmdline_user_args()[-1]
	assert(root.get_texture().get_image().save_png(directory.path_join(name))==OK)

func _run() -> void:
	var scene: Variant=Main.instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	scene.muted=true
	scene.title.muted=true
	scene._choose(0)
	while scene.switching:
		await process_frame
	scene.set_physics_process(false)
	var g: Variant=scene.game
	g.progress=67
	g.active=PackedInt32Array([1,1,1])
	g.drop()
	for j in 102:
		g.step(false)
	assert(g.active==PackedInt32Array([Rules.MAGIC, Rules.MAGIC, Rules.MAGIC]))
	var distinct: Array[Texture2D]=[]
	for palette in 8:
		scene.sky.palette=palette
		for phase in 2:
			scene.clock=8*phase
			var tile: Texture2D=scene._texture(Rules.MAGIC)
			assert(tile != null and tile.get_size()==Vector2(256,256))
			assert(not distinct.has(tile))
			distinct.append(tile)
	scene.sky.palette=0
	scene.clock=0
	g.origin=Vector2i(3,2)
	for col in 6:
		g.cells[12*Rules.WIDTH+col]=1+col
		g.cells[11*Rules.WIDTH+col]=1+(col+2)%6
	scene.queue_redraw()
	if DisplayServer.get_name()!="headless":
		await snapshot("type7-v3-in-game.png")
		scene.clock=8
		scene.queue_redraw()
		await snapshot("type7-v3-in-game-frame2.png")
	g.drop()
	for j in 100:
		g.step(false)
	assert(g.speed_index==1)
	
	# Final loss panel stays static even though the presentation clock still advances.
	g.phase=Rules.Phase.LOST
	g.ticks=182
	g.speed_index=5
	scene.sky.palette=5
	scene.clock=0
	var steady: Texture2D=scene._texture(Rules.MAGIC)
	for tick in 64:
		scene.clock=tick
		assert(scene._texture(Rules.MAGIC)==steady)
	scene.clock=0
	scene.queue_redraw()
	if DisplayServer.get_name()!="headless":
		await snapshot("type7-v3-gameover-a.png")
		scene.clock=8
		scene.queue_redraw()
		await snapshot("type7-v3-gameover-b.png")
	g.phase=Rules.Phase.WON
	scene.clock=0
	steady=scene._texture(Rules.MAGIC)
	scene.clock=8
	assert(scene._texture(Rules.MAGIC)==steady)
	print("PASS Type7 normal animation, all 16 frames; game-over and victory static; natural award, landing and stage advance")
	quit(0)
