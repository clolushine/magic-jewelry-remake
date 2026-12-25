extends RefCounted

func key(title: Node2D, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	title.handle(ev)

func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root: Variant = tree.current_scene
	var t: Variant = root.title
	assert(root._profile_path().contains("qa"))
	t.reset_view()
	t.cursor=0
	assert(t.visible and not root.sky.visible and not t.player.playing and not root._music.playing)
	t.idle = 14.99
	t._process(0.03)
	assert(t.page==t.Page.SHOW)
	for i in 7:
		t.display_time=3.0*i+0.6
		await ctx.frame(0)
		assert(not root.sky.visible and not t.player.playing)
	key(t,KEY_ENTER)
	assert(t.page==t.Page.HOME and root.screen==0)
	for i in root.ui.WORDS.size():
		t.cursor=2
		key(t,KEY_ENTER)
		t.choice=i
		key(t,KEY_ENTER)
		var config := ConfigFile.new()
		assert(config.load(root._profile_path())==OK)
		assert(root.ui.language==i and config.get_value("display","locale")==i)
		await ctx.frame(0)
	t.cursor=2
	key(t,KEY_ENTER)
	t.choice=0
	key(t,KEY_ENTER)
	key(t,KEY_DOWN)
	key(t,KEY_ENTER)
	assert(t.page==t.Page.MUSIC and not t.player.playing)
	t.player.volume_db=-80
	t.track=0
	key(t,KEY_ENTER)
	for i in 16:
		await ctx.frame(0)
		assert(t.track==i and t.player.playing and t.player.stream.loop)
		assert(not root._music.playing and t.player.stream.packet_sequence==root.TRACKS[i].packet_sequence)
		key(t,KEY_RIGHT)
	assert(t.track==0)
	key(t,KEY_SPACE)
	await tree.create_timer(0.5).timeout
	assert(not t.player.playing)
	key(t,KEY_ENTER)
	key(t,KEY_ESCAPE)
	await tree.create_timer(0.5).timeout
	assert(t.page==t.Page.HOME and not t.player.playing and not t.outgoing.playing)
	t.player.volume_db=-6
	t.cursor=0
	t.reset_view()
	ctx.log("PASS: silent title, JEWELRY, 10 saved locales, 16 tracks, wrap, stop, exit")
