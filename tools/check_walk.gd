extends SceneTree
var scene
var ui

func _initialize():
	call_deferred("run")

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)

func hold_shift(held):
	var e=InputEventKey.new()
	e.keycode=KEY_SHIFT
	e.physical_keycode=KEY_SHIFT
	e.pressed=held
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func click(x,y):
	var e=InputEventMouseButton.new()
	e.position=Vector2(x,y)
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func snap(id):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://walk_"+id+".png")

func run():
	scene=load("res://village.tscn").instantiate()
	root.add_child(scene)
	ui=scene.get_node("AnimationPreview").get_child(0)
	await process_frame
	press(KEY_F2)
	assert(paused and ui.visible)
	await process_frame
	var elapsed=scene.elapsed
	var previous=ui.phase
	await process_frame
	assert(ui.phase!=previous and elapsed==scene.elapsed)
	press(KEY_SPACE)
	assert(not ui.playing)
	click(247,18)
	assert(ui.phase==0.0)
	press(KEY_SPACE)
	for i in 8:
		ui._process(0.125)
		assert(ui.phase==(i+1)%8)
	hold_shift(true)
	ui._process(0.25)
	assert(ui.phase==3 and ui.playback_rate()==3)
	hold_shift(false)
	ui._process(0.25)
	assert(ui.phase==5 and ui.playback_rate()==2)
	press(KEY_SPACE)
	click(247,18)
	await snap("grid")
	click(421,18)
	assert(ui.rate==0)
	press(KEY_UP)
	assert(ui.rate==1)
	press(KEY_LEFT)
	assert(ui.phase==7)
	press(KEY_RIGHT)
	assert(ui.phase==0)
	click(510,130)
	assert(ui.selected==5)
	await snap("one")
	press(KEY_ESCAPE)
	assert(ui.selected==-1)
	press(KEY_F2)
	assert(not paused and not ui.visible)
	scene.start_story(true)
	await process_frame
	press(KEY_F2)
	assert(paused and ui.visible)
	ui.set_process(false)
	ui.activate("rate2")
	for id in ["all","cast0","cast5","cast2","cast6","cast4","cast1","cast3"]:
		ui.activate(id)
		for i in 8:
			click(247+i*20,18)
			assert(ui.phase==i and not ui.playing)
			for actor in ui.actors:assert(actor.frame_coords.x==i+2)
			ui.playing=true
			await snap(id+"_"+str(i))
	click(610,19)
	assert(not paused and not ui.visible and scene.story.dialog.visible)
	print("PASS: keyboard, mouse, all poses, focus, pause, resume, dialogue.")
	quit()
