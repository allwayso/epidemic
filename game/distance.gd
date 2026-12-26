extends RefCounted

var s
var l:
	get:return s.life
var outdoors:
	get:return s.place==""
var day:
	get:return s.clock.day-int(l.weekend)
var fading:
	get:return s.clock.day-int(l.get("diagnosis",s.clock.day))
var rain
var thoughts={}

func _init(controller):
	s=controller
	rain=preload("res://rain.gd").new()
	s.story.add_child(rain)
	s.story.move_child(rain,0)
	rain.hide()

func wake():
	thoughts.clear()
	if day==1:
		await s.say("distance")
	elif day==2:
		if not l.has("parcel"):await s.say("other_hands")
		elif l.parcel=="carried":await s.say("collect")
		else:await s.say("received")
		l.erase("parcel")
		await s.say("light_letter")
	elif day==3:
		l.first_case=true
		s.stage="visits"
		await s.say("confirmed")
		if l.get("lit",false):await s.say("saw_lamp")
	elif s.chapter==3 and l.has("father") and l.has("doctor"):
		l.chapter=4
		s.stage="mail"
		l.no_food=true
		await s.say("missing")
	elif s.stage=="habits":
		if fading==1:
			await s.say("followup")
		if fading==2:
			await s.say("quiet_day")
			if l.has("memory"):await s.tell("牵挂簿",l.memory)
		if fading>=3:
			l.chapter=5
			s.stage="restore"
			await s.say("reopen")

func layout():
	var stage=s.stage
	rain.visible=s.chapter==3 and outdoors
	if outdoors:
		if s.chapter==3:
			for x in [846,940]:
				s.put("crate",x,747)
			for x in [811,882,953]:s.put("plank",x,950)
			s.put("notice",960,980)
			s.put("chair",1216,480)
			s.put("chair",1240,480)
		else:
			s.festival.setup_table("stack")
		if s.chapter==5 and l.get("chair_home",false):s.put("chair",959,958)
	if s.chapter==3:isolation()
	else:recovery()
	if s.chapter>=4:
		personal()
		care()
	if s.stage=="epilogue":
		s.point("end","我的家",613,1199,"拉绳","回家决定今晚的灯",24)
	elif s.stage=="settled":
		s.point("bed","PlayerHome",-105,47,"过夜","尾声 · 自由生活")
		s.point("ending","我的家",613,1199,"翻看末页","",25)

func isolation():
	s.point("communique","老树广场",960,992,"看通告")
	if day==1:
		if not l.has("parcel"):
			s.point("parcel","公共厨房",809,1196,"取饭盒","公共厨房东边取饭盒",25)
			if outdoors:
				s.put("crate",809,1196)
				s.npc("he",853,1195,"left","item_bread")
		elif l.parcel=="carried":
			s.carry("crate")
			s.point("leave_box","木工作坊",1302,1204,"放饭盒","送到工坊门外的凳子上",25)
			if outdoors:s.put("stool",1302,1204)
		s.point("bed","PlayerHome",-105,47,"睡到明天","回家过夜，明早收信")
	elif day==2:
		if not l.has("lit"):
			s.point("watch","我的家",635,1208,"等到八点","家门东侧等八点亮灯",24)
		s.point("bed","PlayerHome",-105,47,"休息","回家过夜")
	else:
		var father=not l.has("father")
		var doctor=not l.has("doctor")
		s.point("father","木工作坊",1302,1208,"隔窗说话","隔窗看看老周和小满" if father else "",27)
		s.point("doctor","诊所",1232,498,"听知秋说明","去诊所西侧听说明" if doctor else "",26)
		if outdoors:
			s.npc("xiao",1303,1191,"down","braid")
			s.npc("zhou",1322,1192,"left")
			s.npc("xu",1232,498,"down","notes")
		if not father and not doctor:
			s.point("bed","PlayerHome",-105,47,"过夜","回家过夜，明早收复诊信")
	if day<=2:
		if outdoors:s.npc("xu",1232,498,"down","notes")
		s.point("rain_doctor","诊所",1232,498,"隔雨棚问候")
	if day==2:
		if outdoors:s.npc("xiao",1309,1192,"down","letter")
		s.point("wave","木工作坊",1302,1208,"隔窗挥手","",25)
	for room in ["Clinic","Carpenter","Bakery","SpringHome","OrchardHouse","Kitchen"]:
		var door=s.story.village.get_node(room).position
		s.point("shut_"+room,s.PLACE[room],door.x,door.y+12,"看门条","",25)

func recovery():
	match s.stage:
		"mail":
			if not l.has("strawberry"):
				s.point("break","SpringHome",-16,70,"坐在妈妈旁边","到隔壁家吃早饭",36)
			else:s.point("test","Clinic",-28,32,"看回访记录","到诊所回访",36)
		"write":
			s.point("write","PlayerHome",-9,62,"写下提醒","回家在圆桌旁写牵挂簿",32)
		"habits":
			s.point("bed","PlayerHome",-105,47,"记下今天","回家写日记，睡到明早")
			s.point("edit","PlayerHome",-9,62,"翻牵挂簿","",24)
		"restore":
			s.point("timetable","火车站",789,1424,"看新时刻表","看车站门口的新时刻表",28)
		"supper":
			s.point("noodles","SpringHome",-16,70,"坐下来","去妈妈家吃面",36)
		"choose":
			s.point("eighth","火车站",942,1440,"第八把椅子","到站台看看那把椅子",33)
		"bring":
			s.carry("chair")
			s.point("set_down","老树广场",959,958,"摆在老地方","搬回老树下的长桌旁",35)

func personal():
	if not l.has("tickets") and s.stage in ["habits","restore","supper"]:
		s.point("tickets","Bakery",12,32,"帮忙收拾","面包店 · 两张车票" if s.stage=="habits" else "",40)
		if s.place=="Bakery":s.npc("he",12,32,"down","letter")
	elif l.has("tickets"):
		s.point("bakery_note","Bakery",12,32,"看炉边的字","",36)
	if s.stage in ["habits","restore","supper","settled"]:
		if outdoors:
			s.npc("chen",306,462,"right","item_apple")
			if l.get("orchard",0)!=1:s.put("tree_sapling",342,457)
			if l.get("orchard",0)==2:s.put("tree_sapling",445,1160)
		s.point("tree","老果园",306,462,"看橘子树","果园 · 第七棵树" if not l.has("orchard") and s.stage=="habits" else "")
	if s.place=="Clinic":s.npc("xu",-28,32,"right","notes")
	if s.stage!="mail" or not l.has("strawberry"):s.point("sketch","Clinic",-28,32,"翻速写本")
	if s.place=="SpringHome":
		for child in s.scene_root.get_node("table").get_children():child.hide()
		s.put("item_strawberry" if s.stage=="mail" else "soup",-20,56).z_index=1
		s.npc("ma",-47,71,"right","soup" if s.stage in ["supper","choose"] else "item_strawberry")
		if s.stage not in ["supper","mail"]:s.point("chatter","SpringHome",-47,67,"陪妈妈坐坐")
	if s.place=="Carpenter":
		s.npc("zhou",-37,80,"right","braid")
		s.point("workshop","Carpenter",-37,80,"和老周聊聊")
	if s.place=="PlayerHome" and l.has("strawberry"):
		s.point("berries","PlayerHome",106,34,"看照片背面","",23)
		s.put("print",106,32)

func care():
	# These interactions stay available when unprompted thoughts stop.
	if s.stage not in ["habits","restore","supper","choose","epilogue","settled"]:return
	s.point("call","PlayerHome",68,31,"旧电话","",26)
	if l.get("egg_day",-1)!=s.clock.day and not l.has("holding_egg"):
		s.point("egg","Kitchen",106,54,"水煮蛋","",26)
	if outdoors:
		s.npc("xiao",893,783,"left","rods" if l.has("fish_day") else "")
		if l.has("fish_day") and l.fish_day<s.clock.day:s.put("rods",913,785)
	s.point("bridge","老石桥",893,783,"递鸡蛋" if l.has("holding_egg") else "聊聊","",27)

func tick(_delta):
	rain.visible=s.chapter==3 and outdoors and not s.story.world.guide.visible
	if s.chapter==3 and day==2 and s.clock.minutes>=1200 and not l.has("lit"):
		eight(true)
		return
	if s.stage!="habits" or fading>=2:return
	var cue=""
	if fading==0 and s.place=="Kitchen" and s.story.near(Vector2(106,54),76):cue="小满说，桥上等鱼咬钩最容易饿。"
	if s.place=="PlayerHome" and s.story.near(Vector2(68,31),67) and l.get("dialed",-1)!=s.clock.day:cue="今天还没听到妈妈的声音。"
	if fading==0 and outdoors and s.story.near(Vector2(1216,896),88):cue="阿禾把海边的车票放在哪儿了？" if not l.has("tickets") else ""
	if cue!="" and not thoughts.has(cue):
		thoughts[cue]=true
		s.note(cue,4.5)

func eight(automatic=false):
	s.story.waiting=true
	var old=s.place
	var pos=s.hero.position
	var ret=s.story.inside.return_position
	await s.jump(1199)
	await s.story.fade_to(1)
	if old!="":s.story.inside.leave()
	s.hero.position=Vector2(598,1205)
	s.place=""
	s.rebuild()
	s.story.refresh()
	var view=Camera2D.new()
	view.position=Vector2(880,1122)
	view.zoom=Vector2(0.66,0.66)
	s.story.world.add_child(view)
	view.make_current()
	await s.story.fade_to(0)
	l.lit=await s.say("eight",["点亮我家的灯","今晚熄灯休息"])==0
	s.f.lamp=l.lit
	s.clock.minutes=1200
	for lamp in s.story.dusk.lamps:
		if lamp.get_parent().name=="PlayerHome" and not l.lit:
			lamp.texture=s.story.dusk.OFF
			lamp.get_node("Glow").enabled=false
			continue
		lamp.texture=s.story.dusk.ON
		lamp.get_node("Glow").enabled=true
		await s.wait(0.13)
	s.story.refresh()
	await s.wait(0.55)
	await s.say("lights" if l.lit else "dark")
	await s.story.fade_to(1)
	view.queue_free()
	s.story.world.camera.make_current()
	s.hero.position=pos
	if old!="":
		s.story.inside.enter(s.story.village.get_node(old))
		s.story.inside.return_position=ret
		s.hero.position=pos
	s.story.last_room=s.story.place()
	s.rebuild()
	s.story.refresh()
	await s.story.fade_to(0)
	if automatic:s.finish()

func sleep():
	if day==2 and not l.has("lit"):await eight()
	if s.stage=="habits":
		var entry=s.text["entry"+str(mini(2,fading))].duplicate()
		if l.get("dialed",-1)==s.clock.day:entry.append("日记|给妈妈打了电话。")
		if l.get("fed",-1)==s.clock.day:entry.append("日记|送出一个鸡蛋。")
		await s.story.dialog.play(entry)
	await s.dawn()
	if s.stage!="settled":await wake()

func use(id):
	match id:
		"bed":await sleep()
		"parcel":
			await s.gesture()
			l.parcel="carried"
			await s.say("parcel")
		"leave_box":
			await s.gesture("offer")
			l.parcel="done"
			await s.say("drop")
		"wave":
			s.cast.xiao.emote("wave")
			await s.gesture("wave")
			await s.say("wave")
		"watch":await eight()
		"rain_doctor":await s.say("rain_doctor")
		"communique":await s.say("district" if day<3 else "board_case")
		"father":
			if l.has("father"):await s.say("braid_again")
			else:
				s.cast.zhou.hold("braid")
				s.cast.zhou.emote("offer")
				await s.say("father")
				s.cast.xiao.emote("hop")
				await s.say("braid")
				l.father=true
		"doctor":
			await s.say("report" if not l.has("doctor") else "repeat")
			l.doctor=true
		"break":
			await sit()
			await s.say("berry")
			l.strawberry=await s.say("share",["坐下分一颗","让她慢慢吃"])
			if l.strawberry==0:
				s.carry("item_strawberry")
				await s.gesture("offer")
				await s.say("sweet")
			await s.say("postcard")
		"test":
			await s.say("test")
			await s.say("remember" if s.f.has("called") else "forgot")
			await s.say("uncertainty")
			s.stage="write"
		"write","edit":
			await write_note()
			if id=="write":
				s.stage="habits"
				l.diagnosis=s.clock.day
				await s.say("keep")
		"egg":
			l.egg_day=s.clock.day
			if await s.say("plain_egg",["装进口袋","自己吃掉"])==0:l.holding_egg=true
		"bridge":
			if l.has("holding_egg"):
				s.carry("item_egg")
				await s.gesture("offer")
				s.cast.xiao.emote("hop")
				l.erase("holding_egg")
				l.fed=s.clock.day
				if not l.has("fish_day"):
					l.fish_day=s.clock.day
					await s.say("fish_later")
				else:await s.say("thanks")
			elif l.has("fish_day") and l.fish_day<s.clock.day:await s.festival.fish()
			else:await s.say("play")
		"call":
			l.dialed=s.clock.day
			await s.say("call_back")
		"tickets":
			s.cast.he.emote("offer")
			l.tickets=await s.say("tickets",["收下两张","各留一张","把票还给她"])
			await s.say("ticket"+str(l.tickets))
			await s.say("goodbye")
		"tree":
			if l.has("orchard"):await s.say("tree"+str(int(l.orchard)))
			else:
				l.orchard=await s.say("tree",["留在这里","帮忙换苹果树","移一株到家里"])
				await s.gesture("nod")
				await s.say("tree"+str(l.orchard))
		"timetable":
			await s.say("train_change")
			s.stage="supper"
		"noodles":
			await s.jump(1080)
			await sit()
			s.cast.ma.emote("offer")
			await s.say("noodles")
			await s.wait(1)
			await s.story.show_cg(preload("res://cg/supper.png"),s.text.answer.slice(0,4))
			await s.story.dialog.play(s.text.answer.slice(4))
			s.stage="choose"
		"eighth":
			l.chair_home=await s.say("eighth",["把椅子搬回长桌","留在站台等人"])==0
			if l.chair_home:
				s.stage="bring"
				await s.gesture()
			else:
				await s.say("leave_seat")
				s.stage="epilogue"
		"set_down":
			await s.gesture()
			await s.say("at_table")
			s.stage="epilogue"
		"end":await last_light()
		"ending":await epilogue()
		_:
			if id.begins_with("shut_"):await s.say("district")
			else:await s.say(id)

func sit():
	await s.story.fade_to(1,0.22)
	s.hero.position=Vector2(21,71)
	s.pose("left")
	s.cast.ma.z_index=1
	await s.story.fade_to(0,0.22)

func write_note():
	var choice=await s.say("write",["每周给妈妈打电话","给桥边的孩子带蛋","留一张空白页"])
	if choice==2:l.erase("memory")
	else:l.memory=["星期五。给妈妈打个电话。她总说不用打，其实会一直等。","经过厨房，拿一颗水煮蛋。小满在桥边等鱼，容易饿。"][choice]
	if l.has("memory"):await s.tell("牵挂簿",l.memory)
	else:await s.say("blank")

func last_light():
	await s.jump(1200)
	var lines=s.text.pull.duplicate()
	if s.f.has("first_light"):lines.append_array(s.text["first"+str(int(s.f.first_light))])
	s.f.lamp=await s.story.dialog.play(lines,["点亮晚安灯","今晚早点睡"])==0
	l.final_lamp=s.f.lamp
	s.story.refresh()
	await s.wait(0.6)
	await epilogue()
	s.stage="settled"
	await s.open_scene("PlayerHome",Vector2(-82,54))
	s.story.inside.return_position=Vector2(576,1202)
	await s.dawn()

func epilogue():
	var lines=s.text.chair_back if l.chair_home else s.text.chair_there
	lines=lines.duplicate()
	if l.has("tickets"):lines.append_array(s.text["ticket_end"+str(int(l.tickets))])
	if l.has("orchard"):lines.append_array(s.text["tree_end"+str(int(l.orchard))])
	if l.has("memory"):lines.append("牵挂簿|"+l.memory)
	if l.has("fed"):lines.append_array(s.text.two_rods)
	lines.append_array(s.text.lamp_on if l.final_lamp else s.text.lamp_off)
	await s.story.dialog.play(lines)
	await s.story.fade_to(1,0.85)
	await s.say("credits")
	await s.story.fade_to(0,0.65)
