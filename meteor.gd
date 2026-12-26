extends Node2D

const TRAVEL := 96
const AFTERGLOW := 204
const DURATION := TRAVEL + AFTERGLOW
const DELAYS := [0, 39, 96, 128, 180]
const STARTS := [Vector2(260,-5), Vector2(262,66), Vector2(181,-6), Vector2(262,25), Vector2(208,-6)]
const METEOR_ANGLES := [39.0,33.0,43.0,35.0,44.0]
const SIZES := [0.72, 0.48, 0.61, 0.54, 0.76]
var ticks := 0
var awarded := 0
var harbor := false
var flights: Array[Vector2i] = []
var flight_themes: Array[int] = []
var portrait_next_panel := Rect2()
var portrait_field_scale := 1.0
# Fireworks are a separate visual timeline; no score or gameplay changes.
const FIREWORK_DELAYS := [0, 14, 29, 45, 62, 78, 94]
const FIREWORK_COUNT := 7
const FIREWORK_OVERLAP := FIREWORK_COUNT*2
const FIREWORK_ASCENT := 56
const FIREWORK_BURST := 138
const FIREWORK_COLORS := [Color("ffcb62"), Color("73e6ff"), Color("ff79ba"), Color("a7f49b"), Color("d5a0ff"), Color("ff9668"), Color("9fb9ff")]
var fireworks: Array[Vector2i] = []
# Snapshot each launch's landmark; an in-flight firework must not jump when
# the music changes during a stage crossfade.
var firework_themes: Array[int] = []
var firework_theme := 0
var firework_world_offset := Vector2.ZERO
var firework_world_scale := 1.0
var china_horizon: Image
var china_wide_horizon: Image
var china_portrait_rect:=Rect2()
var paris_portrait_rect:=Rect2()
var fireworks_awarded := 0
var firework_canvas := Vector2(256,240)
var firework_board := Rect2(59,16,96,208)
var firework_portrait := false
# Only the narrow mobile view needs fewer launches; desktop keeps seven/five.
var compact_effects := OS.has_feature("mobile")

func _compact_portrait() -> bool:
	return compact_effects and firework_portrait

# The original 92 sparks per bloom use one indexed GPU mesh per active
# explosion. Particle parameters are seeded once, never triangulated per tick.
const BURST_PARTICLES := 92
const MOBILE_BLOOM := preload("res://assets/generated/harbor/mobile-firework-atlas.png")
const MOBILE_STREAK := preload("res://assets/generated/harbor/mobile-streak.png")
var mobile_sprite_effects := OS.has_feature("mobile")
const BURST_SHADER := preload("res://firework_burst.gdshader")
var _burst_nodes: Array[MeshInstance2D] = []
var _burst_mesh: ArrayMesh
var _burst_data: ImageTexture
var _burst_warmed := false
var _burst_warming := false

func _ready() -> void:
	if not mobile_sprite_effects:
		_build_burst_batch()

func _build_burst_batch() -> void:
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
	for i in BURST_PARTICLES:
		# Three tapered trail quads, analytic head disc, and optional falling spark.
		for shape in (5 if i%5==0 else 4):
			var base := points.size()
			for corner in 4:
				# Conservative local bounds for canvas culling. Shader sets precise vertices.
				points.append(corners[corner]*80.0)
				uv.append(Vector2(i,shape*4+corner))
			indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
	var surface: Array=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=points
	surface[Mesh.ARRAY_TEX_UV]=uv
	surface[Mesh.ARRAY_INDEX]=indices
	_burst_mesh=ArrayMesh.new()
	_burst_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	# Preserve the original CPU-generated seed and all physical/color parameters.
	var params := Image.create(BURST_PARTICLES,FIREWORK_COUNT*3,false,Image.FORMAT_RGBAF)
	for lane in FIREWORK_COUNT:
		for i in BURST_PARTICLES:
			var k := float(i)+float(lane)*113.0
			var z := 2.0*_random01(k+1.2)-1.0
			var angle := float(i)*2.399963+lane*0.63+(_random01(k+5.6)-0.5)*0.33
			var dir := Vector2.from_angle(angle)
			var radius := sqrt(maxf(0.0,1.0-z*z))*lerpf(0.72,1.16,_random01(k+3.4))*(0.55 if i>=72 else 1.0)
			var life := lerpf(0.56,1.0,_random01(k+8.3))
			var gravity := lerpf(9.0,17.5,_random01(k+33.4))
			var trail := lerpf(0.15,0.27,_random01(k+20.3))
			var tint := lerpf(0.05,0.32,_random01(k+11.0))
			params.set_pixel(i,lane*3,Color(dir.x,dir.y,radius,life))
			params.set_pixel(i,lane*3+1,Color(gravity,trail,tint,k*0.84))
			params.set_pixel(i,lane*3+2,Color(sin(k)*0.8,0,0,1))
	_burst_data=ImageTexture.create_from_image(params)
	# Two consecutive seven-burst chains may overlap without dropping sparks.
	for index in FIREWORK_OVERLAP:
		var node := MeshInstance2D.new()
		node.name="FireworkBatch%d"%index
		node.mesh=_burst_mesh
		var mat := ShaderMaterial.new()
		mat.shader=BURST_SHADER
		mat.set_shader_parameter("particle_data",_burst_data)
		node.material=mat
		node.hide()
		add_child(node)
		_burst_nodes.append(node)

# Compile the shader during the fully covered first scene transition, never
# on the first scored five-chain. The warmup mesh writes zero alpha.
func warm_burst_shader() -> void:
	if _burst_warmed or _burst_nodes.is_empty() or DisplayServer.get_name()=="headless":
		return
	_burst_warming=true
	var node:=_burst_nodes[0]
	var mat:=node.material as ShaderMaterial
	node.position=(firework_canvas*0.5-position)/scale.x
	node.scale=Vector2.ONE/scale.x
	mat.set_shader_parameter("warmup",true)
	mat.set_shader_parameter("burst_age",0.25)
	node.show()
	if get_viewport() is SubViewport:
		(get_viewport() as SubViewport).render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	node.hide()
	mat.set_shader_parameter("warmup",false)
	mat.set_shader_parameter("burst_age",-1.0)
	_burst_warming=false
	_burst_warmed=true
	_sync_burst_batches()

func _sync_burst_batches() -> void:
	if _burst_nodes.is_empty() or _burst_warming:
		return
	var slot:=0
	for index in fireworks.size():
		var f:=fireworks[index]
		if f.y<FIREWORK_ASCENT:
			continue
		var lane:=f.x
		var node:=_burst_nodes[slot]
		var extent:=clampf(firework_canvas.x/12.0,19.0,35.0)*float([1.0,0.92,0.78,0.89,0.69,0.79,0.72][lane])
		if _compact_portrait():
			extent*=0.55
		elif firework_portrait:
			extent*=0.66
		elif firework_canvas.x<=300.0:
			extent*=0.76
		# Same canvas-space transform as the original rocket/flash drawing.
		node.position=(_firework_center(lane,firework_themes[index])-position)/scale.x
		node.scale=Vector2.ONE/scale.x
		var mat:=node.material as ShaderMaterial
		mat.set_shader_parameter("lane_index",lane)
		mat.set_shader_parameter("burst_extent",extent)
		mat.set_shader_parameter("burst_age",float(f.y-FIREWORK_ASCENT)/FIREWORK_BURST)
		mat.set_shader_parameter("burst_color",FIREWORK_COLORS[lane])
		node.show()
		slot+=1
	for j in range(slot,_burst_nodes.size()):
		_burst_nodes[j].hide()

func configure_fireworks(canvas: Vector2, board: Rect2, portrait: bool, next_panel: Rect2=Rect2(), field_scale: float=1.0) -> void:
	firework_canvas=canvas
	firework_board=board
	firework_portrait=portrait
	portrait_next_panel=next_panel
	portrait_field_scale=field_scale
	_sync_burst_batches()
	queue_redraw()

# Side, fractional x inside that side, fractional canvas y. Seven distinct
# lanes for each real skyline, with room around the board/HUD. The China
# lower-right burst stays left of the watchtower; Paris's stays in open sky
# between the HUD and Eiffel Tower. Any remaining crossing is occluded by art.
const WIDE_FIREWORK_CENTERS := [
	[Vector3(0,0.38,0.38),Vector3(1,0.79,0.15),Vector3(1,0.42,0.58),Vector3(0,0.67,0.69),Vector3(0,0.49,0.13),Vector3(1,0.91,0.36),Vector3(0,0.16,0.54)],
	[Vector3(0,0.37,0.36),Vector3(1,0.83,0.14),Vector3(1,0.27,0.46),Vector3(0,0.47,0.54),Vector3(0,0.53,0.13),Vector3(1,0.92,0.28),Vector3(0,0.15,0.48)],
	[Vector3(0,0.38,0.37),Vector3(1,0.68,0.16),Vector3(1,0.25,0.56),Vector3(0,0.62,0.62),Vector3(0,0.49,0.13),Vector3(1,0.94,0.31),Vector3(0,0.16,0.51)]
]
const NARROW_FIREWORK_CENTERS := [
	Vector3(0,0.55,0.59),Vector3(1,0.13,0.13),Vector3(0,0.84,0.23),Vector3(1,0.18,0.46),Vector3(0,0.80,0.09),Vector3(1,0.24,0.30),Vector3(0,0.25,0.65)
]

func _firework_center(lane: int, theme: int=-1) -> Vector2:
	if theme<0:
		theme=firework_theme
	var w := firework_canvas.x
	var h := firework_canvas.y
	var left := firework_board.position.x-7.0
	var right := firework_board.end.x+7.0
	if _compact_portrait():
		# Open corridor left of the next-piece panel, then below it.
		var cx := lerpf(right,w,float([0.18,0.31,0.72][lane%3]))
		var cy := h*float([0.41,0.505,0.577][lane%3])
		return Vector2(cx,cy)
	if firework_portrait:
		var x := lerpf(right,w,float([0.17,0.31,0.13,0.37,0.10,0.25,0.43][lane]))
		return Vector2(x, h*float([0.39,0.44,0.50,0.48,0.365,0.52,0.46][lane]))
	var p:Vector3=WIDE_FIREWORK_CENTERS[clampi(theme,0,2)][lane] if w>300.0 else NARROW_FIREWORK_CENTERS[lane]
	# Narrow Chinese/Paris art uses the same unclipped side lanes but higher
	# launch targets than the lower harbor skyline.
	if w<=300.0 and theme==1 and p.z>0.64:
		p.z-=0.025
	return Vector2(left*p.y if p.x<0.5 else lerpf(right,w,p.y),h*p.z)


func _award_fireworks(chain: int) -> void:
	var target := 3 if _compact_portrait() else FIREWORK_COUNT
	if chain<5 or target<=fireworks_awarded:
		return
	for lane in range(fireworks_awarded,target):
		fireworks.append(Vector2i(lane,-(FIREWORK_DELAYS[lane]*2 if _compact_portrait() else FIREWORK_DELAYS[lane])))
		firework_themes.append(firework_theme)
	# Limit overlap if the next lock also produces a very long chain.
	while fireworks.size()>(6 if _compact_portrait() else FIREWORK_OVERLAP):
		fireworks.pop_front()
		firework_themes.pop_front()
	fireworks_awarded=target
	queue_redraw()

func _random01(n: float) -> float:
	return fposmod(sin(n*12.9898+78.233)*43758.5453,1.0)

func _firework_launch_point(lane: int, center: Vector2, theme: int=-1) -> Vector2:
	if theme<0:
		theme=firework_theme
	var dx := [-9.0,13.0,7.0,-12.0,6.0,-6.0,8.0]
	var start_x := clampf(center.x+float(dx[lane]),6.0,firework_canvas.x-6.0)
	var horizon := position.y+212.0*scale.y
	if theme!=0:
		# Match the shader's panoramic/portrait transform and existing skyline.
		var wide:=not firework_portrait and firework_canvas.x>=300.0
		var width:=1672.0/941.0*240.0 if wide else (1295.0/1215.0*240.0 if theme==1 else 1312.0/1199.0*240.0)
		var china_crop:=theme==1 and firework_portrait and china_portrait_rect.size.x>0.0
		var ux:=start_x/firework_canvas.x if wide else (absf((start_x-firework_world_offset.x)/firework_world_scale)-128.0)/width+0.5
		if china_crop:
			ux=(start_x-china_portrait_rect.position.x)/china_portrait_rect.size.x
		var level:=0.83 if wide else 0.87 # Paris shoreline behind buildings.
		if theme==1:
			var profile:=china_wide_horizon if wide else china_horizon
			if profile!=null:
				var pixel:=profile.get_pixel(clampi(int(ux*profile.get_width()),0,profile.get_width()-1),0)
				level=(roundf(pixel.r*255.0)*256.0+roundf(pixel.g*255.0))/65535.0
			else:
				level=0.62
		if wide:
			var art_height:=240.0*firework_canvas.x/width
			horizon=firework_canvas.y-art_height+art_height*level+5.0
		elif china_crop:
			horizon=china_portrait_rect.position.y+china_portrait_rect.size.y*level+5.0
		elif theme==2 and firework_portrait and paris_portrait_rect.size.y>0.0:
			horizon=paris_portrait_rect.position.y+paris_portrait_rect.size.y*level+5.0
		else:
			var rise:=minf(76.0,firework_canvas.y*0.15) if firework_portrait else 0.0
			horizon=firework_world_offset.y+240.0*level*firework_world_scale-rise+5.0
	return Vector2(start_x,clampf(horizon,minf(center.y+24.0,firework_canvas.y-3.0),firework_canvas.y-3.0))

func _rocket_point(start: Vector2, center: Vector2, t: float, lane: int) -> Vector2:
	var u := 1.0-pow(1.0-clampf(t,0.0,1.0),1.38)
	return start.lerp(center,u)+Vector2(sin(u*PI)*(2.0 if lane%2==0 else -3.0),0)

func _draw_rocket(lane: int, center: Vector2, t: float, color: Color, theme: int) -> void:
	var start := _firework_launch_point(lane,center,theme)
	var head := _rocket_point(start,center,t,lane)
	var back := head
	# Tapered translucent golden launch trail, with only a few tiny falling sparks.
	for i in range(1,15):
		var lag := 0.018*float(i)
		var u := maxf(0.0,t-lag)
		var next := _rocket_point(start,center,u,lane)
		var fade := pow(1.0-float(i)/15.0,1.55)
		if back.distance_to(next)>0.01:
			draw_line(back,next,Color(Color("ffd59b"),fade*0.44),0.29+0.21*fade,true)
		if i%3==0 and t>lag:
			var j := _random01(float(i)*17.0+lane*23.0)
			var drift := Vector2((j-0.5)*2.7,float(i)*0.15)
			draw_circle(next+drift,0.24,Color("ffd4a0",fade*0.34),true,-1,true)
		back=next
	draw_circle(head,0.38,Color("fff0c9",0.95),true,-1,true)
	draw_circle(head,0.90,Color(color,0.13),true,-1,true)

func _draw_burst_flash(center: Vector2, age: float, color: Color) -> void:
	if age<0.12:
		var flash := 1.0-age/0.12
		draw_circle(center,2.1*flash,Color(color,0.15*flash),true,-1,true)
		draw_circle(center,0.75*flash,Color("fff5da",0.9*flash),true,-1,true)


func _draw_fireworks() -> void:
	draw_set_transform(-position/scale.x,0.0,Vector2.ONE/scale.x)
	for index in fireworks.size():
		var f:=fireworks[index]
		if f.y<0:
			continue
		var lane := f.x
		var theme:=firework_themes[index]
		var center := _firework_center(lane,theme)
		var color: Color = FIREWORK_COLORS[lane]
		if f.y<FIREWORK_ASCENT:
			_draw_rocket(lane,center,float(f.y)/FIREWORK_ASCENT,color,theme)
		else:
			_draw_burst_flash(center,float(f.y-FIREWORK_ASCENT)/FIREWORK_BURST,color)
	draw_set_transform(Vector2.ZERO)


func reset() -> void:
	ticks = 0
	awarded = 0
	flights.clear()
	flight_themes.clear()
	fireworks.clear()
	firework_themes.clear()
	fireworks_awarded=0
	_sync_burst_batches()
	queue_redraw()

func on_event(cue: StringName, chain: int, count: int) -> void:
	if cue == &"land":
		awarded = 0
		fireworks_awarded=0
	elif cue in [&"clear", &"stage"]:
		if cue == &"clear":
			_award_fireworks(chain)
		var target := 0
		if chain >= 4 or count >= 12:
			target = 5
		elif chain >= 3 or count >= 9:
			target = 3
		elif chain >= 2 or count >= 6:
			target = 1
		if _compact_portrait():
			target=mini(target,2)
		if target > awarded:
			_schedule(awarded, target)
			awarded = target

func launch(amount: int = 5) -> void:
	_schedule(0, clampi(amount, 0, 2 if _compact_portrait() else 5))

func _schedule(first: int, limit: int) -> void:
	for lane in range(first, limit):
		var remaining: int = DURATION + DELAYS[lane] - (0 if first == 0 else DELAYS[first-1])
		flights.append(Vector2i(lane,remaining))
		flight_themes.append(firework_theme)
		ticks = maxi(ticks,remaining)
	queue_redraw()

func advance() -> void:
	if ticks == 0 and fireworks.is_empty():
		return
	for i in range(fireworks.size()-1,-1,-1):
		fireworks[i].y+=1
		if fireworks[i].y>=FIREWORK_ASCENT+FIREWORK_BURST:
			fireworks.remove_at(i)
			firework_themes.remove_at(i)
	ticks = maxi(0,ticks-1)
	for i in range(flights.size()-1,-1,-1):
		flights[i].y -= 1
		if flights[i].y <= 0:
			flights.remove_at(i)
			if i<flight_themes.size():
				flight_themes.remove_at(i)
	_sync_burst_batches()
	queue_redraw()

# One shared trajectory for both the vector and low-cost mobile sprite
# renderers. Angles are measured down from the leftward horizontal.
func _meteor_path(lane: int, theme: int=-1) -> PackedVector2Array:
	if theme<0:
		theme=firework_theme
	var start:Vector2=STARTS[lane]
	var angle:=float(METEOR_ANGLES[lane])
	if not firework_portrait:
		var end:=Vector2(-8.0,start.y+(start.x+8.0)*tan(deg_to_rad(angle)))
		return PackedVector2Array([start,end])
	var w:=firework_canvas.x
	var h:=firework_canvas.y
	var right:=firework_board.end.x+7.0*portrait_field_scale
	var preview:=portrait_next_panel
	if preview.size.x<=0.0:
		preview=Rect2(w-50.0,h*0.34,45.0,h*0.16)
	var slope:=tan(deg_to_rad(angle))
	var entry_x:=w+9.0
	# The upper route emerges in the open corridor just left of the next
	# piece panel. The second route runs below it; Paris's foreground tower
	# would obscure that lower route, so use a second upper crossing there.
	var at_x:=maxf(right+6.0,preview.position.x-3.0)
	var at_y:=preview.position.y+preview.size.y*(0.30 if lane%2==0 else 0.70)
	var entry_y:=at_y-(entry_x-at_x)*slope
	if lane%2==1 and theme!=2:
		entry_y=preview.end.y+4.0
	entry_y=clampf(entry_y,8.0,h-70.0)
	var end_x:=right-_portrait_meteor_span()-12.0
	var a:=Vector2(entry_x,entry_y)
	var b:=Vector2(end_x,entry_y+(entry_x-end_x)*slope)
	# Convert stable screen-space path to the uniformly scaled world node.
	return PackedVector2Array([(a-position)/scale.x,(b-position)/scale.x])

func _portrait_meteor_span() -> float:
	var right:=firework_board.end.x+7.0*portrait_field_scale
	return clampf((firework_canvas.x-right)*0.40,28.0,39.0)

func _flight_theme(index: int) -> int:
	return flight_themes[index] if index<flight_themes.size() else firework_theme


func _mobile_streak(head:Vector2, direction:Vector2, length_px:float, width_px:float, tint:Color) -> void:
	draw_set_transform(head,direction.angle())
	draw_texture_rect(MOBILE_STREAK,Rect2(-length_px*115.0/128.0,-width_px*0.5,length_px,width_px),false,tint)
	draw_set_transform(Vector2.ZERO)

func _draw_mobile_effects() -> void:
	# Canvas-space values converted back to the existing world transform.
	for index in flights.size():
		var flight:=flights[index]
		if flight.y>DURATION:
			continue
		var elapsed:=float(DURATION-flight.y)
		var path:=_meteor_path(flight.x,_flight_theme(index))
		var start:=path[0]
		var finish:=path[1]
		var dir:Vector2=(finish-start).normalized()
		var distance:=start.distance_to(finish)
		var span:=_portrait_meteor_span()/scale.x if firework_portrait else 27.0
		var width_px:=9.0/scale.x if firework_portrait else 8.0
		var lead:=elapsed/TRAVEL*distance
		# Even after the nominal endpoint, keep advecting until the tail
		# has exited or gone behind the board. Never freeze at the endpoint.
		if lead<distance+span:
			var head:=start+dir*lead
			var length_px:=minf(span,lead+1.0)
			_mobile_streak(head,dir,length_px,width_px,Color.WHITE)
	for index in fireworks.size():
		var f:=fireworks[index]
		if f.y<0:
			continue
		var lane:=f.x
		var tint:Color=FIREWORK_COLORS[lane]
		var center:=_firework_center(lane,firework_themes[index])
		if f.y<FIREWORK_ASCENT:
			var start:=_firework_launch_point(lane,center,firework_themes[index])
			var t:=float(f.y)/FIREWORK_ASCENT
			var head:=_rocket_point(start,center,t,lane)
			var rear:=_rocket_point(start,center,maxf(0.0,t-0.12),lane)
			var dir:Vector2=(head-rear).normalized()
			var len:=clampf(head.distance_to(rear),1.0,18.0)/scale.x
			_mobile_streak((head-position)/scale.x,dir,len,3.9/scale.x,Color(1,0.79,0.51,0.85))
		else:
			var age:=float(f.y-FIREWORK_ASCENT)/FIREWORK_BURST
			var frame:=clampi(roundi(age*31.0),0,31)
			var extent:=clampf(firework_canvas.x/12.0,19.0,35.0)*float([1.0,0.92,0.78,0.89,0.69,0.79,0.72][lane])
			if _compact_portrait():
				extent*=0.65
			elif firework_portrait:
				extent*=0.73
			var size:=extent*128.0/44.0/scale.x
			var local:Vector2=(center-position)/scale.x
			draw_texture_rect_region(MOBILE_BLOOM,Rect2(local-Vector2(0.5,54.0/128.0)*size,Vector2.ONE*size),Rect2((frame%8)*128,floori(float(frame)/8)*128,128,128),tint)
	
func _draw() -> void:
	if mobile_sprite_effects:
		_draw_mobile_effects()
		return
	for index in flights.size():
		var flight:=flights[index]
		if flight.y <= DURATION:
			_draw_streak(flight.x,1.0-float(flight.y)/DURATION,_flight_theme(index))
	_draw_fireworks()

func _visibility(point: Vector2) -> float:
	if not harbor and point.x > 132.0 and point.y > 43.0:
		return 0.44
	return 1.0

func _draw_streak(lane: int, age: float, theme: int=-1) -> void:
	var path:=_meteor_path(lane,theme)
	var start:=path[0]
	var finish:=path[1]
	var normal := (finish-start).normalized().orthogonal()
	var elapsed := age*DURATION
	var progress := minf(elapsed/TRAVEL,1.0)
	var head := start.lerp(finish,progress)
	var scale_px: float = SIZES[lane]
	# A short tapered ribbon. Interpolate vertex color and alpha across the strip.
	var direction := (finish-start).normalized()
	var distance := start.distance_to(finish)
	var span := 32.0 + scale_px*14.0
	var lead := elapsed/TRAVEL * distance
	var fade := _visibility(head)
	if lead < distance+span:
		for glow in [true,false]:
			var half_width := (1.34 if glow else 0.48)*scale_px
			var intensity := (0.24 if glow else 0.97)*fade
			var back := start + direction*lead
			var side := normal*half_width
			var color := Color(1.0,0.99,0.91,intensity)
			for j in range(1,13):
				var u := j/12.0
				var next := start + direction*(lead-span*u)
				var offset := normal*half_width*(1.0-0.94*u)
				var tint := Color(1.0,0.99,0.91).lerp(Color(0.33,0.64,1.0),smoothstep(0.0,0.73,u))
				tint.a = intensity*pow(1.0-u,1.65)
				draw_polygon(PackedVector2Array([back-side,back+side,next+offset,next-offset]),
					PackedColorArray([color,color,tint,tint]))
				back = next
				side = offset
				color = tint
	# Only sparse, isolated embers linger after the streak passes.
	for i in range(12):
		var u := (i+0.45+0.38*sin(i*34.0+lane))/12.0
		var cooling := (elapsed-u*TRAVEL)/AFTERGLOW
		if cooling <= 0.0 or cooling >= 1.0:
			continue
		var pt := start.lerp(finish,u)
		var phase := i*21.1+lane*3.3
		var offset := normal*sin(phase+cooling*3.0)*(1.0+cooling*8.0)
		var sparkle := (0.32+0.26*sin(phase+cooling*27.0))*(1.0-cooling)*_visibility(pt)
		draw_circle(pt+offset,0.48*scale_px,Color(0.84,0.91,1.0,sparkle),true,-1,true)
	if elapsed >= TRAVEL:
		return
	for r in [4.5, 3.1, 2.1]:
		draw_circle(head,r*scale_px,Color(0.40,0.82,1.0,0.105*fade),true,-1,true)
	draw_circle(head,1.25*scale_px,Color(1.0,0.99,0.86,fade),true,-1,true)
	for axis in [Vector2.UP,Vector2.RIGHT]:
		var ray: Vector2 = axis * (2.8+0.7*sin(age*22.0))*scale_px
		draw_line(head-ray,head+ray,Color(1,0.96,0.75,0.8*fade),0.32,true)
