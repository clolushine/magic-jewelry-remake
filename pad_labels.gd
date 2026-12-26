extends RefCounted
const ATLAS := preload("res://assets/generated/ui/pad_labels.png")
const EDIT := 0
const HINT := 1
const SIZE := 2
const RESET := 3
const CANCEL := 4
const SAVE := 5
const BACKGROUND := 6
const AUTO_BACKGROUND := 7
const NEW_YORK := 8
const GREAT_WALL := 9
const PARIS := 10
const WIDTHS := [[235, 408, 68, 136, 67, 68, 136, 133, 168, 169, 169], [456, 505, 67, 95, 127, 82, 363, 233, 178, 208, 94], [236, 535, 101, 101, 66, 68, 136, 133, 201, 170, 63], [221, 435, 61, 100, 65, 66, 143, 146, 64, 129, 62], [353, 472, 153, 166, 174, 166, 346, 229, 216, 267, 94], [383, 551, 106, 155, 161, 131, 218, 251, 178, 314, 94], [258, 476, 126, 184, 160, 180, 331, 262, 178, 259, 94], [315, 485, 179, 108, 174, 129, 372, 229, 199, 319, 94], [198, 405, 65, 133, 64, 65, 132, 130, 165, 166, 166], [363, 542, 134, 109, 146, 207, 377, 214, 192, 276, 130]]

static func draw_text(target: CanvasItem, locale: int, id: int, at: Vector2, max_width: float, height: float, color: Color=Color("ffe7aa")) -> void:
	var i:=clampi(locale,0,9)
	var width:=float(WIDTHS[i][id])
	var source:=Rect2(float(floori(id/6.0))*720.0+floorf((720.0-width)*0.5),float(i*6+id%6)*48.0,width,48.0)
	var scale:=minf(height/48.0,max_width/maxf(1.0,width))
	var size:=source.size*scale
	target.draw_texture_rect_region(ATLAS,Rect2(at-size*0.5,size),source,color)
