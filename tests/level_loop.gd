extends RefCounted
const Rules = preload("res://core/jewel_rules.gd")
func run(ctx: Variant) -> void:
	var g := Rules.new()
	g.reset(0xadad)
	var locks := 0
	var levels := 0
	while levels<256 and locks<7000:
		if g.active[0]==7:
			levels+=1
		else:
			g.active=PackedInt32Array([1,1,1])
		g.drop()
		for i in 110:
			if g.phase==Rules.Phase.FALLING:
				break
			g.step(false)
		assert(g.phase==Rules.Phase.FALLING and g.cells.count(0)==78)
		locks+=1
		assert(g.speed_index==(levels&255))
		assert(g.progress==g.cleared%70)
		assert(g.music_slot()==(levels&15)%12)
	assert(levels==256 and g.stage==256 and g.fall_interval()==63)
	ctx.log("PASS stage=%d index=%d locks=%d gems=%d score=%d" % [g.stage,g.speed_index,locks,g.cleared,g.score])