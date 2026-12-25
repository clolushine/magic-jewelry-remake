extends RefCounted
func key(t: Variant,k: Key) -> void:
	var ev := InputEventKey.new()
	ev.pressed=true
	ev.keycode=k
	t.handle(ev)

func touch(root: Variant, i: int, button: int, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.pressed=down
	ev.index=i
	ev.position=root.position+(root.WIDE if root.wide else root.PORTRAIT)[button]
	root._unhandled_input(ev)

func run(ctx: Variant) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var root: Variant = tree.current_scene
	assert(root._profile_path().contains("qa"))
	var t: Variant=root.title
	t.reset_view()
	t.cursor=0
	root.muted=false
	t.muted=false
	key(t,KEY_DOWN)
	assert(t.click_sound.playing)
	t.cursor=3
	key(t,KEY_ENTER)
	assert(t.click_sound.playing and t.page==t.Page.MUSIC)
	key(t,KEY_ENTER)
	await tree.create_timer(0.15).timeout
	var mid: float=t.player.volume_linear
	assert(mid>0 and mid<0.5)
	await tree.create_timer(0.45).timeout
	key(t,KEY_RIGHT)
	await tree.create_timer(0.15).timeout
	assert(t.player.playing and t.outgoing.playing and t.outgoing.volume_linear>0)
	await tree.create_timer(0.45).timeout
	assert(not t.outgoing.playing)
	key(t,KEY_SPACE)
	await tree.create_timer(0.12).timeout
	assert(t.player.playing and t.player.volume_linear<0.5)
	await tree.create_timer(0.38).timeout
	assert(not t.player.playing)
	key(t,KEY_ESCAPE)
	t.cursor=5
	key(t,KEY_ENTER)
	t.setting=0
	t.music_gain=80
	t.fx_gain=80
	t.pad_mode=0
	key(t,KEY_LEFT)
	key(t,KEY_DOWN)
	key(t,KEY_RIGHT)
	key(t,KEY_DOWN)
	key(t,KEY_RIGHT)
	var cfg:=ConfigFile.new()
	assert(cfg.load(root._profile_path())==OK)
	assert(cfg.get_value("audio","music")==70 and cfg.get_value("audio","effects")==90 and cfg.get_value("display","pad")==1)
	key(t,KEY_ESCAPE)
	root.muted=true
	root._choose(0)
	while root.switching:
		await tree.process_frame
	root._layout()
	var x: int=root.game.origin.x
	touch(root,0,0,true)
	touch(root,1,2,true)
	assert(root.game.origin.x==x-1 and root.touches.size()==2)
	touch(root,0,0,false)
	touch(root,1,2,false)
	assert(root.touches.is_empty())
	touch(root,0,6,true)
	assert(root.paused)
	touch(root,0,6,false)
	touch(root,0,6,true)
	assert(not root.paused)
	touch(root,0,6,false)
	touch(root,0,8,true)
	assert(root.paused and root.screen==2 and not root.switching)
	touch(root,0,8,false)
	touch(root,0,8,true)
	while root.switching:
		await tree.process_frame
	assert(root.screen==0)
	t.pad_mode=0
	t.cursor=0
	t.reset_view()
	ctx.log("PASS menu sound, crossfade, fade stop, settings, multitouch, pause and home")
