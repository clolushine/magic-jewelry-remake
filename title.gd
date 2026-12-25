extends Node2D

signal chosen(index: int)
signal locale_changed(index: int)
signal mute_changed
const UI = preload("res://jewel_ui.gd")
const GEMS := [
	preload("res://assets/generated/harbor/1_rose.png"),
	preload("res://assets/generated/harbor/2_topaz.png"),
	preload("res://assets/generated/harbor/3_amethyst.png"),
	preload("res://assets/generated/harbor/4_fire.png"),
	preload("res://assets/generated/harbor/5_ice.png"),
	preload("res://assets/generated/harbor/6_emerald.png")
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

enum Page { HOME, LANGUAGE, MUSIC, HELP, SETTINGS, SHOW }
const IDLE_SECONDS := 15.0
const ITEMS := ["classic","quest","language","music","controls","settings","quit"]
# Presentation order only: locale IDs are stable for settings and texture assets.
const LANGUAGE_ORDER := [0,8,2,3,1,5,6,9,4,7]
# Seven-by-seven masks read from the supplied cartridge's opening.
const LETTERS := [
	[15,3,3,3,99,99,62], [127,96,96,126,96,96,127],
	[99,99,107,127,127,119,99], [127,96,96,126,96,96,127],
	[48,48,48,48,48,48,63], [126,99,99,103,124,110,103],
	[51,51,51,30,12,12,12]
]
var ui := UI.new()
var page := Page.HOME
var cursor := 0
var choice := 0
var track := 0
var idle := 0.0
var display_time := 0.0
var player := AudioStreamPlayer.new()
var muted := false
var best := 0
var mode_bests := [0,0]
var layout_size := Vector2(256,240)

func _tall_home() -> bool:
	return page==Page.HOME and layout_size.y>=310 and layout_size.y>layout_size.x

func _layout_offset() -> Vector2:
	return Vector2((layout_size.x-256.0)*0.5,maxf(0.0,(layout_size.y-320.0)*0.5) if _tall_home() else (layout_size.y-240.0)*0.5)

func _menu_rect(i: int) -> Rect2:
	if not _tall_home():
		return Rect2(70,76+i*19,116,18)
	var pitch := minf(30.0,(layout_size.y-138.0)/6.0)
	return Rect2(48,78+i*pitch,160,24)

func _language_rect(i: int) -> Rect2:
	return Rect2(54+(i%2)*77,85+floori(i/2.0)*20,71,17)

func _language_at_point(pt: Vector2) -> int:
	for slot in LANGUAGE_ORDER.size():
		if _language_rect(slot).has_point(pt):
			return LANGUAGE_ORDER[slot]
	return -1

func _home_record_y() -> float:
	return 78.0+6.0*minf(30.0,(layout_size.y-138.0)/6.0)+40.0 if _tall_home() else 220.0

func _draw_background() -> void:
	var tex: Texture2D = UI.NIGHT
	var src := Vector2(tex.get_size())
	var zoom := maxf(layout_size.x/src.x,layout_size.y/src.y)
	var visible_size := layout_size/zoom
	draw_texture_rect_region(tex,Rect2(Vector2.ZERO,layout_size),Rect2((src-visible_size)*0.5,visible_size))
# Bounds of the actual ink in the 960x70 best-label atlas rows (all locales).
const BEST_INK := [Vector4(435,17,525,48),Vector4(393,22,569,43),Vector4(405,20,555,48),Vector4(415,24,544,53),Vector4(423,21,539,48),Vector4(423,22,539,43),Vector4(423,22,539,43),Vector4(415,22,547,43),Vector4(435,20,525,49),Vector4(422,21,537,48)]

var music_gain := 80
var fx_gain := 80
var pad_mode := 0
var fullscreen := false
var setting := 0
var outgoing := AudioStreamPlayer.new()
var click_sound := AudioStreamPlayer.new()
var fading: Tween
var requested := false
var _background_audio_paused := false
signal preferences

func _tick(confirm := false) -> void:
	if muted or _background_audio_paused or fx_gain==0:
		return
	click_sound.stream = preload("res://assets/generated/sfx/contact.wav") if confirm else preload("res://assets/generated/sfx/rotate.wav")
	click_sound.pitch_scale = 1.35 if confirm else 1.8
	click_sound.volume_linear = fx_gain/100.0
	click_sound.play()

func set_background_audio_paused(value: bool) -> void:
	_background_audio_paused=value
	player.stream_paused=value
	outgoing.stream_paused=value
	if value:
		click_sound.stop()
	if fading and fading.is_valid():
		if value:
			fading.pause()
		else:
			fading.play()

func _fade(play: bool) -> void:
	requested = play
	if not play and not player.playing and not outgoing.playing:
		return
	if fading:
		fading.kill()
	fading = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if play:
		var spare := outgoing
		outgoing = player
		player = spare
		player.stop()
		var stream := TRACKS[track].duplicate() as AudioStreamOggVorbis
		stream.loop = true
		player.stream = stream
		player.volume_linear = 0
		player.play()
		fading.tween_property(player,"volume_linear",0.63*music_gain/100.0,0.48)
	for voice: AudioStreamPlayer in [outgoing,player]:
		if voice.playing and (not play or voice!=player):
			fading.tween_property(voice,"volume_linear",0.0,0.36)
			fading.tween_callback(voice.stop).set_delay(0.37)
	set_background_audio_paused(_background_audio_paused)

func _setting_count() -> int:
	return 3 if OS.has_feature("mobile") else 4

func _setting_y(index: int) -> float:
	return 99.0+index*33.0 if _setting_count()==3 else 96.0+index*25.0

func _adjust(amount: int) -> void:
	if setting==3 and _setting_count()==4:
		fullscreen=not fullscreen
	elif setting==2:
		pad_mode=posmod(pad_mode+amount,3)
	else:
		if muted:
			mute_changed.emit()
		if setting==0:
			music_gain=clampi(music_gain+10*amount,0,100)
		else:
			fx_gain=clampi(fx_gain+10*amount,0,100)
	preferences.emit()
	_tick()
	queue_redraw()

func _settings_view() -> void:
	for i in _setting_count():
		var y := _setting_y(i)
		ui.word(self,["bgm","sfx","pad","display_mode"][i],128,y-9,UI.ICE if setting==i else UI.GOLD)
		for side in [-1,1]:
			var x: int = 128+side*49
			ui.sprite(self,UI.ACTIVE if setting==i else UI.TRACK,x-17,y-6,34,14)
			draw_colored_polygon(PackedVector2Array([Vector2(x-side*2,y-2),Vector2(x+side*2,y+1),Vector2(x-side*2,y+4)]),UI.GOLD)
		if i==3:
			ui.word(self,"fullscreen" if fullscreen else "windowed",128,y+1)
		elif i==2:
			ui.word(self,["auto","on","off"][pad_mode],128,y+1)
		else:
			ui.digits(self,str(0 if muted else (music_gain if i==0 else fx_gain)),128,y+1,11)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	add_child(outgoing)
	add_child(click_sound)
	add_child(player)
	player.volume_db = -6
	var standalone := not chosen.has_connections()
	set_process_unhandled_input(standalone)
	if standalone:
		chosen.connect(_launch_from_preview)
		mute_changed.connect(func() -> void: muted = not muted)

func _launch_from_preview(index: int) -> void:
	if index==6:
		get_tree().quit()
		return
	var host: Variant = load("res://magic_jewelry.tscn").instantiate()
	get_tree().root.add_child(host)
	get_tree().current_scene = host
	host.ui.language = ui.language
	host.muted = muted
	host.title.muted = muted
	host._choose(index)
	queue_free()

func reset_view() -> void:
	_fade(false)
	page = Page.HOME
	idle = 0.0
	display_time = 0.0
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	if page==Page.HOME:
		idle += delta
		if idle>=IDLE_SECONDS:
			page = Page.SHOW
			display_time = 0.0
	elif page==Page.SHOW:
		display_time += delta
	if page in [Page.MUSIC,Page.SHOW]:
		queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if visible:
		handle(event)

func _play() -> void:
	if muted:
		if mute_changed.has_connections():
			mute_changed.emit()
		else:
			muted = false
	_fade(true)

func _accept() -> void:
	_tick(true)
	match page:
		Page.HOME:
			match cursor:
				2:
					page = Page.LANGUAGE
					choice = ui.language
				3: page = Page.MUSIC
				4: page = Page.HELP
				5: page = Page.SETTINGS
				_: chosen.emit(cursor)
		Page.LANGUAGE:
			ui.language = choice
			locale_changed.emit(choice)
			reset_view()
		Page.SETTINGS:
			if setting==3 and _setting_count()==4:
				_adjust(1)
			else:
				reset_view()
		Page.MUSIC:
			if requested:
				_fade(false)
			else:
				_play()
		_: reset_view()

func handle(event: InputEvent) -> void:
	var keypress: bool = event is InputEventKey and event.pressed and not event.echo
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if event is InputEventMouseMotion and event.relative.length()>0:
		idle = 0.0
		if page==Page.SHOW:
			reset_view()
		if page==Page.HOME and event.device!=InputEvent.DEVICE_ID_EMULATION:
			for i in ITEMS.size():
				if _menu_rect(i).has_point(get_local_mouse_position()-_layout_offset()) and cursor!=i:
					cursor=i
					_tick()
					queue_redraw()
	if not keypress and not click:
		return
	idle = 0.0
	queue_redraw()
	if page==Page.SHOW:
		reset_view()
		return
	if click:
		var pt := get_local_mouse_position()-_layout_offset()
		if page!=Page.HOME and Rect2(90,193,76,23).has_point(pt):
			_tick(true)
			reset_view()
			return
		match page:
			Page.HOME:
				for i in ITEMS.size():
					if _menu_rect(i).has_point(pt):
						cursor=i
						_accept()
						return
			Page.SETTINGS:
				for i in _setting_count():
					if Rect2(60,_setting_y(i)-16,136,24).has_point(pt):
						setting=i
						_adjust(-1 if pt.x<128 else 1)
						return
			Page.LANGUAGE:
				var locale := _language_at_point(pt)
				if locale>=0:
					choice=locale
					_accept()
					return
			Page.MUSIC:
				for i in 16:
					if Rect2(57+(i%4)*36,94+floori(i/4.0)*16,34,14).has_point(pt):
						_tick(true)
						track=i
						_play()
						return
				if Rect2(90,166,76,22).has_point(pt):
					_accept()
			Page.HELP: reset_view()
		return
	var key: Key = event.keycode
	if key==KEY_ESCAPE:
		_tick(true)
		reset_view()
	elif key==KEY_M:
		_fade(false)
		mute_changed.emit()
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		_accept()
	elif key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		# Help is a static page with no movable selection.
		if page==Page.HELP:
			return
		var amount := -1 if key in [KEY_LEFT,KEY_UP] else 1
		_tick()
		var vertical := key in [KEY_UP,KEY_DOWN]
		match page:
			Page.SETTINGS:
				if vertical:
					setting=posmod(setting+amount,_setting_count())
				else:
					_adjust(amount)
			Page.HOME: cursor=posmod(cursor+amount,ITEMS.size())
			Page.LANGUAGE: choice=LANGUAGE_ORDER[posmod(LANGUAGE_ORDER.find(choice)+amount*(2 if vertical else 1),LANGUAGE_ORDER.size())]
			Page.MUSIC:
				track=posmod(track+amount*(4 if vertical else 1),16)
				if requested:
					_play()

func best_row_centers(record_text: String) -> Array[Vector2]:
	var ink: Vector4 = BEST_INK[ui.language]
	var label_scale := 0.95/5.0
	var label_width := (ink.z-ink.x)*label_scale
	var digit_height := 10.5
	var digit_width := (record_text.length()-1)*digit_height*0.54+digit_height*34.0/78.0
	var gap := 10.0
	var left := 128.0-(label_width+gap+digit_width)/2.0
	var label_center := Vector2(left+label_width/2.0,228.0)
	# The artwork's ink is not centered inside its texture cells.
	label_center -= Vector2((ink.x+ink.z)/2.0-480.0,(ink.y+ink.w)/2.0-35.0)*label_scale
	var digit_center := Vector2(left+label_width+gap+digit_width/2.0,228.0-1.5*digit_height/78.0)
	return [label_center,digit_center]


const REMAKE_CREDIT := "Remake by Shine Zhong · 2026"

func _draw_credit() -> void:
	# Render at four times the logical font size for clean high-DPI text.
	var font := ThemeDB.fallback_font
	var size := 27
	var text_width := font.get_string_size(REMAKE_CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var line_y := _home_record_y()+15.0
	draw_set_transform(_layout_offset()+Vector2(128.0,line_y),0.0,Vector2(0.25,0.25))
	var start := Vector2(-text_width*0.5,0.0)
	draw_string_outline(font,start,REMAKE_CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(0.04,0.02,0.09,0.9))
	draw_string(font,start,REMAKE_CREDIT,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("#f1d5a0"))
	draw_set_transform(_layout_offset())

func _draw() -> void:
	_draw_background()
	draw_set_transform(_layout_offset())
	if page==Page.SHOW:
		_slides()
		return
	ui.sprite(self,UI.LOGO,24,2.0,208,64)
	if page==Page.HOME:
		for i in ITEMS.size():
			var box := _menu_rect(i)
			var cy := box.get_center().y
			ui.sprite(self,UI.FOCUS if cursor==i else UI.MENU,box.position.x,box.position.y,box.size.x,box.size.y)
			var ink := Color.WHITE if cursor==i else UI.GOLD
			var font_scale := 1.2 if _tall_home() else 1.0
			if i==2:
				ui.word(self,"language",104,cy,ink,font_scale)
				ui.word(self,"name",151,cy,UI.ICE,font_scale)
			else:
				ui.word(self,ITEMS[i],128,cy,ink,font_scale)
			if i==cursor:
				ui.sprite(self,GEMS[i%6],box.position.x-17,cy-7,14,14)
				ui.sprite(self,GEMS[i%6],box.end.x+3,cy-7,14,14)
		var record_text := "%08d" % (mode_bests[cursor] if cursor<2 else best)
		var centers := best_row_centers(record_text)
		for i in centers.size():
			centers[i].y+=_home_record_y()-228.0
		ui.word(self,"best",centers[0].x,centers[0].y,UI.ICE,0.95)
		ui.digits(self,record_text,centers[1].x,centers[1].y,10.5)
		_draw_credit()
		return
	ui.sprite(self,UI.CARD,45,64,166,134)
	ui.word(self,ITEMS[cursor],128,76,UI.ICE)
	if page==Page.SETTINGS:
		_settings_view()
	elif page==Page.LANGUAGE:
		for slot in LANGUAGE_ORDER.size():
			var locale: int = LANGUAGE_ORDER[slot]
			var box := _language_rect(slot)
			ui.sprite(self,UI.CHOSEN if choice==locale else UI.ROW,box.position.x,box.position.y,box.size.x,box.size.y)
			ui.word(self,"name",box.get_center().x,box.get_center().y,Color.WHITE if choice==locale else UI.GOLD,1.0,locale)
		ui.word(self,"name",128,188,UI.ICE,0.95,choice)
	elif page==Page.MUSIC:
		ui.row(self,ui.KEYS.size()+ui.SONGS[track],128,86,UI.GOLD)
		var variants := UI.SONGS.count(UI.SONGS[track])
		if variants>1:
			ui.word(self,"version",176,76,UI.ICE,0.85)
			var number := UI.SONGS.slice(0,track+1).count(UI.SONGS[track])
			ui.digits(self,"%d/%d" % [number,variants],193,76,7.5)
		for i in 16:
			var x := 57+(i%4)*36
			var y := 94+floori(i/4.0)*16
			ui.sprite(self,UI.ACTIVE if track==i else UI.TRACK,x,y,34,14)
			ui.digits(self,"%02d" % (i+1),x+17,y+7,10)
		ui.sprite(self,UI.RAIL,74,159,108,7)
		if requested:
			var fill := clampf(player.get_playback_position()/player.stream.get_length(),0,1)
			ui.sprite(self,UI.FILL,81,161,94*fill,3)
		ui.sprite(self,UI.ACCEPT,90,169,76,16)
		ui.word(self,"stop" if requested else "play",128,177,Color.WHITE)
	elif page==Page.HELP:
		for i in 9:
			ui.word(self,["rule","bonus","move","rotate","drop","sound","joy_move","joy_action","joy_pause"][i],128,90+i*12,UI.GOLD if i<2 else (UI.ICE if i>=6 else Color.WHITE))
	ui.sprite(self,UI.ACTION,90,198,76,16)
	ui.word(self,"back",128,206,UI.GOLD)


func _slides() -> void:
	var n := floori(display_time/3.0)%7
	var phase := fmod(display_time,3.0)
	for y in 7:
		var k := n if display_time<3.0 or phase>0.045*y else posmod(n-1,7)
		for x in 7:
			if LETTERS[k][y] & (1<<(6-x)):
				var jewel := (floori(display_time*2.0)+k+y)%6
				ui.sprite(self,GEMS[jewel],65+x*18,30+y*18,18,18)
	for i in 7:
		ui.sprite(self,GEMS[i%6],90+i*11,165,9 if i==n else 5,9 if i==n else 5)
	ui.word(self,"best",128,187,UI.ICE)
	ui.digits(self,"%08d" % best,128,200,13)
	ui.word(self,"return",128,223,UI.GOLD)
