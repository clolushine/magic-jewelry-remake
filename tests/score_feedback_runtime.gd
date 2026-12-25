extends SceneTree

const Rules = preload("res://core/jewel_rules.gd")

func _initialize() -> void:
	call_deferred("_run")

func _frame(scene: Variant, name: String) -> void:
	scene.queue_redraw()
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://prism_score_"+name+".png")

func _step(scene: Variant, count: int) -> void:
	for i in count:
		scene._physics_process(1.0/60.0)

func _fixture(scene: Variant) -> void:
	scene._reset_round()
	var pieces: Array[PackedInt32Array]=[PackedInt32Array([2,3,1]),PackedInt32Array([1,4,5])]
	scene.game.reset(17,pieces)
	for x in [1,2]:
		scene.game.cells[12*Rules.WIDTH+x]=3
	for x in [4,5]:
		scene.game.cells[12*Rules.WIDTH+x]=1
	scene.game.drop()
	assert(scene.game.pending_score==300 and scene.game.chain==1 and scene.game.score==0)

func _run() -> void:
	var scene: Variant=preload("res://magic_jewelry.tscn").instantiate()
	root.add_child(scene)
	current_scene=scene
	assert(scene._profile_path().contains("qa"))
	scene.muted=true
	scene.title.muted=true
	scene._choose(0)
	while scene.switching:
		await process_frame
	scene.set_physics_process(false)
	_fixture(scene)
	var start: Vector2=scene._score_lift_target(scene._score_origin())
	var dest: Vector2=scene._score_destination()
	assert(scene._score_path(start,dest,0.0).is_equal_approx(start))
	assert(scene._score_path(start,dest,1.0).is_equal_approx(dest))
	_step(scene,16)
	await _frame(scene,"pop")
	assert(scene.game.score==0 and scene.game.pending_score==300)
	var before: int=scene.game.ticks
	scene.paused=true
	_step(scene,10)
	assert(scene.game.ticks==before and scene.game.score==0)
	scene.paused=false
	_step(scene,42)
	await _frame(scene,"flight")
	assert(scene.game.score==0 and scene.game.pending_score==300)
	_step(scene,26)
	assert(scene.game.ticks==84 and scene.game.score==0 and scene.game.pending_score==300)
	await _frame(scene,"approach")
	_step(scene,1)
	assert(scene.game.ticks==85 and scene.game.score==300 and scene.game.pending_score==0 and scene._score_impact_ticks==20)
	_step(scene,5)
	assert(scene.game.chain==2 and scene.game.pending_score==600 and scene.game.score==300)
	await _frame(scene,"impact")
	_step(scene,12)
	await _frame(scene,"chain_pop")
	assert(scene.game.score==300 and scene.game.pending_score==600)
	_step(scene,40)
	await _frame(scene,"chain_flight")
	_step(scene,28)
	assert(scene.game.score==300 and scene.game.ticks==84)
	_step(scene,1)
	assert(scene.game.score==900 and scene.game.pending_score==0 and scene._score_impact_ticks==20)
	_step(scene,5)
	await _frame(scene,"chain_impact")
	assert(scene._haptic_profile(&"land",9,9,true)==Vector3.ZERO)
	assert(scene._haptic_profile(&"shift",9,9,true)==Vector3.ZERO)
	assert(scene._haptic_profile(&"pulse",9,9,true)==Vector3.ZERO)
	assert(scene._haptic_profile(&"clear",1,0,false)==Vector3.ZERO)
	var chain2: Vector3=scene._haptic_profile(&"clear",2,0,false)
	var chain4: Vector3=scene._haptic_profile(&"clear",4,0,false)
	assert(chain2.z>0 and chain4.x>chain2.x and chain4.y>chain2.y)
	assert(scene._haptic_profile(&"clear",1,2,false).z>0)
	assert(scene._haptic_profile(&"clear",1,0,true).z>0)
	assert(scene._haptic_profile(&"stage",1,0,true).z>0)
	assert(scene._haptic_profile(&"clear",99,99,true).z<=0.24)
	# Portrait layout uses exactly the first horizontal score field.
	if DisplayServer.get_name()!="headless":
		scene.mobile_layout=true
		scene.title.pad_mode=1
		root.size=Vector2i(540,1080)
		await create_timer(0.2).timeout
		scene._layout()
		assert(scene._portrait_play())
		_fixture(scene)
		assert(scene._score_destination().x<scene._portrait_width/3.0)
		_step(scene,16)
		await _frame(scene,"portrait_pop")
		_step(scene,42)
		await _frame(scene,"portrait_flight")
		_step(scene,27)
		assert(scene.game.score==300 and scene._score_impact_ticks==20)
		_step(scene,4)
		await _frame(scene,"portrait_impact")
	scene._reset_round()
	assert(scene._score_impact_ticks==0)
	print("PASS score flight 300 + 600 = 900, unchanged credit tick, pause/restart, desktop/portrait endpoints, selective haptic profiles")
	quit(0)
