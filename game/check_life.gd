extends "res://check_story.gd"
var a
var alt="--skip" in OS.get_cmdline_user_args()
var grids={}
var tested=[]
var seen={}
var shot_ids={}

func check(ok):
	if not ok:
		push_error("check failed: "+str(tested.slice(-4))+" at "+str(v.player.position)+" "+s.place()+" focus "+str(s.hotspot())+" "+str(s.dialog.body.text))
		print_stack()
		quit(1)

func test():
	if "--whole" in OS.get_cmdline_user_args():
		await super.test()
		return
	var path="user://chapter_test_"+str(OS.get_process_id())+".json"
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"phase":"end","x":576,"y":1202,"day":2 if alt else 3,"minutes":1200,"job":int(alt),"farm":0 if alt else 4,"sown":1,"known":{"xiao":true,"ma":true,"he":true,"chen":true,"zhou":true,"xu":true}}))
	file.close()
	v=load("res://village.tscn").instantiate()
	root.add_child(v)
	v.start_story(true)
	s=v.story
	press()
	await physics_frame
	await visit("PlayerHome")
	await after_first()

func navgrid():
	var table=s.place()=="" and a.life.has("wood") and a.chapter!=3
	var key=s.place()+str(table)
	if grids.has(key):return grids[key]
	var g=AStarGrid2D.new()
	var outside=s.place()==""
	var cell=8 if outside else 2
	g.region=Rect2i(0,0,224,200) if outside else Rect2i(-74,0,149,59)
	g.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	var obstacles=v.get_node("Obstacles") if outside else v.indoors.room.get_node("Collision")
	for obj in obstacles.get_children():
		var r=Rect2(obj.position-obj.shape.size/2,obj.shape.size).grow(5)
		for x in range(floori(r.position.x/cell),ceili(r.end.x/cell)+1):
			for y in range(floori(r.position.y/cell),ceili(r.end.y/cell)+3):
				var p=Vector2i(x,y)
				if g.is_in_boundsv(p) and r.has_point(Vector2(x*cell,y*cell-4)):g.set_point_solid(p)
	if table:g.fill_solid_region(Rect2i(103,117,16,3))
	grids[key]=g
	return g

func approach(id):
	if s.place()!=a.targets[id].room:await visit(a.targets[id].room)
	check(a.targets.has(id))
	var pt=a.targets[id]
	var g=navgrid()
	var cell=8 if s.place()=="" else 2
	var start=Vector2i(112,124) if s.place()=="" else Vector2i(0,48)
	var center=Vector2i((pt.pos/cell).round())
	for r in range(int(pt.r/cell),-1,-1):
		for d in [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i(1,1),Vector2i(-1,1)]:
			var dest=center+r*d
			if g.is_point_solid(dest):continue
			v.player.position=Vector2(dest*cell)
			if a.hot()!=id or g.get_id_path(start,dest).is_empty():continue
			await physics_frame
			await process_frame
			if a.hot()==id:return
	check(false)

func lines(options=[]):
	var branch=0
	for i in 240:
		if not s.locked():break
		if a.float_game.visible:
			if not seen.has("float"):
				await shoot("fishing")
				seen["float"]=true
			await create_timer(0.09).timeout
			if a.float_game.elapsed>=a.float_game.bite:press()
		elif s.dialog.visible:
			if s.dialog.lines.is_empty() and not s.dialog.choices.is_empty():
				var pick=options[branch] if branch<options.size() else 0
				for n in pick:press(KEY_DOWN)
				branch+=1
			for key in shot_ids:
				if not seen.has(key) and (s.dialog.body.text.replace("\n","").contains(key) or s.dialog.badge.text.contains(key)):
					seen[key]=true
					await shoot(shot_ids[key])
			press()
		else:await create_timer(0.06).timeout
	check(not s.locked() and branch>=options.size())
	await process_frame

func use(id,options=[],picture=""):
	tested.append(id)
	print(a.clock.caption()," ",a.stage," ",id)
	if not a.targets.has(id):
		print("missing ",id," in ",a.targets.keys())
		check(false)
		return
	await approach(id)
	if picture!="":await shoot(picture)
	press()
	await lines(options)

func rejoin():
	await reload_save()
	a=s.season
	await process_frame
	check(a.active)

func after_first():
	check(s.calendar.date_text(1)=="04月06日 周一")
	if "--whole" in OS.get_cmdline_user_args():check(s.flags.first_light==(2 if alt else 1))
	for n in range(1,35):
		var sat=s.calendar.saturday_from(n)
		check(sat>=n and sat<n+7 and s.calendar.date_text(sat).contains("周六"))
	var rail=s.dusk
	for chapter in [1,2,3,4,5]:
		for stop in [480,1020,1044]:
			rail.train_at(stop,chapter)
			check(rail.train.visible==(chapter in [1,2] or (chapter==5 and stop!=1044)))
		rail.train_at(700,chapter)
		check(not rail.train.visible)
	v.player.position=Vector2(-82,54)
	press()
	a=s.season
	shot_ids={"半朵白花":"group","我每天起床":"doctor","那锅汤":"soup","要是你饿了":"eighth","春见村昨夜":"report","八点差一分钟":"lit","我喜欢吃两个蛋":"noodles","照片背面":"berry_photo","记得啊。":"noodles2","从工坊到面包店":"eight_lamps","妈妈想了一会儿":"answer","我把手":"hand"}
	await lines()
	check(a.stage=="prep")
	await use("breakfast")
	v.toggle_guide()
	await shoot("tasks")
	v.toggle_guide()
	var previous=a.track
	press(KEY_Q)
	check(a.track!=previous)
	press(KEY_J)
	check(s.dialog.visible)
	await lines()
	await use("board",[],"notice")
	if not alt:
		await use("egg")
		await use("give")
		await use("crop")
		await use("cook",[0,0,1,0,0],"salad")
		await use("lift")
		await rejoin()
		check(a.stage=="planks")
		await use("put_down",[],"wood")
	await use("petal0")
	await use("petal2")
	await use("press")
	await use("bakery",[int(alt)])
	if alt:
		await use("gloves")
		await use("lift")
		await use("put_down",[1])
	await use("bed")
	if alt:
		await use("garden")
		await use("cook",[1,1,0,0])
	else:
		await use("fish")
		check(a.life.fished)
	check(a.festival.ready())
	await use("board",[1])
	check(a.stage=="prep")
	if "--late" in OS.get_cmdline_user_args():
		a.clock.minutes=1150
		await use("board")
		check(a.stage=="prep")
		await use("bed")
	await use("board")
	await use("bed")
	await use("feast")
	await use("bowl",[int(alt)],"table")
	await use("chair")
	await use("snap",[],"snap")
	if not alt:v.player.position=Vector2(a.life.seat,972)
	await create_timer(5.15 if alt else 0.25).timeout
	await lines()
	check(a.stage=="dinner" and a.festival.assisted==alt)
	await use("leave")
	await use("bed",[int(alt)])
	await rejoin()
	await use("album")
	for n in 10:
		if a.stage!="after":break
		await use("bed")
	check(a.life.market and a.clock.day==int(a.life.weekend) and a.clock.caption().contains("周六"))
	await use("cancel")
	await use("bowls",[int(alt)])
	if not alt:await use("deliver")
	await use("take")
	await use("station",[int(alt)])
	await use("bed")
	check(a.stage=="quiet")
	await final_chapters()

func final_chapters():
	check(a.clock.day==a.life.weekend+1)
	if not alt:
		await use("parcel",[],"rain")
		await use("leave_box")
	await use("bed")
	if not alt:
		await use("wave")
		await use("watch",[],"vigil")
		await rejoin()
		check(a.life.lit and a.clock.minutes>=1200)
	if alt and "--auto" in OS.get_cmdline_user_args():
		a.clock.minutes=1199.85
		await create_timer(0.32).timeout
		check(s.locked())
		await lines([1])
		check(not a.life.lit and a.clock.minutes>=1200)
		await use("bed")
	else:await use("bed",[1] if alt else [])
	check(a.clock.day==a.life.weekend+3 and a.stage=="visits" and a.life.first_case)
	check(a.life.lit!=alt)
	await rejoin()
	await use("shut_Kitchen")
	await use("doctor" if alt else "father",[],"outside")
	await use("father" if alt else "doctor")
	await use("bed")
	check(a.chapter==4 and a.stage=="mail")
	await use("break",[int(alt)],"strawberries")
	await use("test")
	await use("write",[2 if alt else 0])
	check(a.stage=="habits")
	if not alt:
		await use("tickets",[1])
		await use("tree",[2])
		await use("sketch")
		await use("call")
	await use("bed")
	await use("bed")
	check(a.winter.fading==2)
	await approach("egg")
	check(a.moment<=0 or not a.message.contains("饿"))
	check(a.hot()=="egg")
	await use("egg")
	await use("bridge")
	check(a.life.fed==a.clock.day)
	await rejoin()
	check(a.life.has("memory")!=alt)
	await use("bed")
	check(a.chapter==5 and a.stage=="restore")
	check(a.life.get("tickets",-1)==(-1 if alt else 1))
	await use("timetable")
	await use("noodles")
	await use("eighth",[int(alt)])
	if not alt:await use("set_down")
	await use("end",[int(alt)],"last_light")
	check(a.stage=="settled" and a.life.final_lamp!=alt and a.life.chair_home!=alt)
	await rejoin()
	await use("ending")
	await use("bed")
	check(a.stage=="settled")
	complete_route()

func complete_route():
	for suffix in ["",".png"]:
		if FileAccess.file_exists(s.save_path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(s.save_path+suffix))
	print("PASS season ",alt," ",tested.size()," interactions ",a.clock.caption()," ",a.stage)
	quit()
