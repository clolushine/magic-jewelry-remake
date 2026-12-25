extends RefCounted

signal effect(cue: StringName)
const WIDTH := 6
const HEIGHT := 13
const COLORS := 6
const MAGIC := 7
const STAGE_SIZE := 70
const STAGES := 5 # Optional expedition only.
const MODULUS := 100000000
const FALL_TICKS := 63
const CLEAR_TICKS := 86
const REWARD_TICKS := 16
const SPEED := [63,52,41,32,29,25,23,23,21,21,21,20,19,18,18,18,17,17,17,18,16,16,16,17,13,13,13,16,12,12,12,13]
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1,1), Vector2i(-1,1)]
enum Phase { FALLING, CLEARING, LOST, WON, REWARD }

# Visible y=0..12 corresponds to RAM rows 2..14. Entry rows -2/-1
# use indices 78..89 so visible indices stay stable for views and fixtures.
var cells := PackedInt32Array()
var entrance := PackedInt32Array()
var active := PackedInt32Array()
var upcoming := PackedInt32Array()
var origin := Vector2i.ZERO
var marked := PackedInt32Array()
var score := 0
var cleared := 0
var expedition := false
var stage := 0
var speed_index := 0
var progress := 0
var combo := 0
var chain := 0
var best_chain := 0
var phase := Phase.FALLING
var ticks := 0
var pending_score := 0
var _height_bonus := 0
var _magic_lock := false
var _contact := Vector2i(-10,-10)
var _down := false
var _accelerating := false
var _random_state := 0
var _pieces: Array[PackedInt32Array] = []
var _next_piece := 0

func reset(seed_value: int, pieces: Array[PackedInt32Array] = [], campaign: bool = false) -> void:
	_random_state = seed_value & 0xffff
	_pieces = pieces.duplicate(true)
	_next_piece = 0
	cells.resize(WIDTH*HEIGHT)
	cells.fill(0)
	entrance.resize(WIDTH*2)
	entrance.fill(0)
	marked.clear()
	score = 0
	cleared = 0
	stage = 0
	speed_index = 0
	progress = 0
	combo = 0
	pending_score = 0
	expedition = campaign
	best_chain = 0
	_down = false
	upcoming = _draw_piece()
	_spawn(false)

# Original hidden continue preserves the five persistent round counters.
# Start a fresh board/column, not a fresh game; never offer it in expedition.
func continue_after_loss() -> bool:
	if expedition or phase!=Phase.LOST:
		return false
	cells.fill(0)
	entrance.fill(0)
	marked.clear()
	combo=0
	pending_score=0
	_height_bonus=0
	_down=false
	upcoming=_draw_piece()
	_spawn(false)
	return true


func _draw_piece() -> PackedInt32Array:
	if _next_piece < _pieces.size():
		var piece := _pieces[_next_piece].duplicate()
		_next_piece += 1
		return piece
	var result := PackedInt32Array([0,0,0])
	for i in [2,1,0]:
		_random_state = (0x6255*_random_state+0x3619) & 0xffff
		var value := (_random_state >> 8) & 7
		result[i] = 5 if value == 7 else maxi(1,value)
	return result

func _spawn(special: bool) -> void:
	if special:
		active = PackedInt32Array([MAGIC,MAGIC,MAGIC])
	else:
		active = upcoming
		upcoming = _draw_piece()
	origin = Vector2i(3,-2)
	_contact = Vector2i(-10,-10)
	chain = 0
	ticks = 0
	_accelerating = false
	_magic_lock = false
	phase = Phase.FALLING

func fall_interval() -> int:
	if speed_index < SPEED.size():
		return SPEED[speed_index]
	return 11 if speed_index < 48 else 8

func track_index() -> int:
	return speed_index & 15

func music_slot() -> int:
	return track_index()%12

func step(soft_drop: bool) -> void:
	var pressed := soft_drop and not _down
	_down = soft_drop
	if phase == Phase.LOST:
		ticks = mini(ticks+1,182)
		if ticks>=13 and ticks<=167 and (ticks-13)%14==0:
			effect.emit(&"fill")
		return
	if phase == Phase.WON:
		return
	ticks += 1
	if phase == Phase.REWARD:
		if ticks >= REWARD_TICKS:
			_spawn(true)
		return
	if phase == Phase.CLEARING:
		if ticks>=9 and ticks<=59 and (ticks-9)%10==0:
			effect.emit(&"pulse")
		if ticks == CLEAR_TICKS-1:
			score = (score+pending_score)%MODULUS
			pending_score = 0
		if ticks >= CLEAR_TICKS:
			_apply_gravity()
			_detect(false,0)
		return
	_check_contact()
	if pressed:
		_accelerating = true
	if ticks >= (2 if soft_drop and _accelerating else fall_interval()):
		ticks = 0
		if not move(Vector2i.DOWN):
			_lock()

func move(offset: Vector2i) -> bool:
	if phase != Phase.FALLING or not _fits(origin+offset):
		return false
	origin += offset
	_check_contact()
	if offset.x != 0:
		effect.emit(&"shift")
	return true

func rotate(direction: int) -> void:
	if phase != Phase.FALLING:
		return
	effect.emit(&"cycle")
	var order := active.duplicate()
	for i in 3:
		active[posmod(i+direction,3)] = order[i]

func landing_row() -> int:
	var pos := origin
	while _fits(pos+Vector2i.DOWN):
		pos.y += 1
	return pos.y

func drop() -> void:
	if phase == Phase.FALLING:
		origin.y = landing_row()
		_lock()

func cell_index(x: int, y: int) -> int:
	return (y if y >= 0 else HEIGHT+2+y)*WIDTH+x

func _set_at(x: int, y: int, value: int) -> void:
	if y<0:
		entrance[(2+y)*WIDTH+x] = value
	else:
		cells[y*WIDTH+x] = value

func filled_on_loss(x: int, y: int) -> bool:
	return phase==Phase.LOST and y>=0 and ticks>=2*((HEIGHT-y-1)*7+WIDTH-x-1)

func value_at(x: int, y: int) -> int:
	if x<0 or x>=WIDTH or y < -2 or y>=HEIGHT:
		return 0
	return entrance[(2+y)*WIDTH+x] if y<0 else cells[y*WIDTH+x]

func _fits(pos: Vector2i) -> bool:
	if pos.x<0 or pos.x>=WIDTH or pos.y < -2 or pos.y+2>=HEIGHT:
		return false
	for i in 3:
		if value_at(pos.x,pos.y+i)!=0:
			return false
	return true

func _check_contact() -> void:
	if origin != _contact and not _fits(origin+Vector2i.DOWN):
		_contact = origin
		effect.emit(&"contact")

func _lock() -> void:
	_check_contact()
	effect.emit(&"land")
	_magic_lock = active[0]==MAGIC
	_height_bonus = clampi(HEIGHT-3-origin.y,0,9)
	var target := value_at(origin.x,origin.y+3)
	for i in 3:
		_set_at(origin.x,origin.y+i,active[i])
	_detect(_magic_lock,target)

func _detect(special: bool, target: int) -> void:
	marked.clear()
	ticks = 0
	if special and target!=0:
		for y in range(-2,HEIGHT):
			for x in WIDTH:
				if value_at(x,y) in [target,MAGIC]:
					marked.append(cell_index(x,y))
	else:
		_find_matches()
	if marked.is_empty():
		# The original compaction buffer never copies CPU row zero.
		for x in WIDTH:
			entrance[x] = 0
		_finish_lock()
		return
	phase = Phase.CLEARING
	chain += 1
	best_chain = maxi(best_chain,chain)
	var n := marked.size()
	var extra := maxi(0,n-3)
	var units := n + ((extra*(extra+1)) >> 1)
	var base := (100+10*combo) << (chain-1)
	pending_score = (_height_bonus+base*units)%MODULUS
	cleared = (cleared+n)%MODULUS
	progress = (progress+n)&255
	effect.emit(&"clear")

func _finish_lock() -> void:
	combo = clampi(combo+(1 if chain>0 else -2),0,9)
	if _magic_lock:
		speed_index = (speed_index+1)&255
		effect.emit(&"stage")
	if progress>=STAGE_SIZE:
		progress -= STAGE_SIZE
		stage = (stage+1)%MODULUS
		phase = Phase.REWARD
		return
	if entrance.count(0)!=entrance.size():
		phase = Phase.LOST
		effect.emit(&"end")
	elif expedition and speed_index>=STAGES:
		phase = Phase.WON
		effect.emit(&"win")
	else:
		_spawn(false)

func _find_matches() -> void:
	for y in range(-1,HEIGHT):
		for x in WIDTH:
			var value := value_at(x,y)
			if value == 0:
				continue
			for d: Vector2i in DIRECTIONS:
				if value_at(x-d.x,y-d.y)!=value or value_at(x+d.x,y+d.y)!=value:
					continue
				for k in [-1,0,1]:
					var index := cell_index(x+k*d.x,y+k*d.y)
					if not marked.has(index):
						marked.append(index)

func _apply_gravity() -> void:
	for x in WIDTH:
		var target := HEIGHT-1
		for y in range(HEIGHT-1,-2,-1):
			var value := value_at(x,y)
			if value!=0 and not marked.has(cell_index(x,y)):
				_set_at(x,target,value)
				target -= 1
		for y in range(target,-3,-1):
			_set_at(x,y,0)
