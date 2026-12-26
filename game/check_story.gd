extends SceneTree
var v
var s

func _initialize():
	call_deferred("test")

func press(code=KEY_F):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e)
	e.pressed=false
	root.push_input(e)

func shoot(id):
	if DisplayServer.get_name()=="headless":return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://day_"+id+".png")

func finish():
	for i in 40:
		if not s.locked():return
		if s.dialog.visible:press()
		else:await create_timer(0.1).timeout
	check(false)

func check(ok):
	if not ok:
		print("FAIL ",s.phase," ",s.place()," ",s.hotspot()," ",v.player.position," ",s.dialog.body.text)
		quit(1)

func visit(key):
	if v.indoors.room:
		v.player.position=Vector2(0,96)
		press()
		await create_timer(0.45).timeout
		check(not v.indoors.room)
	if key=="" :return
	v.player.position=v.get_node("Village/"+key).position+Vector2(0,18)
	await physics_frame
	await process_frame
	press()
	await create_timer(0.48).timeout
	check(s.place()==key)

func reload_save():
	var path=s.save_path
	root.remove_child(v)
	v.free()
	v=load("res://village.tscn").instantiate()
	root.add_child(v)
	v.start_story(true)
	s=v.story
	check(s.dialog.visible and s.save_path==path)
	press()
	await physics_frame
	check(not s.locked())

func test():
	v=load("res://village.tscn").instantiate()
	root.add_child(v)
	v.start_story(true)
	s=v.story
	await physics_frame
	await finish()
	await shoot("arrive")
	press()
	press()
	await shoot("hello")
	press()
	press()
	await shoot("choice")
	press(KEY_DOWN)
	await finish()
	check(s.phase=="case")
	press()
	await finish()
	check(s.phase=="home")
	await visit("PlayerHome")
	await shoot("home")
	await finish()
	check(s.phase=="bread")
	await visit("")
	v.player.position=s.FIELD+Vector2(0,14)
	for i in 4:press()
	await finish()
	check(s.flags.farm==4)
	await visit("Bakery")
	await finish()
	check(s.phase=="walk")
	var skip="--skip" in OS.get_cmdline_user_args()
	if not skip:
		await visit("Clinic")
		v.player.position=Vector2(-23,43)
		press()
		await finish()
		await visit("")
		for pos in [Vector2(1298,1220),Vector2(300,467),Vector2(873,777)]:
			v.player.position=pos
			press()
			await finish()
		for key in ["zhou","chen","xu","boots"]:check(s.flags.has(key))
	await reload_save()
	check(s.phase=="walk" and s.flags.farm==4 and s.flags.has("boots")!=skip)
	await visit("Kitchen")
	v.player.position=Vector2(10,83)
	press()
	press()
	await shoot("dinner")
	await finish()
	check(s.phase=="photo")
	v.player.position=Vector2(0,14)
	press()
	await shoot("photo")
	if skip:
		for i in s.data.photo.size()-1:press()
		press(KEY_DOWN)
	await finish()
	check(s.phase=="night" and s.flags.job==int(skip))
	await visit("")
	v.player.position=Vector2(576,1202)
	await physics_frame
	await physics_frame
	press(KEY_E)
	await reload_save()
	check(s.flags.lamp and s.dusk.night and s.flags.job==int(skip))
	await visit("PlayerHome")
	v.player.position=Vector2(-86,52)
	press()
	await finish()
	check(s.phase=="end")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	print("PASS ",s.flags)
	quit()
