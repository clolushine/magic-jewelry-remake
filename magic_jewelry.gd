extends Node2D

const Rules = preload("res://core/jewel_rules.gd")
const FIELD := Vector2(59, 16)
const CELL := 16
const UI = preload("res://jewel_ui.gd")
const Title = preload("res://title.gd")
const PadEditor = preload("res://pad_editor.gd")
const PadLabels = preload("res://pad_labels.gd")
const GEMS := [
	preload("res://assets/generated/harbor/1_rose.png"),
	preload("res://assets/generated/harbor/2_topaz.png"),
	preload("res://assets/generated/harbor/3_amethyst.png"),
	preload("res://assets/generated/harbor/4_fire.png"),
	preload("res://assets/generated/harbor/5_ice.png"),
	preload("res://assets/generated/harbor/6_emerald.png")
]
const FLASH := [
	preload("res://assets/generated/harbor/flash_0.png"),
	preload("res://assets/generated/harbor/flash_1.png"),
	preload("res://assets/generated/harbor/flash_2.png"),
	preload("res://assets/generated/harbor/flash_3.png"),
	preload("res://assets/generated/harbor/flash_4.png"),
	preload("res://assets/generated/harbor/flash_5.png"),
	preload("res://assets/generated/harbor/flash_6.png"),
	preload("res://assets/generated/harbor/flash_7.png")
]

const SAVE_PATH := "user://prism_classic.cfg"
var title: Title = preload("res://title.tscn").instantiate()
var ui := UI.new()
const EFFECTS := {
	&"cycle": preload("res://assets/generated/sfx/rotate.wav"),
	&"contact": preload("res://assets/generated/sfx/contact.wav"),
	&"pulse": preload("res://assets/generated/sfx/clear.wav"),
	&"fill": preload("res://assets/generated/sfx/fill.wav")
}
const MAGIC_FRAMES := [
	preload("res://assets/generated/harbor/type7_0_0.png"),
	preload("res://assets/generated/harbor/type7_0_1.png"),
	preload("res://assets/generated/harbor/type7_1_0.png"),
	preload("res://assets/generated/harbor/type7_1_1.png"),
	preload("res://assets/generated/harbor/type7_2_0.png"),
	preload("res://assets/generated/harbor/type7_2_1.png"),
	preload("res://assets/generated/harbor/type7_3_0.png"),
	preload("res://assets/generated/harbor/type7_3_1.png"),
	preload("res://assets/generated/harbor/type7_4_0.png"),
	preload("res://assets/generated/harbor/type7_4_1.png"),
	preload("res://assets/generated/harbor/type7_5_0.png"),
	preload("res://assets/generated/harbor/type7_5_1.png"),
	preload("res://assets/generated/harbor/type7_6_0.png"),
	preload("res://assets/generated/harbor/type7_6_1.png"),
	preload("res://assets/generated/harbor/type7_7_0.png"),
	preload("res://assets/generated/harbor/type7_7_1.png")
]
const TRACKS := [
	preload("res://assets/generated/ost/Magic Jewelry 01.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 02.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 03.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 04.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 05.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 06.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 07.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 08.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 09.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 10.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 11.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 12.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 13.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 14.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 15.ogg"),
	preload("res://assets/generated/ost/Magic Jewelry 16.ogg")
]
var _slot := -1
var _qa_path := "user://prism_qa_%d.cfg" % Time.get_ticks_usec()

enum Screen { MENU = 0, PLAY = 2 }

var game := Rules.new()
var sky := preload("res://harbor.gd").new()
var meteor := sky.meteor
var screen := Screen.MENU
var _focus_lost := false
var _app_suspended := false
var _window_focus_lost := false
var _window_minimized := false
var _backgrounded := false
var paused := false:
	set(value):
		paused = value
		if value:
			_stop_haptic()
			if mobile_layout:
				_clear_virtual_touches()
				horizontal=0
				repeat_ticks=0
		if is_node_ready():
			_apply_audio_pause()
			sky.pause_palette(value or _backgrounded)
var horizontal := 0
var repeat_ticks := 0
var selection := 0
var muted := false
var records := [0, 0]
# Hidden classic continue is deliberately not a new public game mode.
enum ContinueSource { NONE, KEYBOARD, PAD }
var _continue_pending := false
var _continued_run := false
var _continue_source := ContinueSource.NONE
var _continue_released := false
var _continue_back_pending := false
var _continue_ctrl_down := false
var _continue_right_down := false
var _continue_enter_down := false
var _continue_logo := ColorRect.new()
var stage_banner := 0
# Presentation timing follows the existing clear ticks, not a second score counter.
const SCORE_LIFT_END := 32.0
const SCORE_IMPACT_TICKS := 20
var _score_impact_ticks := 0
const CHAIN_IMPACT_TICKS := 20
var _chain_display_best := 0
var _chain_impact_ticks := 0
# Reward column visibility follows fixed gameplay ticks, never render FPS.
var _magic_blink_ticks := 0
var clock := 0
var last_cue: StringName
var _music := AudioStreamPlayer.new()
var _music_out := AudioStreamPlayer.new()
var _music_fade: Tween
const MUSIC_FADE_SECONDS := 0.85
var _voices: Array[AudioStreamPlayer] = []
var _voice_index := 0


const PAD := preload("res://assets/generated/ui/pad.png")
const PORTRAIT := [Vector2(28,309),Vector2(108,309),Vector2(68,309),Vector2(150,309),Vector2(230,309),Vector2(190,309),Vector2(128,262),Vector2(175,262),Vector2(81,262)]
const WIDE := [Vector2(-24,83),Vector2(-24,127),Vector2(-24,171),Vector2(280,83),Vector2(280,127),Vector2(280,171),Vector2(280,28),Vector2(280,215),Vector2(-24,28)]
var touches := {}
var _mobile_move_fingers := {}
var _mobile_pause_size := 28.0
var pad_editor := PadEditor.new()
var _title_pad_preview := Node2D.new()
const TOUCH_REPEAT_DELAY_MS := 250
const TOUCH_REPEAT_INTERVAL_MS := 133
var _touch_repeat_at := 0
# A single active physical/virtual controller avoids duplicate native + BetterJoy events.
var _joy_device := -1
var _last_gamepad := false
var _joy_buttons := {}
var _joy_axis := Vector2i.ZERO
const JOY_PRESS := 0.55
const JOY_RELEASE := 0.35
var using_pad := false
var wide := false
var mobile_layout := OS.has_feature("mobile")
var _mobile_backdrop := ColorRect.new()
var _mobile_pad_centers: Array[Vector2] = []
var _pad_size := 36.0
var _portrait_scale := 1.0
var _portrait_origin := FIELD
var _portrait_width := 256.0
var _portrait_hud_scale := 1.0
var _mobile_layers: Array[Node2D]=[]
var _mobile_signatures: Array=[]
var _mobile_layout_signature: Array=[]
var _mobile_harbor_signature: Array=[]

func _setup_mobile_draw_layers(force_for_qa:bool=false) -> void:
	if not OS.has_feature("mobile") and not force_for_qa:
		return
	var methods:=["_draw_pad","_draw_board_pieces","_draw_hud_layer","_draw_score_flight","_draw_overlay_layer"]
	for method in methods:
		var layer:=Node2D.new()
		layer.name="MobileCache"+method
		# Custom positions may overlap any HUD or field artwork. Modal overlays
		# must still cover the controls. Keep cache signatures/order unchanged.
		layer.z_index=20 if method=="_draw_overlay_layer" else (10 if method=="_draw_pad" else 0)
		layer.hide()
		layer.draw.connect(Callable(self,method).bind(layer))
		add_child(layer)
		_mobile_layers.append(layer)
		_mobile_signatures.append(null)

func _sync_mobile_draw_layers(force:bool=false) -> void:
	if _mobile_layers.is_empty():
		return
	var playing:=screen==Screen.PLAY and not _continue_pending
	for layer in _mobile_layers:
		layer.visible=playing
	if not playing:
		return
	var magic_board:=((clock>>3)&1) if game.phase not in [Rules.Phase.LOST,Rules.Phase.WON] and (game.active.has(Rules.MAGIC) or game.cells.has(Rules.MAGIC)) else 0
	var magic_next:=((clock>>3)&1) if game.phase not in [Rules.Phase.LOST,Rules.Phase.WON] and game.upcoming.has(Rules.MAGIC) else 0
	var flash_frame:=int(game.ticks/5.0) if game.phase==Rules.Phase.CLEARING else 0
	var loss_frame:=mini(game.ticks,182) if game.phase==Rules.Phase.LOST else 0
	var has_flight:=game.phase==Rules.Phase.CLEARING and (game.pending_score>0 or (game.chain>1 and game.ticks<Rules.CLEAR_TICKS-1))
	var keys:Array=[
		[using_pad,hash(touches),_pad_size,hash(_mobile_pad_centers),paused,game.phase,pad_editor.revision],
		[game.phase,game.origin,hash(game.cells),hash(game.entrance),hash(game.active),hash(game.marked),flash_frame,loss_frame,magic_board,_magic_blink_ticks,sky.palette,_portrait_scale,_portrait_origin],
		[game.score,game.cleared,game.stage,game.progress,game.best_chain,game.chain,game.phase,game.origin.y>=0,hash(records),hash(game.upcoming),magic_next,sky.palette,_score_impact_ticks,_chain_display_best,_chain_impact_ticks,stage_banner>0,ui.language,game.expedition,wide,_portrait_hud_scale,_portrait_width],
		[has_flight,game.ticks if has_flight else 0,game.pending_score,game.chain,hash(game.marked) if has_flight else 0,_chain_display_best,ui.language,_portrait_scale,_portrait_origin,_portrait_hud_scale,_portrait_width],
		[paused,game.phase,loss_frame>=182,_last_gamepad,using_pad,ui.language,_portrait_scale,_portrait_origin,hash(touches),pad_editor.revision]
	]
	for i in _mobile_layers.size():
		if force or keys[i]!=_mobile_signatures[i]:
			_mobile_signatures[i]=keys[i]
			_mobile_layers[i].queue_redraw()


func _portrait_play() -> bool:
	return mobile_layout and not wide

func _board_to_local(point: Vector2) -> Vector2:
	return (point-_portrait_origin)/_portrait_scale+FIELD if _portrait_play() else point

func _board_draw_transform(canvas: CanvasItem=null) -> void:
	var target:CanvasItem=canvas if canvas!=null else self
	if _portrait_play():
		target.draw_set_transform(_portrait_origin-FIELD*_portrait_scale,0.0,Vector2.ONE*_portrait_scale)
	else:
		target.draw_set_transform(Vector2.ZERO)

var _portrait_top := 0.0

# Same preview panel geometry as _draw_portrait_hud, in screen coordinates.
func _portrait_meteor_preview_rect() -> Rect2:
	var z:=_portrait_hud_scale
	var top:=_portrait_origin.y-7.0*_portrait_scale
	var ratio:=UI.CHAIN.get_height()/float(UI.CHAIN.get_width())
	var next_y:=top+(65.0+73.0)*z*ratio+8.0*z
	var next_w:=37.0*z*1.20
	return Rect2(_portrait_width-5.0-next_w,next_y,next_w,next_w*UI.NEXT.get_height()/float(UI.NEXT.get_width()))
func _configure_portrait_board(target: Vector2i) -> void:
	# Reset wide-world-only placement when entering portrait.
	sky.position=Vector2.ZERO
	sky.paint.set_shader_parameter("wide_extension",false)
	_portrait_width=float(target.x)
	# Leave a dedicated right-hand artwork lane; the HUD no longer competes with the field.
	# Keep the harbor at full height. Only the foreground starts below the status bar.
	var safe := _mobile_safe_insets(target)
	_portrait_top = safe.y
	var available := target.y - _portrait_top
	_portrait_hud_scale=clampf((available-250.0)/140.0,0.64,1.0)
	# Reserve room for two rows of thumb controls including the home indicator.
	var reserve := maxf(140.0,160.0+safe.w) if using_pad or screen==Screen.MENU else 140.0
	_portrait_scale=clampf(minf(1.43,minf((target.x-114.0)/96.0,(available-reserve)/240.0)),0.62,1.43)
	_portrait_origin=Vector2(16.0+(target.x-256.0)*0.12,_portrait_top+67.0+CELL*_portrait_scale)
	var world_scale := minf(target.x/256.0*1.10,(target.y-maxf(124.0,60.0+173.0*_portrait_hud_scale))/240.0)
	var world_offset := Vector2(target.x-256.0*world_scale,target.y-240.0*world_scale)
	sky.configure_view(Vector2(target),world_offset,world_scale)
	sky.configure_china_portrait(Vector2(target),world_scale,_portrait_origin.y+Rules.HEIGHT*CELL*_portrait_scale-32.0,using_pad)
	sky.configure_paris_portrait(Vector2(target),world_scale,_portrait_origin.y+Rules.HEIGHT*CELL*_portrait_scale-4.0,using_pad)
	sky.meteor.configure_fireworks(Vector2(target),Rect2(_portrait_origin,Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL*_portrait_scale),true,_portrait_meteor_preview_rect(),_portrait_scale)
	sky.paint.set_shader_parameter("field_origin",_portrait_origin)
	sky.paint.set_shader_parameter("field_end",_portrait_origin+Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL*_portrait_scale)
	sky.paint.set_shader_parameter("field_scale",_portrait_scale)
	sky.set_layers(screen==Screen.PLAY,false)

func _configure_classic_board() -> void:
	sky.position=Vector2.ZERO
	sky.labels.position=Vector2(193,5)
	sky.paint.set_shader_parameter("wide_extension",false)
	sky.configure_view(Vector2(256,240),Vector2.ZERO,1.0)
	sky.meteor.configure_fireworks(Vector2(256,240),Rect2(FIELD,Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL),false)
	sky.paint.set_shader_parameter("field_origin",FIELD)
	sky.paint.set_shader_parameter("field_end",FIELD+Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL)
	sky.paint.set_shader_parameter("field_scale",1.0)
	sky.set_layers(screen==Screen.PLAY,screen==Screen.PLAY)

func _configure_fullscreen_board(target: Vector2i) -> void:
	# Board and HUD stay in the original logical 256×240 area. The harbor
	# expands independently into the entire fullscreen canvas.
	sky.position=-position
	sky.configure_view(Vector2(target),Vector2(0,position.y),1.0)
	sky.meteor.position=position
	sky.meteor.configure_fireworks(Vector2(target),Rect2(position+FIELD,Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL),false)
	sky.labels.position=position+Vector2(193,5)
	sky.paint.set_shader_parameter("wide_extension",target.x>256)
	sky.paint.set_shader_parameter("field_origin",position+FIELD)
	sky.paint.set_shader_parameter("field_end",position+FIELD+Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL)
	sky.paint.set_shader_parameter("field_scale",1.0)
	sky.set_layers(screen==Screen.PLAY,screen==Screen.PLAY)

func fullscreen_canvas_for(pixels: Vector2i,basis: Vector2i=Vector2i(256,240)) -> Vector2i:
	var zoom := minf(float(pixels.x)/basis.x,float(pixels.y)/basis.y)
	return Vector2i(roundi(pixels.x/maxf(zoom,0.001)),roundi(pixels.y/maxf(zoom,0.001)))

func mobile_canvas_for(pixels: Vector2i) -> Vector2i:
	var landscape := pixels.x>pixels.y
	var basis := Vector2(352,240) if landscape else Vector2(256,340)
	var zoom := minf(pixels.x/basis.x,pixels.y/basis.y)
	return Vector2i(roundi(pixels.x/maxf(zoom,0.001)),roundi(pixels.y/maxf(zoom,0.001)))

func pad_centers() -> Array:
	if mobile_layout and not _mobile_pad_centers.is_empty():
		return pad_editor.centers if pad_editor.centers.size()==7 else _mobile_pad_centers
	return WIDE if wide else PORTRAIT

func _pad_button_size(i: int) -> float:
	if mobile_layout and pad_editor.sizes.size()==7:
		return pad_editor.sizes[i]
	return _mobile_pause_size if mobile_layout and i==6 else _pad_size

# Safe-area values are in the logical coordinates used for the pad.
func _mobile_safe_insets(target: Vector2i) -> Vector4:
	if OS.has_feature("web"):
		return Vector4(
			clampf(float(JavaScriptBridge.eval("window.jewelLeftRatio || 0", true)),0.0,0.15)*target.x,
			clampf(float(JavaScriptBridge.eval("window.jewelTopRatio || 0", true)),0.0,0.15)*target.y,
			clampf(float(JavaScriptBridge.eval("window.jewelRightRatio || 0", true)),0.0,0.15)*target.x,
			clampf(float(JavaScriptBridge.eval("window.jewelBottomRatio || 0", true)),0.0,0.15)*target.y)
	if OS.has_feature("android") or OS.has_feature("ios"):
		var screen_size := DisplayServer.screen_get_size()
		var area := DisplayServer.get_display_safe_area()
		if screen_size.x>0 and screen_size.y>0 and area.size.x>0 and area.size.y>0:
			return Vector4(clampf(float(area.position.x)/screen_size.x,0.0,0.15)*target.x,
				clampf(float(area.position.y)/screen_size.y,0.0,0.15)*target.y,
				clampf(float(screen_size.x-area.end.x)/screen_size.x,0.0,0.15)*target.x,
				clampf(float(screen_size.y-area.end.y)/screen_size.y,0.0,0.15)*target.y)
	return Vector4.ZERO

func _configure_mobile_pad(target: Vector2i, landscape: bool) -> void:
	var safe := _mobile_safe_insets(target)
	var gap := 12.0
	var lx: float
	var rx: float
	var first_y: float
	var second_y: float
	var pause_at: Vector2
	if landscape:
		# Board frame spans local x=53..161; below the HUD the two lanes are free.
		var left_edge := safe.x+14.0
		var left_end := position.x+47.0
		var right_start := position.x+167.0
		var right_edge := target.x-safe.z-14.0
		var lane := maxf(1.0,minf(left_end-left_edge,right_edge-right_start))
		_pad_size=clampf((lane-gap)/2.0,24.0,42.0)
		# Anchor groups at the safe left/right edges instead of centering
		# them between the screen edge and the board.
		lx=left_edge+_pad_size+gap*0.5-position.x
		rx=right_edge-_pad_size-gap*0.5-position.x
		second_y=target.y-safe.w-10.0-_pad_size*0.5-position.y
		first_y=second_y-_pad_size-gap
		pause_at=Vector2(target.x-safe.z-23.0,safe.y+23.0)-position
	else:
		var board_end := _portrait_origin.y+(240.0-FIELD.y)*_portrait_scale
		var end_y := target.y-safe.w-6.0
		var available := maxf(1.0,end_y-board_end-5.0)
		_pad_size=clampf(minf((available-gap)/2.0,(target.x-safe.x-safe.z-24.0-2.0*gap-22.0)/4.0),23.0,42.0)
		lx=safe.x+12.0+_pad_size+gap*0.5
		rx=target.x-safe.z-12.0-_pad_size-gap*0.5
		first_y=board_end+5.0+maxf(0.0,(available-2.0*_pad_size-gap)*0.5)+_pad_size*0.5
		second_y=first_y+_pad_size+gap
		# The separate pause control occupies the bottom of the artwork lane,
		# clear of the preview, the board and the six action buttons.
		pause_at=Vector2(target.x-safe.z-22.0,board_end-24.0)
	var d := (_pad_size+gap)*0.5
	_mobile_pause_size=minf(30.0,_pad_size*0.80)
	_mobile_pad_centers.assign([
		Vector2(lx-d,first_y),Vector2(lx+d,first_y),Vector2(lx,second_y),
		Vector2(rx-d,first_y),Vector2(rx+d,first_y),Vector2(rx,second_y),pause_at])
	var sizes: Array[float]=[]
	for i in 7:
		sizes.append(_mobile_pause_size if i==6 else _pad_size)
	pad_editor.configure(_mobile_pad_centers,sizes,target,position,safe,landscape)

func _setup_mobile_backdrop() -> void:
	_mobile_backdrop.z_index=-100
	_mobile_backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code="""shader_type canvas_item;
render_mode unshaded;
void fragment(){
  vec3 lo=vec3(0.045,0.026,0.105);
  vec3 hi=vec3(0.12,0.065,0.215);
  float glow=exp(-3.8*length(vec2((UV.x-0.5)*1.4,UV.y-0.77)));
  vec3 c=mix(lo,hi,glow);
  vec2 p=UV/SCREEN_PIXEL_SIZE/94.0;
  float lines=1.0-smoothstep(0.008,0.024,abs(fract(p.x+p.y)-0.5));
  c+=vec3(0.032,0.022,0.055)*lines;
  COLOR=vec4(c,1.0);
}"""
	var mat := ShaderMaterial.new()
	mat.shader=shader
	_mobile_backdrop.material=mat
	add_child(_mobile_backdrop)
	_mobile_backdrop.hide()

func _layout() -> void:
	var window := get_window()
	var enabled := title.pad_mode==1 or (title.pad_mode==0 and (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()))
	var show_pad := enabled and screen==Screen.PLAY
	var landscape := window.size.x > window.size.y
	var desktop_full := not mobile_layout and window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	var desktop_wide := not mobile_layout and float(window.size.x)/maxf(float(window.size.y),1.0)>1.25
	var desktop_expanded := desktop_full or desktop_wide
	var target := Vector2i(256,240)
	if mobile_layout:
		target=mobile_canvas_for(window.size)
	elif show_pad:
		target = Vector2i(352,240) if landscape else Vector2i(256,340)
	if desktop_expanded:
		target=fullscreen_canvas_for(window.size,target)
	var expanded := mobile_layout or desktop_expanded
	var new_pos := Vector2(48,0) if landscape and show_pad else Vector2.ZERO
	if expanded:
		new_pos=Vector2((target.x-256)*0.5,(target.y-240)*0.5)
		if mobile_layout and not landscape:
			new_pos=Vector2.ZERO
		elif desktop_full and not landscape and show_pad:
			new_pos.y=(target.y-340.0)*0.5
	if window.content_scale_size!=target or using_pad!=show_pad or wide!=landscape or position!=new_pos or title.layout_size!=Vector2(target if expanded else Vector2i(256,240)):
		_clear_virtual_touches()
		wide=landscape
		using_pad=show_pad
		position=new_pos
		window.content_scale_size=target
		title.position=-position
		title.layout_size=Vector2(target if expanded else Vector2i(256,240))
		title.queue_redraw()
		_mobile_backdrop.position=-position
		_mobile_backdrop.size=Vector2(target)
		_mobile_pad_centers.clear()
		_pad_size=36.0
		sky.paint.set_shader_parameter("mobile_artwork",show_pad)
		if _portrait_play():
			_configure_portrait_board(target)
		elif desktop_expanded or (mobile_layout and landscape):
			_configure_fullscreen_board(target)
		else:
			_configure_classic_board()
		if mobile_layout:
			_configure_mobile_pad(target,landscape)
			_title_pad_preview.queue_redraw()
		gate_material.set_shader_parameter("gate_extent",Vector2(target))
		queue_redraw()
		_sync_mobile_draw_layers(true)
	_mobile_backdrop.visible=mobile_layout and screen==Screen.PLAY
	if not _mobile_layers.is_empty():
		_mobile_layout_signature=[window.size,screen,title.pad_mode]

func _clear_virtual_touches() -> void:
	_touch_repeat_at=0
	touches.clear()
	_mobile_move_fingers.clear()
	pad_editor.cancel_drag()

func _mobile_overlay_visible() -> bool:
	return paused or (game.phase==Rules.Phase.LOST and game.ticks>=182) or game.phase==Rules.Phase.WON

func _mobile_pause_card() -> Rect2:
	# Center the pause dialog on the safe screen, not in the narrow field.
	var viewport:=Vector2(get_window().content_scale_size)
	var safe:=_mobile_safe_insets(get_window().content_scale_size)
	var cx:=(safe.x+viewport.x-safe.z)*0.5-position.x
	var board_x:=_board_to_local(Vector2(cx,0)).x
	var scale_factor:=_portrait_scale if _portrait_play() else 1.0
	var width:=minf(142.0,(viewport.x-safe.x-safe.z-16.0)/scale_factor)
	var height:=width*float(UI.BOX.get_height())/float(UI.BOX.get_width())
	return Rect2(board_x-width*0.5,120.0-height*0.5,width,height)

func _mobile_overlay_rect(button: int) -> Rect2:
	var card:=_mobile_pause_card()
	var center:=card.get_center().x
	if button==9:
		# A separate, native-aspect menu button leaves the pause card uncluttered.
		var w:=minf(132.0,card.size.x)
		var h:=w*float(UI.MENU.get_height())/float(UI.MENU.get_width())
		return Rect2(center-w*0.5,card.end.y+8.0,w,h)
	var size:=28.0
	var pitch:=minf(42.0,(card.size.x-36.0)/2.0)
	# Pause has three actions; game over and victory use the same window
	# with two symmetrically centered actions.
	var slot:=float(button-7) if paused else float(button)-7.5
	return Rect2(center+pitch*slot-size*0.5,card.position.y+card.size.y*0.49,size,size)

func _mobile_hit(pt: Vector2) -> int:
	if _mobile_overlay_visible():
		var board_pt := _board_to_local(pt)
		for i in ([6,7,8,9] if paused else [7,8]):
			if _mobile_overlay_rect(i).grow(1.0).has_point(board_pt):
				return i
		return -1
	if game.phase in [Rules.Phase.LOST,Rules.Phase.WON]:
		return -1
	return pad_editor.button_at(pt)

func _sync_touch_horizontal() -> void:
	var held := int(touches.values().has(1))-int(touches.values().has(0))
	if held!=horizontal:
		horizontal=held
		repeat_ticks=0
		_touch_repeat_at=Time.get_ticks_msec()+TOUCH_REPEAT_DELAY_MS if held!=0 else 0
		if held!=0 and not paused and game.phase==Rules.Phase.FALLING:
			game.move(Vector2i(held,0))

# Touch repeats depend on monotonic wall time, not catch-up physics frames.
# A delayed emulator frame cannot turn a quick click into two steps.
func _touch_repeat_due(now: int) -> bool:
	if _touch_repeat_at==0:
		_touch_repeat_at=now+TOUCH_REPEAT_DELAY_MS
		return false
	if now<_touch_repeat_at:
		return false
	_touch_repeat_at=now+TOUCH_REPEAT_INTERVAL_MS
	return true

func _mobile_pad_input(event: InputEvent) -> bool:
	# Godot can synthesize a touch from a mouse or a mouse from a touch.
	# Process only the originating pointer event, in either direction.
	if (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton) and event.device==InputEvent.DEVICE_ID_EMULATION:
		return true
	var finger := -1
	var pt: Vector2
	var down := false
	var drag := false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger=event.index
		pt=event.position-position
		drag=event is InputEventScreenDrag
		down=drag or event.pressed
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==InputEvent.DEVICE_ID_EMULATION:
			return true
		pt=event.position-position
		down=event.pressed
	else:
		return false
	var button := _mobile_hit(pt)
	var prior: int=touches.get(finger,-1)
	if not down:
		touches.erase(finger)
		_mobile_move_fingers.erase(finger)
		if prior in [0,1]:
			_sync_touch_horizontal()
		# Destructive and utility actions require a clean press and release.
		if prior==button and button>=5:
			match button:
				5:
					if not paused and game.phase==Rules.Phase.FALLING:
						game.drop()
				6:
					if game.phase not in [Rules.Phase.LOST,Rules.Phase.WON]:
						_clear_virtual_touches()
						horizontal=0
						repeat_ticks=0
						paused=not paused
				7: restart()
				8: _request_exit()
				9:
					if paused:
						_clear_virtual_touches()
						horizontal=0
						repeat_ticks=0
						pad_editor.open()
						queue_redraw()
						_sync_mobile_draw_layers(true)
		return true
	if drag:
		if not _mobile_move_fingers.has(finger):
			if prior!=button:
				touches.erase(finger)
			return true
		# A movement finger can slide between directions but never rotate,
		# drop, pause or restart, even when it crosses those hit areas.
		button=button if button in [0,1,2] else -1
		if prior!=button:
			if button<0:
				touches.erase(finger)
			else:
				touches[finger]=button
			if prior in [0,1] or button in [0,1]:
				_sync_touch_horizontal()
		return true
	if button<0 or prior==button:
		return true
	touches[finger]=button
	if button in [0,1,2]:
		_mobile_move_fingers[finger]=true
		if button!=2:
			_sync_touch_horizontal()
	elif button in [3,4] and not paused and game.phase==Rules.Phase.FALLING:
		game.rotate(-1 if button==3 else 1)
	return true

func _pad_input(event: InputEvent) -> bool:
	if not using_pad:
		return false
	if mobile_layout:
		return _mobile_pad_input(event)
	var finger := -1
	var pt: Vector2
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		finger=event.index
		pt=event.position-position
		if event is InputEventScreenTouch and not event.pressed:
			touches.erase(finger)
			return true
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==InputEvent.DEVICE_ID_EMULATION:
			return true
		pt=event.position-position
		if not event.pressed:
			touches.erase(-1)
			return true
	else:
		return false
	var centers := pad_centers()
	var button := -1
	for i in centers.size():
		if Rect2(centers[i]-Vector2.ONE*(_pad_size*0.55),Vector2.ONE*(_pad_size*1.1)).has_point(pt):
			button=i
			break
	if not event is InputEventScreenDrag and (paused or game.phase in [Rules.Phase.LOST, Rules.Phase.WON]):
		var board_pt := _board_to_local(pt)
		if Rect2(73,114,30,28).has_point(board_pt):
			button=6 if paused else 7
		elif Rect2(111,114,30,28).has_point(board_pt):
			button=8
	if touches.get(finger,-1)==button:
		return true
	touches.erase(finger)
	if button<0 or (event is InputEventScreenDrag and button>=3):
		return true
	touches[finger]=button
	match button:
		6: paused=not paused if game.phase not in [Rules.Phase.LOST,Rules.Phase.WON] else false
		7: restart()
		8: _request_exit()
		_:
			if not paused:
				match button:
					0,1:
						horizontal=button*2-1
						game.move(Vector2i(horizontal,0))
						repeat_ticks=0
					3,4: game.rotate(-1 if button==3 else 1)
					5: game.drop()
	return true

func _draw_pad(canvas: CanvasItem=null) -> void:
	var target:CanvasItem=canvas if canvas!=null else self
	if not using_pad:
		return
	if mobile_layout and (paused or game.phase in [Rules.Phase.LOST,Rules.Phase.WON]):
		return
	var centers := pad_centers()
	for i in centers.size():
		var pressed := touches.values().has(i)
		var base_size := _pad_button_size(i)
		var size := Vector2.ONE*(base_size*0.89 if pressed else base_size)
		target.draw_texture_rect_region(PAD,Rect2(centers[i]-size/2,size),Rect2(i*216,0,216,216),UI.ICE if pressed else Color.WHITE)

var _windowed_size := Vector2i.ZERO
var _windowed_position := Vector2i.ZERO
var _windowed_mode := Window.MODE_WINDOWED

func _apply_window_mode() -> void:
	if mobile_layout or DisplayServer.get_name()=="headless":
		return
	var window := get_window()
	window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	var active := window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	if title.fullscreen and not active:
		_windowed_size=window.size
		_windowed_position=window.position
		_windowed_mode=window.mode
		window.mode=Window.MODE_FULLSCREEN
	elif not title.fullscreen and active:
		window.mode=Window.MODE_WINDOWED
		_restore_windowed.call_deferred()

func _restore_windowed() -> void:
	if title.fullscreen:
		return
	var window := get_window()
	if _windowed_mode==Window.MODE_MAXIMIZED:
		window.mode=Window.MODE_MAXIMIZED
	elif _windowed_size.x>0:
		window.size=_windowed_size
		window.position=_windowed_position

func _apply_preferences() -> void:
	_apply_window_mode()
	_music.volume_linear = _music_gain()
	for voice in _voices:
		voice.volume_linear = title.fx_gain/100.0
	_save_progress()

var switching := false
var gate := ColorRect.new()
var gate_material := ShaderMaterial.new()

func _setup_gate() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	layer.name = "GemTransition"
	add_child(layer)
	layer.add_child(gate)
	gate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_material.shader = preload("res://jewel_gate.gdshader")
	gate_material.set_shader_parameter("gate_extent",Vector2(get_window().content_scale_size))
	gate.material = gate_material
	gate.hide()

func _gate_phase(value: float) -> void:
	gate_material.set_shader_parameter("phase",value)

func _transition(back: bool, assisted_resume := false) -> void:
	if switching:
		return
	switching = true
	_stop_haptic()
	_clear_virtual_touches()
	gate_material.set_shader_parameter("returning",back)
	gate_material.set_shader_parameter("vertical_retry",not back and screen==Screen.PLAY)
	_gate_phase(0)
	gate.show()
	var tween := create_tween()
	tween.tween_method(_gate_phase,0.0,0.5,0.49)
	await tween.finished
	if back:
		_return_home()
	elif assisted_resume:
		_resume_hidden_continue()
	else:
		_reset_round()
	_layout()
	queue_redraw()
	await get_tree().process_frame
	if not back:
		await meteor.warm_burst_shader()
	tween = create_tween()
	tween.tween_method(_gate_phase,0.5,1.0,0.49)
	await tween.finished
	gate.hide()
	switching = false

func _update_records() -> void:
	title.mode_bests = [records[1],records[0]]
	title.best = maxi(records[0],records[1])
	title.queue_redraw()

func _profile_path() -> String:
	return _qa_path if "--qa-profile" in OS.get_cmdline_user_args() else SAVE_PATH


func _ready() -> void:
	if not mobile_layout and not OS.has_feature("web") and DisplayServer.get_name()!="headless":
		# Native desktop cursor: tilted triangular-cut diamond, exact tip hotspot.
		Input.set_custom_mouse_cursor(preload("res://assets/branding/jewel-cursor.svg").get_image(),Input.CURSOR_ARROW,Vector2(4,3))
	Input.joy_connection_changed.connect(_joy_connection_changed)
	if DisplayServer.get_name()!="headless":
		get_window().focus_exited.connect(_window_focus_changed.bind(false))
		get_window().focus_entered.connect(_window_focus_changed.bind(true))
	var settings := ConfigFile.new()
	var loaded := settings.load(_profile_path())
	if loaded==ERR_FILE_NOT_FOUND and _profile_path()==SAVE_PATH:
		var folder := OS.get_user_data_dir().get_base_dir()
		for previous in ["Prism Fall","Magic Jewelry Remake"]:
			loaded=settings.load(folder.path_join(previous).path_join("prism_classic.cfg"))
			if loaded==OK:
				break
	if loaded == OK:
		ui.language = clampi(int(settings.get_value("display","locale",0)),0,UI.WORDS.size()-1)
		records = [int(settings.get_value("records", "expedition", 0)),
			int(settings.get_value("records", "endless", 0))]
		muted = bool(settings.get_value("audio", "muted", false))
	title.music_gain=clampi(int(settings.get_value("audio","music",80)),0,100)
	title.fx_gain=clampi(int(settings.get_value("audio","effects",80)),0,100)
	title.pad_mode=clampi(int(settings.get_value("display","pad",0)),0,2)
	title.background_mode=clampi(int(settings.get_value("display","background",0)),0,3)
	pad_editor.load_profiles(settings.get_value("touch_layout","profiles",{}))
	title.fullscreen=not mobile_layout and bool(settings.get_value("display","fullscreen",false))
	title.preferences.connect(_apply_preferences)
	get_window().title="宝石方块重制版 Magic Jewelry"
	get_window().content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	title.name = "Title"
	title.ui = ui
	title.chosen.connect(_choose)
	title.locale_changed.connect(_change_language)
	title.mute_changed.connect(_toggle_sound)
	title.pad_layout_requested.connect(_open_title_pad_editor)
	title.muted = muted
	_update_records()
	add_child(title)
	_title_pad_preview.name="TitlePadPreview"
	_title_pad_preview.z_index=30
	_title_pad_preview.hide()
	_title_pad_preview.draw.connect(_draw_title_pad_preview)
	add_child(_title_pad_preview)
	_setup_mobile_backdrop()
	_setup_gate()
	_setup_continue_logo()
	add_child(_music)
	add_child(_music_out)
	_music.volume_linear=_music_gain()
	_music_out.volume_linear=0.0
	for i in range(4):
		var player := AudioStreamPlayer.new()
		if OS.has_feature("web"):
			player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.volume_linear=title.fx_gain/100.0
		add_child(player)
		_voices.append(player)
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sky.name = "Harbor"
	sky.z_index = -1
	add_child(sky)
	sky.set_physics_process(false)
	sky.paint.set_shader_parameter("field_origin",FIELD)
	sky.paint.set_shader_parameter("field_end",FIELD+Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL)
	sky.paint.set_shader_parameter("cell_size",float(CELL))
	sky.set_layers(false,false)
	sky.hide()
	_setup_mobile_draw_layers()
	game.effect.connect(_effect)
	game.reset(1)
	_sync_music()
	_layout()
	_apply_window_mode.call_deferred()


func _exit_tree() -> void:
	if not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name()!="headless":
		Input.set_custom_mouse_cursor(null,Input.CURSOR_ARROW)
	_stop_haptic()
	_stop_music(true)
	for voice in _voices:
		voice.stop()
		voice.stream = null


func _haptic_profile(cue: StringName, chain: int, combo: int, magic: bool) -> Vector3:
	# Ordinary movement, landing, single isolated clears and menu input are silent.
	if cue==&"clear" and (chain>=2 or combo>=2 or magic):
		var intensity := clampf(0.32+0.10*float(maxi(chain-2,combo-2))+(0.20 if magic else 0.0),0.32,0.76)
		return Vector3(intensity,intensity*0.72,minf(0.24,0.11+0.025*float(maxi(chain,combo))))
	if cue==&"stage":
		return Vector3(0.68,0.46,0.20)
	if cue==&"win":
		return Vector3(0.72,0.50,0.24)
	return Vector3.ZERO

func _stop_haptic() -> void:
	if _joy_device>=0 and Input.get_connected_joypads().has(_joy_device):
		Input.stop_joy_vibration(_joy_device)

func _gamepad_feedback(cue: StringName) -> void:
	if paused or _backgrounded or switching or screen!=Screen.PLAY or not _last_gamepad or _joy_device<0 or not Input.get_connected_joypads().has(_joy_device):
		return
	var profile := _haptic_profile(cue,game.chain,game.combo,game._magic_lock)
	if profile.z>0.0:
		Input.start_joy_vibration(_joy_device,profile.x,profile.y,profile.z)

func _effect(cue: StringName) -> void:
	last_cue = cue
	_gamepad_feedback(cue)
	meteor.on_event(cue, game.chain, game.marked.size())
	if cue == &"stage":
		stage_banner = 75
		_sync_harbor()
		_sync_music()
	if cue == &"win" or cue == &"end":
		_save_progress()
	if muted or _backgrounded or not EFFECTS.has(cue):
		return
	var voice := _voices[_voice_index]
	_voice_index = (_voice_index + 1) % _voices.size()
	voice.stream = EFFECTS[cue]
	voice.play()


func _music_gain() -> float:
	return title.music_output_gain()

func _apply_audio_pause() -> void:
	var halted := paused or _backgrounded
	_music.stream_paused=halted
	_music_out.stream_paused=halted
	if _music_fade and _music_fade.is_valid():
		if halted:
			_music_fade.pause()
		else:
			_music_fade.play()
	for voice in _voices:
		voice.stream_paused=halted
	title.set_background_audio_paused(_backgrounded)

func _cancel_music_fade() -> void:
	if _music_fade and _music_fade.is_valid():
		_music_fade.kill()
	_music_fade=null

func _stop_music(clear: bool) -> void:
	_cancel_music_fade()
	for voice in [_music,_music_out]:
		voice.stop()
		voice.stream_paused=false
		if clear:
			voice.stream=null
	_music_out.volume_linear=0.0
	_music.volume_linear=_music_gain()

func _loop_stream(slot: int) -> AudioStreamOggVorbis:
	var loop := TRACKS[slot].duplicate() as AudioStreamOggVorbis
	loop.loop=true
	loop.loop_offset=0.0
	return loop

func _crossfade_music(wanted: int) -> void:
	_cancel_music_fade()
	# Retain the more audible player if a second change interrupts the fade.
	if _music_out.playing and _music_out.volume_linear>_music.volume_linear:
		var prior := _music
		_music=_music_out
		_music_out=prior
	var spare := _music_out
	_music_out=_music
	_music=spare
	_music.stop()
	_music.bus=_music_out.bus
	_music.stream=_loop_stream(wanted)
	_music.stream_paused=false
	_music.volume_linear=0.0
	_music.play()
	var start_gain := _music_out.volume_linear
	_music_fade=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_music_fade.tween_property(_music_out,"volume_linear",0.0,MUSIC_FADE_SECONDS).from(start_gain)
	_music_fade.tween_property(_music,"volume_linear",_music_gain(),MUSIC_FADE_SECONDS).from(0.0)
	_music_fade.chain().tween_callback(func() -> void:
		_music_out.stop()
		_music_out.stream=null
	)
	_apply_audio_pause()

func _sync_music() -> void:
	if muted or screen != Screen.PLAY:
		for voice in _voices:
			voice.stop()
	if screen != Screen.PLAY:
		_stop_music(true)
		_slot=-1
		return
	var wanted := game.track_index()
	if muted:
		_stop_music(false)
		if wanted!=_slot or _music.stream==null:
			_music.stream=_loop_stream(wanted)
		_slot=wanted
		return
	if wanted!=_slot:
		if _slot>=0 and _music.playing:
			_crossfade_music(wanted)
		else:
			_stop_music(true)
			_music.stream=_loop_stream(wanted)
			_music.play()
		_slot=wanted
	elif not _music.playing:
		_stop_music(false)
		if _music.stream==null:
			_music.stream=_loop_stream(wanted)
		_music.play()
	_apply_audio_pause()


func _save_progress() -> void:
	if screen == Screen.PLAY and not _continued_run:
		var index := 0 if game.expedition else 1
		records[index] = maxi(records[index], game.score)
		_update_records()
	var settings := ConfigFile.new()
	settings.set_value("records", "expedition", records[0])
	settings.set_value("records", "endless", records[1])
	settings.set_value("audio", "muted", muted)
	settings.set_value("display","pad",title.pad_mode)
	settings.set_value("display","background",title.background_mode)
	settings.set_value("display","fullscreen",title.fullscreen)
	settings.set_value("audio","music",title.music_gain)
	settings.set_value("audio","effects",title.fx_gain)
	settings.set_value("display","locale",ui.language)
	settings.set_value("touch_layout","profiles",pad_editor.saved)
	var result := settings.save(_profile_path())
	if result != OK:
		push_warning("Magic Jewelry could not save progress: %s" % error_string(result))


func _window_focus_changed(focused: bool) -> void:
	_window_focus_lost=not focused
	_refresh_background_state()

func _process(_delta: float) -> void:
	# Windows can minimize without delivering an application focus notification.
	if DisplayServer.get_name()!="headless":
		var minimized := get_window().mode==Window.MODE_MINIMIZED
		if minimized!=_window_minimized:
			_window_minimized=minimized
			_refresh_background_state()

func _refresh_background_state() -> void:
	var background := _focus_lost or _app_suspended or _window_focus_lost or _window_minimized
	if background==_backgrounded:
		return
	_backgrounded=background
	if background:
		_clear_joypad()
		_continue_ctrl_down=false
		_continue_right_down=false
		_continue_enter_down=false
		if _continue_pending:
			_continue_released=true
		_clear_virtual_touches()
		if screen==Screen.PLAY and game.phase in [Rules.Phase.FALLING,Rules.Phase.CLEARING,Rules.Phase.REWARD]:
			paused=true
	if is_node_ready():
		_apply_audio_pause()
		sky.pause_palette(paused or _backgrounded)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_stop_haptic()
			_save_progress()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_focus_lost=true
			_refresh_background_state()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focus_lost=false
			_refresh_background_state()
		NOTIFICATION_APPLICATION_PAUSED:
			_app_suspended=true
			_refresh_background_state()
		NOTIFICATION_APPLICATION_RESUMED:
			_app_suspended=false
			_refresh_background_state()


func _setup_continue_logo() -> void:
	var layer:=CanvasLayer.new()
	layer.layer=49
	layer.name="HiddenContinue"
	add_child(layer)
	layer.add_child(_continue_logo)
	_continue_logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_continue_logo.color=Color.BLACK
	_continue_logo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var group:=VBoxContainer.new()
	group.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_continue_logo.add_child(group)
	group.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	group.offset_left=-108
	group.offset_top=-36
	group.offset_right=108
	group.offset_bottom=36
	group.alignment=BoxContainer.ALIGNMENT_CENTER
	group.add_theme_constant_override("separation",10)
	var brand:=Label.new()
	brand.text="RCM"
	brand.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size",40)
	brand.add_theme_color_override("font_color",Color("ffe4a3"))
	brand.mouse_filter=Control.MOUSE_FILTER_IGNORE
	group.add_child(brand)
	var hint:=Label.new()
	hint.text="PUSH START"
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size",11)
	hint.add_theme_color_override("font_color",Color("e0e6f8"))
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	group.add_child(hint)
	_continue_logo.hide()


func _can_hidden_continue() -> bool:
	return screen==Screen.PLAY and not switching and not _continue_pending and not game.expedition and game.phase==Rules.Phase.LOST and game.ticks>=182


func _show_hidden_continue(source: ContinueSource) -> void:
	if not _can_hidden_continue():
		return
	# Commit only the legitimately earned score before entering the secret.
	_save_progress()
	_continue_pending=true
	_continue_source=source
	_continue_released=false
	_continue_back_pending=false
	_stop_haptic()
	_clear_virtual_touches()
	horizontal=0
	repeat_ticks=0
	paused=true
	_stop_music(true)
	_slot=-1
	for voice in _voices:
		voice.stop()
	sky.hide()
	_continue_logo.show()
	_sync_mobile_draw_layers(true)
	queue_redraw()


func _clear_continue_screen() -> void:
	_continue_pending=false
	_continue_source=ContinueSource.NONE
	_continue_released=false
	_continue_back_pending=false
	_continue_logo.hide()


func _resume_hidden_continue() -> void:
	if not _continue_pending or not game.continue_after_loss():
		return
	_continued_run=true
	_clear_continue_screen()
	_stop_haptic()
	meteor.reset()
	_score_impact_ticks=0
	_chain_display_best=game.best_chain
	_chain_impact_ticks=0
	_magic_blink_ticks=0
	stage_banner=0
	_clear_virtual_touches()
	horizontal=0
	repeat_ticks=0
	paused=_backgrounded
	_sync_harbor(true)
	_sync_music()
	_sync_mobile_draw_layers(true)
	queue_redraw()


func _handle_continue_keyboard(event: InputEventKey) -> bool:
	if event.device==InputEvent.DEVICE_ID_EMULATION:
		return _continue_pending
	var key:=event.keycode
	var enter:=key in [KEY_ENTER,KEY_KP_ENTER]
	if key==KEY_RIGHT:
		_continue_right_down=event.pressed
	if enter:
		_continue_enter_down=event.pressed
	_continue_ctrl_down=event.pressed if key==KEY_CTRL else event.ctrl_pressed
	if _continue_pending:
		if _continue_source==ContinueSource.KEYBOARD:
			if not _continue_released:
				_continue_released=not (_continue_ctrl_down or _continue_right_down or _continue_enter_down)
			elif event.pressed and not event.echo and not switching:
				if enter and not _continue_ctrl_down and not _continue_right_down:
					_transition(false,true)
				elif key==KEY_ESCAPE:
					_show_menu()
		return true
	if enter and event.pressed and not event.echo and _continue_ctrl_down and _continue_right_down and _can_hidden_continue():
		_show_hidden_continue(ContinueSource.KEYBOARD)
		return true
	return false


func restart() -> void:
	# Every public retry route uses the very same diamond scene transition.
	if screen==Screen.PLAY and not switching:
		_transition(false)

func _reset_round() -> void:
	if pad_editor.active:
		pad_editor.finish(false)
	_stop_haptic()
	_score_impact_ticks=0
	_chain_display_best=0
	_chain_impact_ticks=0
	_magic_blink_ticks=0
	_clear_virtual_touches()
	title.reset_view()
	title.hide()
	meteor.reset()
	if screen == Screen.PLAY:
		_save_progress()
	_clear_continue_screen()
	_continued_run=false
	var expedition: bool = game.expedition if screen == Screen.PLAY else selection == 1
	game.reset(Time.get_ticks_usec(), [], expedition)
	_stop_music(true)
	_slot = -1
	screen = Screen.PLAY
	_sync_harbor(true)
	paused = _backgrounded
	_sync_music()
	horizontal = 0
	repeat_ticks = 0
	stage_banner = 0
	queue_redraw()
	_sync_mobile_draw_layers(true)


func _request_exit() -> void:
	if switching or screen != Screen.PLAY:
		return
	if paused or game.phase in [Rules.Phase.LOST, Rules.Phase.WON]:
		_show_menu()
	else:
		_clear_virtual_touches()
		horizontal = 0
		repeat_ticks = 0
		paused = true
		queue_redraw()


func _show_menu() -> void:
	_transition(true)

func _return_home() -> void:
	if pad_editor.active:
		pad_editor.finish(false)
	_stop_haptic()
	_score_impact_ticks=0
	_chain_display_best=0
	_chain_impact_ticks=0
	_magic_blink_ticks=0
	meteor.reset()
	_save_progress()
	_clear_continue_screen()
	_continued_run=false
	screen = Screen.MENU
	_sync_harbor(true)
	title.reset_view()
	_sync_mobile_draw_layers(true)
	title.best = maxi(records[0],records[1])
	_sync_music()
	paused = false


func _choose(index: int) -> void:
	selection = index
	if index in [0,1]:
		_transition(false)
	elif index==6:
		_save_progress()
		get_tree().quit()

func _change_language(index: int) -> void:
	ui.language = index
	_save_progress()
	queue_redraw()

func _toggle_sound() -> void:
	muted = not muted
	title.muted = muted
	_sync_music()
	_save_progress()
	title.queue_redraw()

func _clear_joypad() -> void:
	_stop_haptic()
	_joy_device=-1
	_joy_buttons.clear()
	_joy_axis=Vector2i.ZERO
	_continue_back_pending=false
	if _continue_pending and _continue_source==ContinueSource.PAD:
		_continue_released=true

func _joy_connection_changed(device: int, connected: bool) -> void:
	if not connected and device==_joy_device:
		_clear_joypad()
		_last_gamepad=false
		queue_redraw()

func _joy_direction() -> Vector2i:
	var dpad := Vector2i(int(_joy_buttons.has(JOY_BUTTON_DPAD_RIGHT))-int(_joy_buttons.has(JOY_BUTTON_DPAD_LEFT)),int(_joy_buttons.has(JOY_BUTTON_DPAD_DOWN))-int(_joy_buttons.has(JOY_BUTTON_DPAD_UP)))
	return Vector2i(dpad.x if dpad.x!=0 else _joy_axis.x,dpad.y if dpad.y!=0 else _joy_axis.y)

func _joy_sign(value: float, previous: int) -> int:
	if value>=JOY_PRESS:
		return 1
	if value<=-JOY_PRESS:
		return -1
	return previous if value*previous>JOY_RELEASE else 0

func _joy_key(code: Key, reverse := false) -> void:
	if switching:
		return
	var ev := InputEventKey.new()
	ev.device=InputEvent.DEVICE_ID_EMULATION
	ev.keycode=code
	ev.pressed=true
	ev.shift_pressed=reverse
	_unhandled_input(ev)

func _joy_button_action(button: int) -> void:
	if screen!=Screen.PLAY:
		match button:
			JOY_BUTTON_A, JOY_BUTTON_START: _joy_key(KEY_ENTER)
			JOY_BUTTON_B, JOY_BUTTON_BACK: _joy_key(KEY_ESCAPE)
		return
	match button:
		JOY_BUTTON_START: _joy_key(KEY_P)
		JOY_BUTTON_BACK: _joy_key(KEY_ESCAPE)
		JOY_BUTTON_Y: _joy_key(KEY_R)
		JOY_BUTTON_A:
			if paused or game.phase in [Rules.Phase.LOST,Rules.Phase.WON]:
				_joy_key(KEY_ENTER)
			else:
				_joy_key(KEY_Z)
		JOY_BUTTON_B:
			if paused or game.phase in [Rules.Phase.LOST,Rules.Phase.WON]:
				_joy_key(KEY_ESCAPE)
			else:
				_joy_key(KEY_Z,true)
		JOY_BUTTON_X: _joy_key(KEY_SPACE)
		JOY_BUTTON_LEFT_SHOULDER: _joy_key(KEY_Z,true)
		JOY_BUTTON_RIGHT_SHOULDER: _joy_key(KEY_Z)

func _handle_joypad(event: InputEvent) -> bool:
	if not (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return false
	if event is InputEventJoypadMotion and event.axis not in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		return true
	var active: bool = event.pressed if event is InputEventJoypadButton else absf(event.axis_value)>=JOY_PRESS
	if _joy_device<0:
		if not active:
			return true
		_joy_device=event.device
	if event.device!=_joy_device:
		return true
	if active and not _last_gamepad:
		_last_gamepad=true
		queue_redraw()
	var before := _joy_direction()
	var newly_pressed:=false
	var released:=false
	var button: int=-1
	if event is InputEventJoypadButton:
		button=event.button_index
		var was_pressed := _joy_buttons.has(button)
		newly_pressed=event.pressed and not was_pressed
		released=not event.pressed and was_pressed
		if event.pressed:
			_joy_buttons[button]=true
		else:
			_joy_buttons.erase(button)
	else:
		if event.axis==JOY_AXIS_LEFT_X:
			_joy_axis.x=_joy_sign(event.axis_value,_joy_axis.x)
		else:
			_joy_axis.y=_joy_sign(event.axis_value,_joy_axis.y)
	var after := _joy_direction()
	# While the secret screen is visible, a held Start cannot skip it.
	if _continue_pending:
		if _continue_source==ContinueSource.PAD:
			if not _continue_released:
				_continue_released=not _joy_buttons.has(JOY_BUTTON_BACK) and not _joy_buttons.has(JOY_BUTTON_START) and after.x==0
			elif newly_pressed and not switching:
				if button==JOY_BUTTON_START and not _joy_buttons.has(JOY_BUTTON_BACK) and after.x==0:
					_transition(false,true)
				elif button==JOY_BUTTON_B:
					_show_menu()
		return true
	if _can_hidden_continue():
		# Back normally exits from a lost game. Defer its action until
		# release so the original Select+Right+Start chord is possible.
		if button==JOY_BUTTON_BACK:
			if newly_pressed:
				_continue_back_pending=true
			elif released and _continue_back_pending:
				_continue_back_pending=false
				_request_exit()
			return true
		if button==JOY_BUTTON_START and newly_pressed and _joy_buttons.has(JOY_BUTTON_BACK) and after.x>0:
			_show_hidden_continue(ContinueSource.PAD)
			return true
	if newly_pressed and button not in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
		_joy_button_action(button)
	# Directional movement is edge-triggered; held left/right and down share
	# the same board repeat/soft-drop logic as the keyboard and touch pad.
	if after.x!=0 and after.x!=before.x:
		_joy_key(KEY_LEFT if after.x<0 else KEY_RIGHT)
	if after.y!=0 and after.y!=before.y:
		_joy_key(KEY_UP if after.y<0 else KEY_DOWN)
	return true

func _open_title_pad_editor() -> void:
	if not mobile_layout or screen!=Screen.MENU or switching:
		return
	_clear_virtual_touches()
	_layout()
	pad_editor.open()
	_title_pad_preview.visible=pad_editor.active
	_title_pad_preview.queue_redraw()

func _draw_title_pad_preview() -> void:
	if not pad_editor.active or screen!=Screen.MENU:
		return
	var target:=_title_pad_preview
	target.draw_set_transform(Vector2.ZERO)
	target.draw_rect(Rect2(-position,Vector2(get_window().content_scale_size)),Color("17102b"))
	_board_draw_transform(target)
	var field:=Rect2(FIELD,Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL)
	target.draw_rect(field.grow(5.0),Color("9d4b84"))
	target.draw_rect(field.grow(3.0),UI.GOLD,false,1.0,true)
	target.draw_rect(field,Color("08060e"))
	for row in range(1,Rules.HEIGHT):
		var y:=field.position.y+row*CELL
		target.draw_line(Vector2(field.position.x,y),Vector2(field.end.x,y),Color("39283f"),0.6,true)
	pad_editor.draw(target,ui.language,get_window().content_scale_size)

func _unhandled_input(event: InputEvent) -> void:
	if _backgrounded:
		return
	if pad_editor.active:
		var command := pad_editor.input_event(event)
		if command in ["save","cancel"]:
			pad_editor.finish(command=="save")
			_title_pad_preview.hide()
			_clear_virtual_touches()
			if command=="save":
				_save_progress()
		queue_redraw()
		_title_pad_preview.queue_redraw()
		_sync_mobile_draw_layers()
		return
	if _handle_joypad(event):
		return
	if event is InputEventKey and _handle_continue_keyboard(event):
		return
	if _continue_pending:
		return
	if event.device!=InputEvent.DEVICE_ID_EMULATION and ((event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		if _last_gamepad:
			_last_gamepad=false
			queue_redraw()
	if not mobile_layout and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F11 or (event.alt_pressed and event.keycode in [KEY_ENTER,KEY_KP_ENTER]):
			title.fullscreen=not title.fullscreen
			_apply_preferences()
			title.queue_redraw()
			get_viewport().set_input_as_handled()
			return
	if switching:
		return
	if screen!=Screen.PLAY:
		title.handle(event)
		return
	if _pad_input(event):
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.keycode
	if key==KEY_M:
		_toggle_sound()
		return
	if key == KEY_ESCAPE:
		_request_exit()
		return
	if key == KEY_R:
		restart()
		return
	if game.phase == Rules.Phase.LOST or game.phase == Rules.Phase.WON:
		if key == KEY_ENTER:
			_show_menu()
		return
	if key in [KEY_P, KEY_ENTER]:
		paused = not paused
		return
	if paused:
		return
	match key:
		KEY_LEFT, KEY_RIGHT:
			horizontal = -1 if key == KEY_LEFT else 1
			game.move(Vector2i(horizontal, 0))
			repeat_ticks = 0
		KEY_UP, KEY_X, KEY_Z: game.rotate(-1 if event.shift_pressed else 1)
		KEY_SPACE: game.drop()


func _physics_process(_delta: float) -> void:
	if _mobile_layers.is_empty() or _mobile_layout_signature!=[get_window().size,screen,title.pad_mode]:
		_layout()
	if switching or _continue_pending:
		return
	clock += 1
	var state:=[screen,game.speed_index,paused,_backgrounded,wide,title.background_mode]
	if _mobile_layers.is_empty() or _mobile_harbor_signature!=state:
		_mobile_harbor_signature=state
		_sync_harbor()
	if screen == Screen.PLAY and not _backgrounded:
		# Ambient animals remain alive during a manual pause. Score effects do not.
		sky.advance_landmarks(_delta)
		if not paused:
			meteor.advance()
	if _mobile_layers.is_empty():
		queue_redraw()
	if screen != Screen.PLAY or paused or _backgrounded:
		_sync_mobile_draw_layers()
		return
	stage_banner = maxi(0, stage_banner - 1)
	var joy := _joy_direction()
	var held := int(Input.is_key_pressed(KEY_RIGHT) or touches.values().has(1) or joy.x>0) - int(Input.is_key_pressed(KEY_LEFT) or touches.values().has(0) or joy.x<0)
	if game.phase!=Rules.Phase.FALLING or held == 0 or held != horizontal:
		repeat_ticks = 0
	else:
		repeat_ticks += 1
		var touch_repeat := mobile_layout and (touches.values().has(0) or touches.values().has(1))
		var fire := _touch_repeat_due(Time.get_ticks_msec()) if touch_repeat else repeat_ticks%8==0
		if fire:
			game.move(Vector2i(held, 0))
	horizontal = held
	_score_impact_ticks=maxi(0,_score_impact_ticks-1)
	_chain_impact_ticks=maxi(0,_chain_impact_ticks-1)
	# The rule engine records a best immediately; the HUD joins it on the same
	# credit tick as the score. Check the tick, even if the score wraps to itself.
	var merge_chain:=game.phase==Rules.Phase.CLEARING and game.ticks==Rules.CLEAR_TICKS-2
	var was_magic:=game.phase==Rules.Phase.FALLING and game.active.has(Rules.MAGIC)
	var before_score: int=game.score
	game.step(Input.is_key_pressed(KEY_DOWN) or touches.values().has(2) or joy.y>0)
	if game.phase==Rules.Phase.FALLING and game.active.has(Rules.MAGIC):
		_magic_blink_ticks=(_magic_blink_ticks+1)%16 if was_magic else 0
	else:
		_magic_blink_ticks=0
	if game.score!=before_score:
		_score_impact_ticks=SCORE_IMPACT_TICKS
	if merge_chain and game.best_chain>_chain_display_best:
		_chain_display_best=game.best_chain
		if game.chain>1:
			_chain_impact_ticks=CHAIN_IMPACT_TICKS
	if not _continued_run and game.score > records[0 if game.expedition else 1]:
		_save_progress()
	_sync_mobile_draw_layers()


func _sync_harbor(immediate := false) -> void:
	var playing := screen == Screen.PLAY
	sky.visible = playing
	title.visible = not playing
	var theme_index := game.speed_index%8 if playing else 0
	if immediate or not playing:
		if sky.palette!=theme_index or immediate:
			sky.palette=theme_index
	elif sky.palette!=theme_index:
		sky.blend_palette(theme_index)
	# Use exactly the same selection as _sync_music(), even when audio is muted.
	sky.sync_landmark(game.track_index() if playing else 0,immediate,title.background_mode-1 if playing else -1)
	sky.pause_palette(paused or _backgrounded)
	var show_hud := playing and not _portrait_play()
	if sky.labels.visible!=show_hud or sky.paint.get_shader_parameter("with_board")!=playing:
		sky.set_layers(playing,show_hud)

func _portrait_panel(tex: Texture2D, x: float, y: float, w: float, canvas: CanvasItem=null) -> float:
	var target:CanvasItem=canvas if canvas!=null else self
	# Use one uniform scale for each original panel; never stretch its art.
	var h := w*tex.get_height()/float(tex.get_width())
	ui.sprite(target,tex,x,y,w,h)
	return h

func _score_destination() -> Vector2:
	if _portrait_play():
		var panel_h := 80.0*UI.CHAIN.get_height()/float(UI.CHAIN.get_width())
		return Vector2(5.0+(_portrait_width-10.0)/6.0,_portrait_top+4.0+panel_h*0.70)
	return Vector2(223.0,24.0)

func _score_origin() -> Vector2:
	var sum := Vector2.ZERO
	for index in game.marked:
		var row := floori(float(index)/Rules.WIDTH)
		if row>=Rules.HEIGHT:
			row-=Rules.HEIGHT+2
		sum+=FIELD+Vector2(float(index%Rules.WIDTH)+0.5,float(maxi(0,row))+0.5)*CELL
	var point := sum/float(maxi(1,game.marked.size())) if not game.marked.is_empty() else FIELD+Vector2(48,104)
	point.x=clampf(point.x,FIELD.x+24,FIELD.x+Rules.WIDTH*CELL-24)
	point.y=clampf(point.y,FIELD.y+20,FIELD.y+Rules.HEIGHT*CELL-14)
	return _portrait_origin+(point-FIELD)*_portrait_scale if _portrait_play() else point

func _score_lift_target(origin: Vector2) -> Vector2:
	# Prefer a nearby empty part of the board above the match; a packed board
	# still uses alpha-only glyphs with no opaque rectangle over the gems.
	var point := _board_to_local(origin)
	var z := _portrait_scale if _portrait_play() else 1.0
	var half_w := (float(str(game.pending_score).length())*7.0+9.0)/(2.0*z)+2.0
	var half_h := 7.0/z+1.0
	var best := point-Vector2(0,16.0/z)
	var best_cost := INF
	for lift in [16.0,24.0,32.0,40.0,48.0]:
		for dx in [0.0,8.0,-8.0,16.0,-16.0]:
			var candidate := point+Vector2(dx,-lift)/z
			candidate.x=clampf(candidate.x,FIELD.x+half_w,FIELD.x+Rules.WIDTH*CELL-half_w)
			candidate.y=clampf(candidate.y,FIELD.y+half_h+3.0,FIELD.y+Rules.HEIGHT*CELL-half_h)
			var occupied := 0
			for y in range(maxi(0,floori((candidate.y-half_h-FIELD.y)/CELL)),mini(Rules.HEIGHT,ceili((candidate.y+half_h-FIELD.y)/CELL))):
				for x in range(maxi(0,floori((candidate.x-half_w-FIELD.x)/CELL)),mini(Rules.WIDTH,ceili((candidate.x+half_w-FIELD.x)/CELL))):
					if game.value_at(x,y)>0:
						occupied+=1
			var cost := 32.0*float(occupied)+candidate.distance_to(point)
			if cost<best_cost:
				best_cost=cost
				best=candidate
	return _portrait_origin+(best-FIELD)*_portrait_scale if _portrait_play() else best

func _score_path(start: Vector2, end: Vector2, t: float) -> Vector2:
	var direction := 1.0 if end.x>=start.x else -1.0
	var first := start+Vector2(26.0*direction,-20.0)
	var second := end+Vector2(-30.0*direction,30.0)
	var u := 1.0-t
	return start*u*u*u+first*(3.0*u*u*t)+second*(3.0*u*t*t)+end*t*t*t

func _score_digits_height(base: float) -> float:
	var elapsed := 1.0-float(_score_impact_ticks)/SCORE_IMPACT_TICKS
	return base*(1.0+0.15*sin(clampf(elapsed*2.2,0.0,1.0)*PI)*(1.0-elapsed)) if _score_impact_ticks>0 else base

func _score_glyphs(at: Vector2, text: String, h: float, color: Color, alpha: float, canvas: CanvasItem=null) -> void:
	var target:CanvasItem=canvas if canvas!=null else self
	var total := (float(text.length()-1)*h*0.54+h*9.0/13.0)+h*0.9
	var cross := at+Vector2(-total*0.5+h*0.38,0)
	var cross_r := h*0.21
	var digit_x := at.x+h*0.45
	# Translucent tiny offset glow follows the individual glyphs, never a background.
	var halo := Color(color.r,color.g,color.b,alpha*0.16)
	for offset in [Vector2(-0.55,0),Vector2(0.55,0),Vector2(0,-0.55),Vector2(0,0.55)]:
		ui.digits(target,text,digit_x+offset.x,at.y+offset.y,h,halo)
	var ink := color.lerp(Color.WHITE,0.36)
	ink.a=alpha
	ui.digits(target,text,digit_x,at.y,h,ink)
	target.draw_line(cross-Vector2(cross_r,0),cross+Vector2(cross_r,0),ink,maxf(0.35,h*0.085),true)
	target.draw_line(cross-Vector2(0,cross_r),cross+Vector2(0,cross_r),ink,maxf(0.35,h*0.085),true)

func _draw_score_flight(canvas: CanvasItem=null) -> void:
	var drawer:CanvasItem=canvas if canvas!=null else self
	if game.phase!=Rules.Phase.CLEARING or game.ticks>=Rules.CLEAR_TICKS-1:
		return
	var target := _score_destination()
	var tick := float(game.ticks)
	var origin := _score_origin()
	var color := Color("ffd16b") if game.chain<=1 else (Color("80ecff") if game.chain==2 else Color("ff91db"))
	var rise := smoothstep(0.0,16.0,tick)
	var start := _score_lift_target(origin)
	if game.chain>1:
		_draw_chain_flight(drawer,start)
	if game.pending_score<=0:
		return
	var at := origin.lerp(start,rise)
	var flight := clampf((tick-SCORE_LIFT_END)/(float(Rules.CLEAR_TICKS-1)-SCORE_LIFT_END),0.0,1.0)
	var travel := flight*flight*(3.0-2.0*flight)
	var factor := lerpf(0.72,1.0,smoothstep(0.0,12.0,tick))+0.11*sin(PI*clampf(tick/16.0,0.0,1.0))
	var text := str(game.pending_score)
	if flight>0.0:
		at=_score_path(start,target,travel)
		factor=lerpf(1.0,0.35,smoothstep(0.15,1.0,flight))
		# Just one faint typographic echo during flight, without particles or panels.
		var echo_at := _score_path(start,target,maxf(0.0,travel-0.055))
		if echo_at.distance_to(at)>2.0:
			ui.digits(drawer,text,echo_at.x,echo_at.y,12.0*factor,Color(color.r,color.g,color.b,0.10*(1.0-flight)))
	var opacity := lerpf(0.30,0.78,smoothstep(0.0,10.0,tick))*lerpf(1.0,0.49,smoothstep(0.70,1.0,flight))
	_score_glyphs(at,text,13.0*factor,color,opacity,drawer)

func _chain_destination() -> Vector2:
	if _portrait_play():
		var z:=_portrait_hud_scale
		return Vector2(_portrait_width-5.0-73.0*z*0.5,_portrait_origin.y-7.0*_portrait_scale+32.0*z)
	return Vector2(26,89)


func _chain_panel_value() -> int:
	# Non-clearing boards (including hidden continue) always reflect the rules.
	return _chain_display_best if game.phase==Rules.Phase.CLEARING else game.best_chain


func _chain_is_record() -> bool:
	return game.chain>1 and game.chain==game.best_chain and game.best_chain>_chain_display_best


func _chain_color(n: int) -> Color:
	if n>=8: return Color("fff1b0")
	if n>=5: return Color("ff9de0")
	if n>=3: return Color("c2a6ff")
	return Color("84efff")


func _chain_power(n: int) -> float:
	return clampf(float(n-2)/7.0,0.0,1.0)


func _chain_field_rect() -> Rect2:
	var z:=_portrait_scale if _portrait_play() else 1.0
	return Rect2(_portrait_origin if _portrait_play() else FIELD,Vector2(Rules.WIDTH,Rules.HEIGHT)*CELL*z)


func _chain_glyph_height(n: int) -> float:
	var field:=_chain_field_rect()
	var glyphs:=float(str(n).length()+1)
	# Cap extreme chains and narrow landscape/portrait layouts to the field.
	return minf((16.0+_chain_power(n)*12.0),field.size.x*0.66/(glyphs*.54+.15))


func _chain_lift_spot(score_at: Vector2, h: float) -> Vector2:
	var field:=_chain_field_rect()
	var half_w:=maxf(15.0,h*(float(str(game.chain).length()+1)*.27+.1))+2.0
	var top:=field.position.y+h*.7+12.0
	var bottom:=field.end.y-h*.6-4.0
	var above:=score_at.y-h*.62-13.0
	var below:=score_at.y+h*.62+14.0
	var y:=above if above>=top else below
	return Vector2(clampf(score_at.x,field.position.x+half_w,field.end.x-half_w),clampf(y,top,bottom))


func _chain_star(canvas: CanvasItem, at: Vector2, r: float, ink: Color) -> void:
	if r<=0.01 or ink.a<=0.01: return
	canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-r),at+Vector2(r*.21,-r*.21),at+Vector2(r,0),at+Vector2(r*.21,r*.21),at+Vector2(0,r),at+Vector2(-r*.21,r*.21),at+Vector2(-r,0),at+Vector2(-r*.21,-r*.21)]),ink)


func _chain_glyphs(canvas: CanvasItem, at: Vector2, n: int, h: float, alpha: float, color: Color, power: float) -> void:
	var txt:="%s%d"%[char(215),n]
	for offset in [Vector2(-.7,0),Vector2(.7,0),Vector2(0,-.7),Vector2(0,.7)]:
		ui.digits(canvas,txt,at.x+offset.x,at.y+offset.y,h,Color(color.r,color.g,color.b,alpha*(.12+power*.09)))
	if n>=5:
		ui.digits(canvas,txt,at.x+1.2,at.y+1.3,h,Color(1,.32,.63,alpha*.19*power))
	var core:=color.lerp(Color.WHITE,.45)
	core.a=alpha
	ui.digits(canvas,txt,at.x,at.y,h,core)


func _draw_chain_flight(canvas: CanvasItem, score_at: Vector2) -> void:
	var n:=game.chain
	if n<2 or game.phase!=Rules.Phase.CLEARING or game.ticks>=Rules.CLEAR_TICKS-1:
		return
	var color:=_chain_color(n)
	var power:=_chain_power(n)
	var base:=_chain_glyph_height(n)
	var t:=float(game.ticks)/60.0
	var arrival:=float(Rules.CLEAR_TICKS-1)/60.0
	var reveal:=smoothstep(0.0,.13,t)
	var bump:=1.0+(.10+power*.16)*sin(PI*clampf(t/.30,0.0,1.0))
	var lift:=_chain_lift_spot(score_at,base)
	var at:=lift+Vector2(0,7.0*(1.0-smoothstep(0.0,.28,t)))
	var alpha:=reveal*(.78+power*.18)
	var h:=base*(.70+.30*reveal)*bump
	var record:=_chain_is_record()
	var travel:=smoothstep(.68,arrival,t)
	if record and t>.68:
		var dest:=_chain_destination()
		at=_score_path(lift,dest,travel)
		h=lerpf(base,13.5*_portrait_hud_scale if _portrait_play() else 10.5,travel)
		alpha*=1.0-smoothstep(arrival-.16,arrival,t)
		if travel>.02 and travel<.95:
			var echo:=_score_path(lift,dest,maxf(0,travel-.07))
			_chain_glyphs(canvas,echo,n,h,.11*(1.0-travel),color,power)
	elif not record:
		at+=Vector2(0,-9)*smoothstep(.70,1.17,t)
		alpha*=1.0-smoothstep(.76,1.20,t)
	if alpha<=.015: return
	_chain_glyphs(canvas,at,n,h,alpha,color,power)
	# Uses the existing ten-language atlas (not a hard-coded Chinese label).
	var label:=color
	label.a=alpha*(1.0-smoothstep(.48,.68,t))
	if label.a>.01:
		ui.word(canvas,"chain",at.x,at.y-h*.57-4.0,label,1.0+power*.20)
	if n>=5 and t<.70:
		var shine:=sin(PI*clampf((t-.07)/.63,0.0,1.0))*alpha
		var r:=1.2+power*1.5
		for i in range(2 if n<8 else 4):
			var a:=float(i)*TAU/4.0+.58
			var p:=at+Vector2(cos(a)*(h*.87+3+3*t),sin(a)*(h*.55+2+2*t))
			_chain_star(canvas,p,r*shine,Color(1,.92,.65,shine*.82))


func _draw_chain_panel_number(canvas: CanvasItem, at:Vector2, base: float) -> void:
	var n:=_chain_panel_value()
	var elapsed:=1.0-float(_chain_impact_ticks)/CHAIN_IMPACT_TICKS
	var pulse:=sin(PI*clampf(elapsed*1.7,0,1))*(1.0-elapsed) if _chain_impact_ticks>0 else 0.0
	var h:=base*(1.0+.24*pulse)
	ui.digits(canvas,"%s%d"%[char(215),n],at.x,at.y,h)
	if pulse>.01:
		var color:=_chain_color(n)
		for side in [-1.0,1.0]:
			_chain_star(canvas,at+Vector2(side*(base*(.94+elapsed*.35)),0),base*.28*pulse,Color(color.r,color.g,color.b,pulse*.94))


func _prompt_keys() -> PackedStringArray:
	if _last_gamepad:
		return PackedStringArray(["joy_resume" if paused else "joy_retry","joy_menu"])
	if using_pad:
		return PackedStringArray()
	return PackedStringArray(["resume" if paused else "retry","menu"])

func _draw_portrait_hud(level: int, canvas: CanvasItem=null) -> void:
	var target:CanvasItem=canvas if canvas!=null else self
	var z := _portrait_hud_scale
	# A single wide panel, with unchanged corner/diamond proportions and two gold dividers.
	var top_w := _portrait_width-10.0
	var top_h := 80.0*UI.CHAIN.get_height()/float(UI.CHAIN.get_width())
	var start := 5.0
	var cap := top_h*58.0/156.0
	target.draw_texture_rect_region(UI.CHAIN,Rect2(start,4.0,cap,top_h),Rect2(0,0,58,156))
	target.draw_texture_rect_region(UI.CHAIN,Rect2(start+cap,4.0,top_w-2.0*cap,top_h),Rect2(58,0,100,156))
	target.draw_texture_rect_region(UI.CHAIN,Rect2(start+top_w-cap,4.0,cap,top_h),Rect2(158,0,58,156))
	var values := ["%07d" % (game.score%10000000),"%05d" % (game.cleared%100000),"%03d" % level]
	for i in 3:
		var cx := start+top_w*(i+0.5)/3.0
		ui.word(target,["score","jewelry","level"][i],cx,4.0+top_h*0.28,UI.ROSE if i==1 else UI.ICE,1.03)
		ui.digits(target,values[i],cx,4.0+top_h*0.70,_score_digits_height(15.0) if i==0 else 15.0)
	for i in range(1,3):
		var x := start+top_w*i/3.0
		var mid := 4.0+top_h*0.5
		target.draw_line(Vector2(x,12.0),Vector2(x,top_h-4.0),Color("c89a55"),0.48,true)
		target.draw_colored_polygon(PackedVector2Array([Vector2(x,mid-1.3),Vector2(x+1.3,mid),Vector2(x,mid+1.3),Vector2(x-1.3,mid)]),Color("ffe7aa"))
	target.draw_set_transform(Vector2.ZERO)
	# Center the smaller combo panel on the best-score panel; preview stays right-aligned.
	var right_edge := _portrait_width-5.0
	var top := _portrait_origin.y-7.0*_portrait_scale
	var card_w := 73.0*z
	var chain_w := 65.0*z
	var chain_center := right_edge-card_w*0.5
	var chain_h := _portrait_panel(UI.CHAIN,chain_center-chain_w*0.5,top,chain_w,target)
	ui.word(target,"chain",chain_center,top+11.0*z,UI.ICE,1.0*z)
	_draw_chain_panel_number(target,Vector2(chain_center,top+32.0*z),13.5*z)
	var best_y := top+chain_h+4.0*z
	var best_center := right_edge-card_w*0.5
	var card_h := _portrait_panel(UI.CHAIN,right_edge-card_w,best_y,card_w,target)
	ui.word(target,"best",best_center,best_y+13.0*z,UI.ICE,1.0*z)
	ui.digits(target,"%08d" % records[0 if game.expedition else 1],best_center,best_y+36.0*z,13.5*z)
	var next_y := best_y+card_h+4.0*z
	var preview_scale := z*1.20
	var next_w := 37.0*preview_scale
	var next_x := right_edge-next_w
	var next_center := next_x+next_w*0.5
	_portrait_panel(UI.NEXT,next_x,next_y,next_w,target)
	ui.word(target,"next",next_center,next_y+9.0*preview_scale,UI.ICE,preview_scale)
	for i in game.upcoming.size():
		_jewel(Vector2(next_center-7.0*preview_scale,next_y+(16.0+17.0*i)*preview_scale),game.upcoming[i],false,14.0*preview_scale,target)

func _magic_reward_pulse() -> float:
	# Eight logical ticks to the low point, eight to the high point.
	# Only the active reward trio uses the approved smooth luminance effect.
	return .5+.5*cos(TAU*float(_magic_blink_ticks)/16.0)


func _draw_reward_magic(canvas: CanvasItem, at: Vector2, i: int, size: float=CELL) -> void:
	var pulse:=_magic_reward_pulse()
	var shine:=smoothstep(.58,1.0,pulse)
	var tex:Texture2D=MAGIC_FRAMES[sky.palette*2]
	if shine>.01:
		for offset in [Vector2(-.7,0),Vector2(.7,0),Vector2(0,-.7),Vector2(0,.7)]:
			canvas.draw_texture_rect(tex,Rect2(at+offset,Vector2.ONE*size),false,Color(.62,1,.92,.10*shine))
	canvas.draw_texture_rect(tex,Rect2(at,Vector2.ONE*size),false,Color(1,1,1,lerpf(.26,1.0,pulse)))
	if shine>.01:
		_chain_star(canvas,at+Vector2(size*.76,size*.20),size*.125*shine,Color(.92,1,.83,.96*shine))
		if i==1:
			_chain_star(canvas,at+Vector2(size*.20,size*.72),size*.072*shine,Color(1,.94,.72,.8*shine))


func _draw_board_pieces(target: CanvasItem) -> void:
	_board_draw_transform(target)
	var first_row := 0 if game.phase in [Rules.Phase.LOST, Rules.Phase.WON] else -1
	for y in range(first_row,Rules.HEIGHT):
		for x in Rules.WIDTH:
			var value := Rules.MAGIC if game.filled_on_loss(x,y) else game.value_at(x,y)
			if value > 0:
				var index := game.cell_index(x,y)
				_jewel(FIELD+Vector2(x,y)*CELL,value,game.marked.has(index),CELL,target)
	if game.phase == Rules.Phase.FALLING:
		var landing := game.landing_row()
		for i in 3:
			if landing+i > game.origin.y+2:
				var at := FIELD+Vector2(game.origin.x,landing+i)*CELL
				target.draw_texture_rect(_texture(game.active[i]),Rect2(at,Vector2.ONE*CELL),false,Color(1,1,1,0.24))
			var real_pos:=FIELD+Vector2(game.origin.x,game.origin.y+i)*CELL
			if game.active[i]==Rules.MAGIC:
				_draw_reward_magic(target,real_pos,i,CELL)
			else:
				_jewel(real_pos,game.active[i],false,CELL,target)

func _draw_hud_layer(target: CanvasItem) -> void:
	var level:=game.stage%1000
	_board_draw_transform(target)
	if _portrait_play():
		target.draw_set_transform(Vector2(0.0, _portrait_top))
		_draw_portrait_hud(level,target)
		_board_draw_transform(target)
	else:
		for i in 3:
			ui.word(target,["score","jewelry","level"][i],223,14+i*27,UI.ROSE if i==1 else UI.ICE)
		ui.digits(target,"%07d" % (game.score%10000000),223,24,_score_digits_height(12.0))
		ui.digits(target,"%05d" % (game.cleared%100000),223,51,12)
		ui.digits(target,"%03d" % level,223,78,12)
		ui.sprite(target,UI.NEXT,2,4,27,55)
		ui.word(target,"next",15,11,UI.ICE,0.95)
		for i in game.upcoming.size():
			_jewel(Vector2(9.5,15+i*13),game.upcoming[i],false,12,target)
		ui.sprite(target,UI.CHAIN,8,71,36,26)
		ui.word(target,"chain",26,78,UI.ICE)
		_draw_chain_panel_number(target,Vector2(26,89),10.5)
		ui.sprite(target,UI.CHAIN,6,98,40,24)
		ui.word(target,"best",26,105,UI.ICE,0.74)
		ui.digits(target,"%08d" % records[0 if game.expedition else 1],26,115,7)
	ui.sprite(target,UI.RAIL,53,232,108,7)
	var fraction := clampf(float(game.progress)/Rules.STAGE_SIZE,0.0,1.0)
	if fraction>0:
		target.draw_texture_rect_region(UI.FILL,Rect2(60,234,94*fraction,3),Rect2(0,0,564*fraction,18))
	if game.phase==Rules.Phase.FALLING and game.origin.y>=0:
		if stage_banner>0:
			ui.word(target,"advance",107,4.6,UI.ICE)
		else:
			ui.word(target,"quest" if game.expedition else "classic",107,4.6,UI.GOLD,0.70)

func _draw_overlay_layer(target: CanvasItem) -> void:
	if pad_editor.active:
		pad_editor.draw(target,ui.language,get_window().content_scale_size)
		return
	_board_draw_transform(target)
	if paused or (game.phase == Rules.Phase.LOST and game.ticks>=182) or game.phase == Rules.Phase.WON:
		var edit_available := mobile_layout and using_pad and paused
		var heading:="pause" if paused else ("won" if game.phase==Rules.Phase.WON else "over")
		var card:=_mobile_pause_card() if mobile_layout else Rect2(56,89,102,62)
		target.draw_texture_rect(UI.BOX,card,false)
		ui.word(target,heading,card.get_center().x,card.position.y+card.size.y*0.26 if mobile_layout else 106.0,UI.GOLD)
		var prompts := _prompt_keys()
		if prompts.is_empty():
			if mobile_layout:
				for i in ([6,7,8] if paused else [7,8]):
					var rect := _mobile_overlay_rect(i)
					target.draw_texture_rect_region(PAD,rect,Rect2(i*216,0,216,216),UI.ICE if touches.values().has(i) else Color.WHITE)
			else:
				for i in [6 if paused else 7,8]:
					target.draw_texture_rect_region(PAD,Rect2(114 if i==8 else 76,116,24,24),Rect2(i*216,0,216,216))
		else:
			ui.word(target,prompts[0],card.get_center().x,card.position.y+card.size.y*0.56 if mobile_layout else 122.0,UI.ICE)
			ui.word(target,prompts[1],card.get_center().x,card.position.y+card.size.y*0.74 if mobile_layout else 135.0,Color.WHITE)
		if edit_available:
			var edit_rect:=_mobile_overlay_rect(9)
			target.draw_texture_rect(UI.FOCUS if touches.values().has(9) else UI.MENU,edit_rect,false)
			PadLabels.draw_text(target,ui.language,PadLabels.EDIT,edit_rect.get_center(),edit_rect.size.x-10,12)

func _draw() -> void:
	if screen!=Screen.PLAY or _continue_pending or not _mobile_layers.is_empty():
		return
	if not mobile_layout:
		_draw_pad(self)
	_draw_board_pieces(self)
	_draw_hud_layer(self)
	draw_set_transform(Vector2.ZERO)
	_draw_score_flight(self)
	if mobile_layout:
		draw_set_transform(Vector2.ZERO)
		_draw_pad(self)
	_draw_overlay_layer(self)


func _texture(value: int) -> Texture2D:
	if value == Rules.MAGIC:
		var frame := 0 if game.phase in [Rules.Phase.LOST, Rules.Phase.WON] else ((clock>>3)&1)
		return MAGIC_FRAMES[2*sky.palette+frame]
	return GEMS[value-1]

func _jewel(pos: Vector2, value: int, flash: bool = false, size: float = CELL, canvas: CanvasItem=null) -> void:
	var target:CanvasItem=canvas if canvas!=null else self
	var texture := _texture(value)
	if flash:
		var frame := int(game.ticks/5.0)
		if frame<7 and frame%2==0:
			texture = FLASH[sky.palette]
		elif frame>=7:
			texture = GEMS[(value+frame-7)%6]
	target.draw_texture_rect(texture,Rect2(pos,Vector2.ONE*size),false)
