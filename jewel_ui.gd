extends RefCounted

const GOLD = Color("ffe7aa")
const ICE = Color("84efff")
const ROSE = Color("ff80b3")
const WORDS = [
	preload("res://assets/generated/ui/words0.png"),
	preload("res://assets/generated/ui/words1.png"),
	preload("res://assets/generated/ui/words2.png"),
	preload("res://assets/generated/ui/words3.png"),
	preload("res://assets/generated/ui/words4.png"),
	preload("res://assets/generated/ui/words5.png"),
	preload("res://assets/generated/ui/words6.png"),
	preload("res://assets/generated/ui/words7.png"),
	preload("res://assets/generated/ui/words8.png"),
	preload("res://assets/generated/ui/words9.png")
]
const BOX = preload("res://assets/generated/ui/box.png")
const CARD = preload("res://assets/generated/ui/card.png")
const CHAIN = preload("res://assets/generated/ui/chain.png")
const CHOSEN = preload("res://assets/generated/ui/chosen.png")
const FILL = preload("res://assets/generated/ui/fill.png")
const FOCUS = preload("res://assets/generated/ui/focus.png")
const LOGO = preload("res://assets/generated/ui/logo.png")
const MENU = preload("res://assets/generated/ui/menu.png")
const NEXT = preload("res://assets/generated/ui/next.png")
const NIGHT = preload("res://assets/generated/ui/night.png")
const NUMBERS = preload("res://assets/generated/ui/numbers.png")
const RAIL = preload("res://assets/generated/ui/rail.png")
const ROW = preload("res://assets/generated/ui/row.png")
const SCORE = preload("res://assets/generated/ui/score.png")
const SLIM = preload("res://assets/generated/ui/slim.png")
const TRACK = preload("res://assets/generated/ui/track.png")
const ACTIVE = preload("res://assets/generated/ui/active.png")
const ACTION = preload("res://assets/generated/ui/action.png")
const ACCEPT = preload("res://assets/generated/ui/accept.png")
const KEYS := ["classic","quest","language","music","controls","quit","score","jewelry","level","next","chain","advance","pause","over","won","resume","retry","menu","best","back","hint","play","stop","sound","rule","move","rotate","drop","bonus","return","audiooff","audioon","name","version","settings","bgm","sfx","pad","auto","on","off","display_mode","windowed","fullscreen","joy_move","joy_action","joy_pause","joy_resume","joy_retry","joy_menu"]
const SONGS := [0,1,2,3,4,5,6,7,0,1,2,1,0,1,2,3]
var language := 0

func sprite(canvas: CanvasItem, tex: Texture2D, x: float, y: float, w: float, h: float) -> void:
	canvas.draw_texture_rect(tex,Rect2(x,y,w,h),false)

func word(canvas: CanvasItem, key: String, x: float, y: float, tint: Color = GOLD, factor: float = 1.0, locale: int = -1) -> void:
	var i := KEYS.find(key)
	assert(i>=0)
	row(canvas,i,x,y,tint,factor,locale)

func row(canvas: CanvasItem, index: int, x: float, y: float, tint: Color, factor: float = 1.0, locale: int = -1) -> void:
	var size := Vector2(192,14)*factor
	var tex: Texture2D = WORDS[language if locale<0 else locale]
	canvas.draw_texture_rect_region(tex,Rect2(Vector2(x,y)-size/2,size),Rect2(0,index*70,960,70),tint)

func digits(canvas: CanvasItem, text: String, x: float, y: float, h: float = 11, tint: Color = Color.WHITE) -> void:
	var spacing := h*0.54
	for i in text.length():
		var tile := "0123456789×/".find(text[i])
		var cx := x+spacing*(i-0.5*(text.length()-1))
		canvas.draw_texture_rect_region(NUMBERS,Rect2(cx-h*4.5/13.0,y-h/2,h*9.0/13.0,h),Rect2(tile*54,0,54,78),tint)
