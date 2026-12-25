extends SceneTree
const Main=preload("res://magic_jewelry.tscn")
func _initialize() -> void:
	call_deferred("_run")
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
	scene._reset_round()
	var m: Variant=scene.meteor
	scene.game.chain=4
	scene._effect(&"clear")
	assert(m.fireworks.is_empty() and m.flights.size()==5)
	m.on_event(&"stage",5,20)
	assert(m.fireworks.is_empty())
	scene.game.chain=5
	scene._effect(&"clear")
	assert(m.fireworks.size()==7 and m.fireworks_awarded==7 and m.flights.size()==5)
	for i in 7:
		assert(m.fireworks[i]==Vector2i(i,-m.FIREWORK_DELAYS[i]))
		if i>0:
			var gap: int=m.FIREWORK_DELAYS[i]-m.FIREWORK_DELAYS[i-1]
			assert(gap>=14 and gap<=17)
		assert(m._firework_launch_point(i,m._firework_center(i)).y>m._firework_center(i).y)
	scene.game.chain=8
	scene._effect(&"clear")
	assert(m.fireworks.size()==7)
	m.firework_theme=1
	assert(m.firework_themes==[0,0,0,0,0,0,0])
	m.firework_theme=0
	var prior: Vector2i=m.fireworks[0]
	scene.paused=true
	scene._physics_process(1.0/60.0)
	assert(m.fireworks[0]==prior)
	scene.paused=false
	for i in 14:
		m.advance()
	assert(m.fireworks[0].y==14 and m.fireworks[1].y==0 and m.fireworks[2].y<0)
	for i in 136:
		m.advance()
	var visible:=0
	for node: MeshInstance2D in m._burst_nodes:
		if node.visible:
			visible+=1
	assert(visible==7 and m._burst_mesh.get_surface_count()==1)
	for i in 500:
		m.advance()
	assert(m.fireworks.is_empty() and m.flights.is_empty() and m.firework_themes.is_empty())
	for node: MeshInstance2D in m._burst_nodes:
		assert(not node.visible)
	m.on_event(&"land",0,0)
	m.on_event(&"clear",5,3)
	assert(m.fireworks.size()==7)
	m.on_event(&"land",0,0)
	m.on_event(&"clear",5,3)
	assert(m.fireworks.size()==14 and m.firework_themes.size()==14)
	# Verify restart and reset clear both timelines.
	scene._reset_round()
	assert(m.fireworks.is_empty() and m.flights.is_empty() and m.fireworks_awarded==0)
	m.configure_fireworks(Vector2(427,240),Rect2(144,16,96,208),false)
	var used: Array[Vector2]=[]
	for i in 7:
		var point: Vector2=m._firework_center(i)
		assert(not used.has(point) and point.x>0 and point.x<427 and point.y>0 and point.y<240)
		used.append(point)
	print("PASS 4 below threshold, 5+ exactly seven, 14-17 tick stagger, no stage duplicate, pauses, expiry, reset, distinct positions, original meteor")
	quit(0)
