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
	for i in 100:
		if not s.locked():return
		if s.dialog.visible:
			if s.dialog.cinematic and s.dialog.lines.size()==5:
				await shoot("reunion" if s.phase=="case" else "festival")
			if s.dialog.cinematic and s.dialog.lines.size()==4 and s.phase=="case":
				check(s.dialog.badge.text=="林春梅 · 妈妈" and s.sounds.theme.playing)
				await shoot("mom")
			if s.dialog.body.text.contains("万一有人来"):await shoot("porch")
			if s.dialog.choices==s.data.lamp_answer:
				press(KEY_DOWN)
				if "--skip" in OS.get_cmdline_user_args():press(KEY_DOWN)
			press()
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
		await transition_done()
		check(not v.indoors.room)
	if key=="" :return
	v.player.position=v.get_node("Village/"+key).position+Vector2(0,18)
	await physics_frame
	await process_frame
	press()
	await transition_done()
	check(s.place()==key)

func transition_done():
	for tick in 100:
		await process_frame
		if not v.indoors.busy:break
	await process_frame
	check(not v.indoors.busy)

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
	check(s.phase=="home" and s.flags.known.has("ma") and s.flags.known.has("xiao"))
	v.toggle_guide()
	await shoot("guide")
	v.toggle_guide()
	await visit("PlayerHome")
	await shoot("home")
	await finish()
	check(s.phase=="settle" and s.calendar.day==1)
	var skip="--skip" in OS.get_cmdline_user_args()
	await shoot("settle")
	if not skip:
		v.player.position=Vector2(68,46)
		press()
		await finish()
		check(s.flags.called)
		await visit("Bakery")
		check(s.dialog.badge.text=="阿禾 · 一起长大的朋友")
		await shoot("friend")
		await finish()
		check(s.flags.early_bakery and s.phase=="settle")
		await visit("")
		var before=s.calendar.minutes
		v.toggle_guide()
		await create_timer(0.12).timeout
		check(s.calendar.minutes==before)
		v.toggle_guide()
		await create_timer(0.12).timeout
		check(s.calendar.minutes>before)
		v.player.position=s.FIELD+Vector2(0,14)
		for i in 4:
			press()
			await finish()
		check(s.flags.farm==4)
		await shoot("field")
		await visit("PlayerHome")
		v.player.position=Vector2(-82,54)
		press()
		press(KEY_DOWN)
		await finish()
		check(s.calendar.minutes>=1050 and s.calendar.day==1)
		await shoot("evening_room")
		await visit("")
		await shoot("sunset")
		await visit("PlayerHome")
	v.player.position=Vector2(-82,54)
	press()
	await finish()
	check(s.phase=="bread" and s.calendar.day==2 and s.calendar.minutes<460)
	await shoot("morning")
	if not skip:
		press()
		await finish()
		check(s.calendar.day==3 and s.phase=="bread")
		check(s.plant.frame==2)
	await visit("Bakery")
	check(s.dialog.body.text==("先别进！" if skip else "先闭眼。"))
	await shoot("baker")
	await finish()
	check(s.phase=="walk")
	if not skip:
		s.calendar.advance(120)
		s.refresh()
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
	check(s.phase=="walk" and s.flags.farm==(0 if skip else 4) and s.flags.has("boots")!=skip)
	check(s.calendar.day==(2 if skip else 3))
	await shoot("daylight")
	await visit("Kitchen")
	v.player.position=Vector2(10,83)
	press()
	press()
	press()
	if not skip:
		press(KEY_DOWN)
		press()
		check(s.phase=="walk" and not s.locked())
		press()
		press()
		press()
	press()
	await create_timer(1.8).timeout
	await shoot("arrivals")
	for i in 50:
		if s.dialog.visible:break
		await create_timer(0.1).timeout
	await shoot("dinner")
	await finish()
	check(s.phase=="photo" and s.flags.known.size()==6)
	v.player.position=Vector2(0,14)
	press()
	await shoot("photo")
	if skip:
		for i in 80:
			if s.dialog.visible:
				if s.dialog.choices==s.data.jobs and s.dialog.lines.is_empty():break
				press()
			else:await create_timer(0.1).timeout
		press(KEY_DOWN)
	await finish()
	check(s.phase=="night" and s.flags.job==int(skip))
	await visit("")
	await shoot("night")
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
	await after_first()

func after_first():
	check(s.calendar.advance(10000) and s.calendar.minutes==s.calendar.LIMIT)
	check(not s.calendar.advance(1))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path))
	print("PASS ",s.flags)
	quit()
