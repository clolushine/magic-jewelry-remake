extends RefCounted

# Positions are normalized to the safe canvas, sizes are relative to the
# corresponding default button. Separate portrait/landscape profiles.
const PROFILE_KEYS := ["portrait","landscape"]
const COUNT := 7
const MIN_SCALE := 0.65
const MAX_SCALE := 1.60
const HIT_PAD := 2.5
const PAD := preload("res://assets/generated/ui/pad.png")
const UI := preload("res://jewel_ui.gd")
const Text := preload("res://pad_labels.gd")

var saved: Dictionary = {}
var draft: Dictionary = {}
var active := false
var selected := 0
var drag_id := -999
var drag_offset := Vector2.ZERO
var pressed_command := -1
var revision := 0
var blocked := false
var orientation := "portrait"
var default_centers: Array[Vector2] = []
var default_sizes: Array[float] = []
var centers: Array[Vector2] = []
var sizes: Array[float] = []
var bounds := Rect2()
var toolbar := Rect2()
var origin := Vector2.ZERO

func sanitize(value: Variant) -> Dictionary:
	var result := {}
	if not value is Dictionary:
		return result
	for key in PROFILE_KEYS:
		var profile: Variant = value.get(key,[])
		if not profile is Array or profile.size()!=COUNT:
			continue
		var valid := true
		for entry in profile:
			if not entry is Vector3 or not entry.is_finite():
				valid=false
				break
			if entry.x<0.0 or entry.x>1.0 or entry.y<0.0 or entry.y>1.0 or entry.z<MIN_SCALE or entry.z>MAX_SCALE:
				valid=false
				break
		if valid:
			result[key]=profile.duplicate()
	return result

func load_profiles(value: Variant) -> void:
	saved=sanitize(value)

func _rect(center: Vector2, size: float) -> Rect2:
	return Rect2(center-Vector2.ONE*(size*0.5+HIT_PAD),Vector2.ONE*(size+2.0*HIT_PAD))

func rect_at(i: int) -> Rect2:
	return _rect(centers[i],sizes[i])

func _valid_configuration(points: Array[Vector2], scales: Array[float]) -> bool:
	if points.size()!=COUNT or scales.size()!=COUNT:
		return false
	for i in COUNT:
		var r:=_rect(points[i],scales[i])
		if not bounds.encloses(r):
			return false
		for j in range(i):
			if r.intersects(_rect(points[j],scales[j])):
				return false
	return true

func _apply_profile() -> void:
	centers.assign(default_centers)
	sizes.assign(default_sizes)
	var profiles:=draft if active else saved
	var profile: Variant=profiles.get(orientation,[])
	if not profile is Array or profile.size()!=COUNT:
		return
	var points: Array[Vector2]=[]
	var scales: Array[float]=[]
	for i in COUNT:
		var item: Vector3=profile[i]
		var size:=default_sizes[i]*clampf(item.z,MIN_SCALE,MAX_SCALE)
		var half:=Vector2.ONE*(size*0.5+HIT_PAD)
		if bounds.size.x<half.x*2.0 or bounds.size.y<half.y*2.0:
			return
		var p:=bounds.position+bounds.size*Vector2(item.x,item.y)
		points.append(p.clamp(bounds.position+half,bounds.end-half))
		scales.append(size)
	# Invalid projected layouts fall back safely, but the saved profile
	# remains intact for the aspect ratio it was created on.
	if _valid_configuration(points,scales):
		centers.assign(points)
		sizes.assign(scales)

func _place_toolbar() -> void:
	var width:=minf(244.0,bounds.size.x-8.0)
	var height:=124.0
	var best:=bounds.position
	var best_count:=100
	for t in [0.42,0.18,0.70,0.03,0.92]:
		var y:=clampf(bounds.position.y+bounds.size.y*t-height*0.5,bounds.position.y,bounds.end.y-height)
		var r:=Rect2(bounds.get_center().x-width*0.5,y,width,height)
		var count:=0
		for i in centers.size():
			if rect_at(i).intersects(r.grow(2.0)):
				count+=1
		if count<best_count:
			best_count=count
			best=r.position
		if count==0:
			break
	toolbar=Rect2(best,Vector2(width,height))

func configure(points: Array[Vector2], base: Array[float], viewport: Vector2i, pos: Vector2, safe: Vector4, landscape: bool) -> void:
	origin=pos
	orientation="landscape" if landscape else "portrait"
	default_centers.assign(points)
	default_sizes.assign(base)
	bounds=Rect2(Vector2(safe.x+3.0,safe.y+3.0)-pos,Vector2(viewport.x-safe.x-safe.z-6.0,viewport.y-safe.y-safe.w-6.0))
	cancel_drag()
	_apply_profile()
	if active:
		_place_toolbar()
	revision+=1

func open() -> void:
	if centers.size()!=COUNT:
		return
	active=true
	draft=saved.duplicate(true)
	selected=0
	cancel_drag()
	_apply_profile()
	_place_toolbar()
	revision+=1

func cancel_drag() -> void:
	drag_id=-999
	pressed_command=-1
	blocked=false

func _reject() -> bool:
	if not blocked:
		blocked=true
		revision+=1
	return false

func finish(commit: bool) -> void:
	if commit:
		saved=sanitize(draft)
	active=false
	draft.clear()
	cancel_drag()
	_apply_profile()
	revision+=1

func reset_current() -> void:
	draft.erase(orientation)
	_apply_profile()
	revision+=1

func _save_current() -> void:
	var profile: Array[Vector3]=[]
	for i in COUNT:
		var n:=(centers[i]-bounds.position)/bounds.size
		profile.append(Vector3(clampf(n.x,0,1),clampf(n.y,0,1),clampf(sizes[i]/default_sizes[i],MIN_SCALE,MAX_SCALE)))
	draft[orientation]=profile
	revision+=1

func adjust(i: int, point: Vector2, size: float) -> bool:
	if not active or i<0 or i>=COUNT:
		return false
	var s:=clampf(size,default_sizes[i]*MIN_SCALE,default_sizes[i]*MAX_SCALE)
	var half:=Vector2.ONE*(s*0.5+HIT_PAD)
	if bounds.size.x<half.x*2.0 or bounds.size.y<half.y*2.0:
		return false
	var p:=point.clamp(bounds.position+half,bounds.end-half)
	var r:=_rect(p,s)
	# Do not hide a control behind the editor toolbar or another hit target.
	if r.intersects(toolbar.grow(2.0)):
		return _reject()
	for j in COUNT:
		if j!=i and r.intersects(rect_at(j)):
			return _reject()
	blocked=false
	centers[i]=p
	sizes[i]=s
	_save_current()
	return true

func button_at(pt: Vector2) -> int:
	for i in centers.size():
		if rect_at(i).has_point(pt):
			return i
	return -1

# Commands: 0 smaller, 1 larger, 2 reset current orientation,
# 3 cancel all unsaved edits, 4 save all changes.
func command_rect(i: int) -> Rect2:
	var x:=toolbar.position.x
	var y:=toolbar.position.y
	var w:=toolbar.size.x
	if i==0:
		return Rect2(x+12,y+45,44,28)
	if i==1:
		return Rect2(x+w-56,y+45,44,28)
	var bw:=(w-48.0)/3.0
	return Rect2(x+12+(i-2)*(bw+12.0),y+85,bw,28)

func command_at(pt: Vector2) -> int:
	for i in 5:
		if command_rect(i).grow(1.5).has_point(pt):
			return i
	return -1

func input_event(event: InputEvent) -> String:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode==KEY_ESCAPE: return "cancel"
			if event.keycode==KEY_ENTER or event.keycode==KEY_KP_ENTER: return "save"
		return ""
	var id:=-1
	var pt:=Vector2.ZERO
	var drag:=false
	var down:=false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event.device==InputEvent.DEVICE_ID_EMULATION: return ""
		id=event.index
		pt=event.position-origin
		drag=event is InputEventScreenDrag
		down=drag or event.pressed
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.device==InputEvent.DEVICE_ID_EMULATION: return ""
		pt=event.position-origin
		down=event.pressed
	elif event is InputEventMouseMotion and (event.button_mask&MOUSE_BUTTON_MASK_LEFT)!=0:
		if event.device==InputEvent.DEVICE_ID_EMULATION: return ""
		pt=event.position-origin
		drag=true
		down=true
	else:
		return ""
	if drag:
		if id==drag_id:
			if pressed_command==-2:
				toolbar.position=(pt+drag_offset).clamp(bounds.position,bounds.end-toolbar.size)
				revision+=1
			elif pressed_command<0:
				adjust(selected,pt+drag_offset,sizes[selected])
		return ""
	if down:
		if drag_id!=-999:
			return ""
		var cmd:=command_at(pt)
		if cmd>=0:
			pressed_command=cmd
			drag_id=id
			revision+=1
			return ""
		if toolbar.has_point(pt):
			if pt.y<toolbar.position.y+41.0:
				# Move the toolbar away from the area the user wants to edit.
				drag_id=id
				pressed_command=-2
				drag_offset=toolbar.position-pt
			return ""
		var i:=button_at(pt)
		if i>=0:
			selected=i
			drag_id=id
			drag_offset=centers[i]-pt
			pressed_command=-1
			revision+=1
		return ""
	if drag_id!=id:
		return ""
	var cmd:=pressed_command
	cancel_drag()
	revision+=1
	if cmd!=command_at(pt) or cmd<0:
		return ""
	match cmd:
		0: adjust(selected,centers[selected],sizes[selected]-default_sizes[selected]*0.1)
		1: adjust(selected,centers[selected],sizes[selected]+default_sizes[selected]*0.1)
		2: reset_current()
		3: return "cancel"
		4: return "save"
	return ""

func _icon(target: CanvasItem, i: int, at: Vector2, size: float) -> void:
	target.draw_texture_rect_region(PAD,Rect2(at-Vector2.ONE*size*0.5,Vector2.ONE*size),Rect2(i*216,0,216,216))

func _button_frame(target: CanvasItem, r: Rect2, pressed: bool) -> void:
	# Horizontally slice the wide panel so the bevel does not stretch.
	var cap:=r.size.y*58.0/156.0
	var color:=UI.ICE if pressed else Color.WHITE
	target.draw_texture_rect_region(UI.CHAIN,Rect2(r.position,Vector2(cap,r.size.y)),Rect2(0,0,58,156),color)
	target.draw_texture_rect_region(UI.CHAIN,Rect2(r.position+Vector2(cap,0),Vector2(r.size.x-2.0*cap,r.size.y)),Rect2(58,0,100,156),color)
	target.draw_texture_rect_region(UI.CHAIN,Rect2(r.position+Vector2(r.size.x-cap,0),Vector2(cap,r.size.y)),Rect2(158,0,58,156),color)

func _toolbar_frame(target: CanvasItem) -> void:
	# Draw fixed-size bevels and ornaments; don't stretch the original box texture.
	var r:=toolbar
	var c:=9.0
	var poly:=PackedVector2Array([r.position+Vector2(c,0),r.position+Vector2(r.size.x-c,0),r.end-Vector2(0,r.size.y-c),r.end-Vector2(0,c),r.end-Vector2(c,0),r.position+Vector2(c,r.size.y),r.position+Vector2(0,r.size.y-c),r.position+Vector2(0,c)])
	var colors:=PackedColorArray()
	for v in poly:
		colors.append(Color("291c47") if v.y<r.get_center().y else Color("100b23"))
	target.draw_polygon(poly,colors)
	poly.append(poly[0])
	target.draw_polyline(poly,Color("a86c47"),2.2,true)
	target.draw_polyline(poly,UI.GOLD,0.8,true)
	for y in [r.position.y+7.0,r.end.y-6.0]:
		target.draw_line(Vector2(r.position.x+15,y),Vector2(r.end.x-15,y),Color("b99458"),0.5,true)
		var at:=Vector2(r.get_center().x,y)
		target.draw_colored_polygon(PackedVector2Array([at+Vector2(0,-2.5),at+Vector2(2.5,0),at+Vector2(0,2.5),at+Vector2(-2.5,0)]),UI.ROSE)

func draw(target: CanvasItem, locale: int, viewport: Vector2i) -> void:
	target.draw_set_transform(Vector2.ZERO)
	target.draw_rect(Rect2(-origin,Vector2(viewport)),Color(0.02,0.01,0.07,0.40))
	for i in centers.size():
		_icon(target,i,centers[i],sizes[i])
		if i==selected:
			var r:=Rect2(centers[i]-Vector2.ONE*(sizes[i]*0.5+2.0),Vector2.ONE*(sizes[i]+4.0))
			var ink:=UI.ROSE if blocked else UI.ICE
			target.draw_rect(r,ink,false,1.3,true)
			for p in [r.position,r.end,Vector2(r.end.x,r.position.y),Vector2(r.position.x,r.end.y)]:
				target.draw_circle(p,2.2,ink)
	_toolbar_frame(target)
	var c:=toolbar.get_center().x
	var y:=toolbar.position.y
	Text.draw_text(target,locale,Text.EDIT,Vector2(c,y+20),toolbar.size.x-20,15)
	Text.draw_text(target,locale,Text.HINT,Vector2(c,y+34),toolbar.size.x-20,11)
	var pct:=roundi(sizes[selected]/maxf(1.0,default_sizes[selected])*100.0)
	Text.draw_text(target,locale,Text.SIZE,Vector2(c-24,y+59),52,13)
	var font:=ThemeDB.fallback_font
	var label:=str(pct)+"%"
	var fw:=font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
	target.draw_string(font,Vector2(c+24-fw*0.5,y+64),label,HORIZONTAL_ALIGNMENT_LEFT,-1,14,UI.ICE)
	for i in 5:
		var r:=command_rect(i)
		_button_frame(target,r,pressed_command==i)
		if i<2:
			var mid:=r.get_center()
			target.draw_line(mid-Vector2(5,0),mid+Vector2(5,0),UI.GOLD,1.8,true)
			if i==1:
				target.draw_line(mid-Vector2(0,5),mid+Vector2(0,5),UI.GOLD,1.8,true)
		else:
			Text.draw_text(target,locale,[Text.RESET,Text.CANCEL,Text.SAVE][i-2],r.get_center(),r.size.x-8.0,14)
