extends Node2D

# Eight original stage slots, re-art-directed for the three HD landmarks.
# Frame colors are deliberately more vivid than scenery. Scenery has
# complementary, restrained tones and retains ungraded animal/flame layers.
const PALETTES = [
	["9a4b1c", "ef913e", "ffe6a6", "875642", "e4a16d", "ffe6b6", "f3b28b"], # original slot 0: copper orange
	["65717c", "bbc4cd", "f7fbff", "78808b", "c2ccd3", "f5f5ee", "bac5d7"], # 1: silver gray
	["964979", "e58cc7", "ffdaf2", "805b89", "e4a2d2", "ffdfef", "dfa2de"], # 2: pink / lilac
	["477f58", "99df8a", "efffd4", "608276", "b6dca3", "f5f2c6", "a8dcd0"], # 3: light green / mint
	["922f40", "ed6476", "ffd0b1", "83515a", "e58d93", "ffe0cb", "eba1a4"], # 4: ruby red
	["31724b", "64b878", "c9f2ae", "506d66", "8abb91", "e4edbe", "9cbea1"], # 5: forest green / ivory
	["9e642a", "f3b94d", "fff3ad", "956f50", "e6be79", "fff1c7", "eaca94"], # 6: golden orange
	["3f5b99", "77adf1", "dcf4ff", "526d9e", "95c4ec", "e1f1ff", "a6bcf3"] # 7: sapphire blue
]
const PAINT_UNIFORMS := ["shade", "body", "glint", "art_shadow", "art_mid", "art_light", "cloud_tint"]
const ORIGIN = Vector2(59, 16)
const CELL = 16
var meteor := preload("res://meteor.gd").new()
var paint := ShaderMaterial.new()
var labels := Sprite2D.new()
# Mobile: expensive animated scenery uses its own render target; all board,
# jewel, text and other HUD pixels continue at the native screen resolution.
const MOBILE_BACKGROUND_SHORT_EDGE := 432.0
const MOBILE_WORLD_INTERVAL := 1.0/30.0
var _mobile_world_elapsed:=0.0
var _mobile_world: SubViewport
var _mobile_world_sprite: Sprite2D
var _mobile_board: ColorRect
var _mobile_board_paint: ShaderMaterial
var _night: ColorRect
var _bg: Sprite2D
const PALETTE_SECONDS := 0.85
const LANDMARK_SECONDS := 0.85
enum Landmark { NEW_YORK, GREAT_WALL, PARIS }
# Parallel to the original 16-track table. Repeated versions of a song retain
# its landmark; the original track index and audio transition are untouched.
const TRACK_LANDMARKS := [
	Landmark.NEW_YORK, Landmark.GREAT_WALL, Landmark.GREAT_WALL, Landmark.NEW_YORK,
	Landmark.PARIS, Landmark.NEW_YORK, Landmark.PARIS, Landmark.NEW_YORK,
	Landmark.NEW_YORK, Landmark.GREAT_WALL, Landmark.GREAT_WALL, Landmark.GREAT_WALL,
	Landmark.NEW_YORK, Landmark.GREAT_WALL, Landmark.GREAT_WALL, Landmark.NEW_YORK
]
const GREAT_WALL := preload("res://assets/generated/harbor/great-wall-base.png")
const PARIS := preload("res://assets/generated/harbor/france-depth-base.png")
const GREAT_WALL_WIDE := preload("res://assets/generated/harbor/china-wide.png")
const PARIS_WIDE := preload("res://assets/generated/harbor/paris-wide.png")
var landmark := Landmark.NEW_YORK
var _landmark_weights := Vector3(1.0,0.0,0.0)
var _landmark_fade: Tween
var _animal_seconds := 0.0
var _china_horizon: ImageTexture
var _china_wide_horizon: ImageTexture
var _palette := 0
var _palette_fade: Tween
var _palette_colors: Array[Color] = _target_colors(0)
var _original_mix := 1.0

@export_range(0,7) var palette: int = 0:
	get:
		return _palette
	set(value):
		_palette = clampi(value,0,7)
		if is_node_ready():
			_apply_palette()

func _ready() -> void:
	var standalone := get_tree().current_scene == self
	set_process_unhandled_key_input(standalone)
	if standalone:
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	paint.shader = preload("res://harbor.gdshader")
	paint.set_shader_parameter("statue_matte",preload("res://assets/generated/harbor/statue_matte.png"))
	# Actual Empire State Building roofline / antenna, in logical world pixels.
	var nyc_roofs:=PackedByteArray([185, 185, 177, 175, 174, 172, 172, 174, 175, 192, 187, 182, 150, 143, 140, 137, 135, 134, 128, 116, 116, 126, 133, 135, 137, 139, 143, 150, 182, 172, 169, 169, 169, 169, 169, 169, 181, 180, 180, 181, 182, 189, 189, 184, 183, 182, 182, 183, 184, 184, 195, 194, 190, 190, 192, 194, 200, 199, 199, 199])
	paint.set_shader_parameter("nyc_skyline",ImageTexture.create_from_image(Image.create_from_data(nyc_roofs.size(),1,false,Image.FORMAT_R8,nyc_roofs)))
	paint.set_shader_parameter("cloud_source",preload("res://assets/generated/harbor/harbor.png"))
	paint.set_shader_parameter("great_wall_scene",GREAT_WALL)
	paint.set_shader_parameter("paris_scene",PARIS)
	paint.set_shader_parameter("great_wall_wide",GREAT_WALL_WIDE)
	paint.set_shader_parameter("paris_wide",PARIS_WIDE)
	paint.set_shader_parameter("crane_sheet",preload("res://assets/generated/harbor/crane16.png"))
	paint.set_shader_parameter("walk_sheet",preload("res://assets/generated/harbor/walk8.png"))
	paint.set_shader_parameter("peck_sheet",preload("res://assets/generated/harbor/peck8.png"))
	_china_horizon = _horizon_texture(GREAT_WALL.get_image())
	paint.set_shader_parameter("china_horizon",_china_horizon)
	_china_wide_horizon=_horizon_texture(GREAT_WALL_WIDE.get_image())
	paint.set_shader_parameter("china_wide_horizon",_china_wide_horizon)
	meteor.china_horizon=_china_horizon.get_image()
	meteor.china_wide_horizon=_china_wide_horizon.get_image()
	_set_landmark_weights(Vector3(1.0,0.0,0.0))
	var world_parent:Node=self
	if OS.has_feature("mobile"):
		_mobile_world=SubViewport.new()
		_mobile_world.name="MobileWorldRender"
		_mobile_world.disable_3d=true
		_mobile_world.gui_disable_input=true
		_mobile_world.render_target_update_mode=SubViewport.UPDATE_ONCE
		_mobile_world.size=Vector2i(432,864)
		add_child(_mobile_world)
		world_parent=_mobile_world
		_mobile_world_sprite=Sprite2D.new()
		_mobile_world_sprite.name="MobileWorldComposite"
		_mobile_world_sprite.centered=false
		_mobile_world_sprite.texture=_mobile_world.get_texture()
		_mobile_world_sprite.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(_mobile_world_sprite)
		_mobile_board=ColorRect.new()
		_mobile_board.name="NativeResolutionBoard"
		_mobile_board.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_mobile_board_paint=ShaderMaterial.new()
		_mobile_board_paint.shader=preload("res://board_frame.gdshader")
		_mobile_board.material=_mobile_board_paint
		add_child(_mobile_board)
	var night := ColorRect.new()
	_night=night
	night.name = "NightSky"
	night.color = Color.BLACK
	night.size = Vector2(256,240)
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world_parent.add_child(night)
	meteor.name = "SkyMeteors"
	meteor.harbor = true
	world_parent.add_child(meteor)
	var bg := Sprite2D.new()
	_bg=bg
	bg.name = "HarborForeground"
	labels.name = "Labels"
	bg.texture = preload("res://assets/generated/harbor/harbor.png")
	bg.material = paint
	labels.texture = preload("res://assets/generated/ui/score.png")
	for layer: Sprite2D in [bg, labels]:
		layer.centered = false
		layer.scale = Vector2(256, 240) / layer.texture.get_size()
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		if layer==bg:
			world_parent.add_child(layer)
		else:
			add_child(layer)
	labels.position = Vector2(193,5)
	labels.scale = Vector2(60,83)/labels.texture.get_size()
	if standalone:
		var preview := Node2D.new()
		add_child(preview)
		var ui := preload("res://jewel_ui.gd").new()
		preview.draw.connect(func() -> void:
			for i in 3:
				ui.word(preview,["score","jewelry","level"][i],223,14+27*i,Color("85f9ff"))
				ui.digits(preview,["0000000","00000","000"][i],223,24+27*i,12)
		)
	_apply_palette()

# The background and the board are independent in portrait view. Preserve world proportions.
func configure_view(canvas: Vector2, offset: Vector2, world_scale: float) -> void:
	_night.size=canvas
	_bg.scale=canvas/_bg.texture.get_size()
	if _mobile_world!=null:
		var short_edge:=minf(MOBILE_BACKGROUND_SHORT_EDGE,float(mini(get_window().size.x,get_window().size.y)))
		var factor:=maxf(0.5,short_edge/minf(canvas.x,canvas.y))
		var resolution:=Vector2i(roundi(canvas.x*factor),roundi(canvas.y*factor))
		if _mobile_world.size!=resolution:
			_mobile_world.size=resolution
		var pixel_scale:=Vector2(resolution)/canvas
		_mobile_world.canvas_transform=Transform2D(Vector2(pixel_scale.x,0),Vector2(0,pixel_scale.y),Vector2.ZERO)
		_mobile_world_sprite.scale=canvas/Vector2(resolution)
		_mobile_world.render_target_update_mode=SubViewport.UPDATE_ONCE
	meteor.position=offset
	meteor.scale=Vector2.ONE*world_scale
	meteor.firework_world_offset=offset
	meteor.firework_world_scale=world_scale
	paint.set_shader_parameter("view_size",canvas)
	paint.set_shader_parameter("world_offset",offset)
	paint.set_shader_parameter("world_scale",world_scale)

# The portrait Great Wall is a single bottom/right aligned crop, never
# a mirrored/repeated continuation. Uniformly enlarge only if necessary
# to keep the high perch above the pause/control lane.
func configure_china_portrait(canvas: Vector2, world_scale: float, perch_limit: float, avoid_controls: bool=true) -> void:
	var ratio:=1295.0/1215.0
	var foot_fraction:=562.0/1215.0
	var art_height:=maxf(240.0*world_scale,canvas.x/ratio)
	if avoid_controls:
		art_height=maxf(art_height,(canvas.y-perch_limit)/(1.0-foot_fraction))
	var art_width:=art_height*ratio
	var art:=Rect2(canvas-Vector2(art_width,art_height),Vector2(art_width,art_height))
	paint.set_shader_parameter("china_portrait_rect",Vector4(art.position.x,art.position.y,art.size.x,art.size.y))
	meteor.china_portrait_rect=art

# Paris keeps the entire tower and promenade in one uniformly scaled art
# layer. Raise the shoreline only as far as needed to clear the controls;
# the shader extends only the actual water, not the landmark.
func configure_paris_portrait(canvas: Vector2, world_scale: float, shore_limit: float, avoid_controls: bool=true) -> void:
	var ratio:=1312.0/1199.0
	var art_height:=maxf(240.0*world_scale,canvas.x/ratio)
	var art_width:=art_height*ratio
	var top:=canvas.y-art_height
	if avoid_controls:
		top=minf(top,shore_limit-art_height*(1039.0/1199.0))
	var art:=Rect2(canvas.x-art_width,top,art_width,art_height)
	paint.set_shader_parameter("paris_portrait_rect",Vector4(art.position.x,art.position.y,art.size.x,art.size.y))
	meteor.paris_portrait_rect=art

func _process(delta:float) -> void:
	if _mobile_world==null or not is_visible_in_tree():
		return
	_mobile_world_elapsed+=delta
	if _mobile_world_elapsed>=MOBILE_WORLD_INTERVAL:
		_mobile_world_elapsed=fposmod(_mobile_world_elapsed,MOBILE_WORLD_INTERVAL)
		_mobile_world.render_target_update_mode=SubViewport.UPDATE_ONCE

func _physics_process(delta: float) -> void:
	meteor.advance()
	advance_landmarks(delta)


# The first visible height per column is geometry data, not a modified artwork.
# A precise (16-bit) skyline mask keeps moving clouds behind solid mountains.
func _horizon_texture(image: Image) -> ImageTexture:
	var width := image.get_width()
	var height := image.get_height()
	var profile := Image.create(width,1,false,Image.FORMAT_RGBA8)
	for x in width:
		var first := height
		for y in range(int(height*0.27),height):
			var pixel := image.get_pixel(x,y)
			if maxf(pixel.r,maxf(pixel.g,pixel.b))>0.075:
				first=y
				break
		var code := clampi(roundi(float(first)/height*65535.0),0,65535)
		profile.set_pixel(x,0,Color(float(code>>8)/255.0,float(code&255)/255.0,0,1))
	return ImageTexture.create_from_image(profile)


func advance_landmarks(delta: float) -> void:
	_animal_seconds=fposmod(_animal_seconds+delta,240.0)
	if _mobile_world==null or _landmark_weights.y>0.0 or _landmark_weights.z>0.0:
		paint.set_shader_parameter("animal_seconds",_animal_seconds)


func landmark_for_track(slot: int) -> int:
	return TRACK_LANDMARKS[posmod(slot,TRACK_LANDMARKS.size())]


func _set_landmark_weights(weights: Vector3) -> void:
	_landmark_weights = weights
	paint.set_shader_parameter("landmark_weights",weights)


func sync_landmark(slot: int, immediate := false, fixed_landmark: int=-1) -> void:
	var wanted := clampi(fixed_landmark,0,2) if fixed_landmark>=0 else landmark_for_track(slot)
	if not immediate and wanted==landmark:
		return
	if _landmark_fade and _landmark_fade.is_valid():
		_landmark_fade.kill()
	landmark=wanted
	meteor.firework_theme=wanted
	var target := Vector3.ZERO
	target[wanted]=1.0
	if immediate:
		_set_landmark_weights(target)
		_animal_seconds=0.0
		paint.set_shader_parameter("animal_seconds",0.0)
		return
	# Interpolate the actual current weights, including interrupted transitions.
	_landmark_fade=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_landmark_fade.tween_method(_set_landmark_weights,_landmark_weights,target,LANDMARK_SECONDS)


func _set_paint(colors: Array[Color],original: float) -> void:
	_palette_colors = colors.duplicate()
	_original_mix = original
	for index in PAINT_UNIFORMS.size():
		paint.set_shader_parameter(PAINT_UNIFORMS[index],colors[index])
		if index<3 and _mobile_board_paint!=null:
			_mobile_board_paint.set_shader_parameter(PAINT_UNIFORMS[index],colors[index])
	paint.set_shader_parameter("original_mix",original)

func _target_colors(index: int) -> Array[Color]:
	var colors: Array[Color] = []
	for hex_color in PALETTES[index]:
		colors.append(Color(hex_color))
	return colors

func _apply_palette() -> void:
	if _palette_fade and _palette_fade.is_valid():
		_palette_fade.kill()
	_set_paint(_target_colors(palette),1.0 if palette==0 else 0.0)

func blend_palette(value: int) -> void:
	value=clampi(value,0,7)
	if value==_palette:
		return
	if _palette_fade and _palette_fade.is_valid():
		_palette_fade.kill()
	var start: Array[Color] = _palette_colors.duplicate()
	var previous_original := _original_mix
	_palette=value
	var target := _target_colors(value)
	var target_original := 1.0 if value==0 else 0.0
	_palette_fade=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_palette_fade.tween_method(func(weight: float) -> void:
		var colors: Array[Color] = []
		for i in PAINT_UNIFORMS.size():
			colors.append(start[i].lerp(target[i],weight))
		_set_paint(colors,lerpf(previous_original,target_original,weight))
	,0.0,1.0,PALETTE_SECONDS)

func pause_palette(value: bool) -> void:
	for transition in [_palette_fade,_landmark_fade]:
		if transition and transition.is_valid():
			if value:
				transition.pause()
			else:
				transition.play()

func set_layers(board: bool, hud: bool) -> void:
	paint.set_shader_parameter("with_board", board)
	labels.visible = hud
	if _mobile_board!=null:
		_mobile_board.visible=board
		if not board:
			return
		var origin:Vector2=paint.get_shader_parameter("field_origin")
		var end:Vector2=paint.get_shader_parameter("field_end")
		var factor:float=paint.get_shader_parameter("field_scale")
		_mobile_board.position=origin-Vector2.ONE*7.0*factor
		_mobile_board.size=end-origin+Vector2.ONE*14.0*factor
		_mobile_board_paint.set_shader_parameter("rect_size",_mobile_board.size)
		_mobile_board_paint.set_shader_parameter("field_scale",factor)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and meteor.ticks == 0:
			meteor.launch()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
			palette = event.keycode - KEY_1
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_LEFT:
			palette = posmod(palette + (1 if event.keycode == KEY_RIGHT else -1), 8)
