extends RefCounted

var s
var l:
	get:return s.life
var outdoors:
	get:return s.place==""
const TABLE=Vector2(882,950)
const SPOTS={"chen":Vector2(842,931),"xiao":Vector2(882,931),"he":Vector2(922,931),"zhou":Vector2(804,949),"ma":Vector2(842,961),"xu":Vector2(882,961)}
var elapsed=0.0
var assisted=false
var plank

func _init(controller):
	s=controller

func ready():
	return l.has("veg") and l.has("wood") and l.has("bread")

func setup_table(kind):
	# The eighth seat faces the southbound path to the station.
	var body=StaticBody2D.new()
	body.position=Vector2(882,941)
	var bounds=CollisionShape2D.new()
	bounds.shape=RectangleShape2D.new()
	bounds.shape.size=Vector2(120,17)
	body.add_child(bounds)
	s.scene_root.add_child(body)
	s.pieces.append(body)
	if Rect2(817,931,130,29).has_point(s.hero.position):s.hero.position.y=965
	for x in [842,882,922]:
		s.put("table",x,950)
		if kind!="bare":
			for y in [927,967]:
				if kind=="stack":s.put("chair_down",x+(-9 if y<950 else 9),937)
				else:s.put("chair" if y==927 else "chair_back",x,y)
	if kind=="bare":return
	if kind=="stack":
		s.put("chair_down",882,938)
		return
	s.put("chair",804,949)
	if kind in ["feast","full"]:
		s.put("ox" if l.bread==1 else "item_wheat",919,939).z_index=1
		s.put("item_apple",853,939).z_index=1
		if s.stage!="bowl":s.put("item_radish",883,939).z_index=1
		if s.stage not in ["bowl","chair"]:
			s.put("bowl",int(l.get("seat",922))-10,945).z_index=2
	if kind in ["full","empty"]:
		s.put("chair_back",959,958)
		s.put("letter",951,939).z_index=1
		s.put("bowl",952,936).z_index=2
	if kind=="empty":return
	for id in SPOTS:
		if id=="xu" and s.stage in ["snap","run"]:continue
		var pos=SPOTS[id]
		if id=="xu":pos.x=902 if l.get("seat",922)==882 else 882
		s.npc(id,pos.x,pos.y,"down" if pos.y<935 else ("right" if id=="zhou" else "up"))


func layout():
	var day=s.clock.day
	var stage=s.stage
	var prep=stage in ["prep","planks"]
	if outdoors:
		if l.has("wood") and prep:setup_table("bare")
		if stage in ["eve","festival","bowl","chair","snap","run","dinner","after","weekend","bowls","delivery","take_chair"]:
			var kind="empty"
			if stage in ["eve","festival"]:kind="bare"
			if stage in ["bowl","chair"]:kind="feast"
			if stage in ["snap","run","dinner"]:kind="full"
			setup_table(kind)
		if stage in ["station","homeward"]:setup_table("stack")
		if l.has("notice"):s.put("notice",958,982)
		if l.has("veg"):s.put("item_radish",949,985)
		if l.has("wood"):s.put("plank",960,990).scale=Vector2(0.38,0.5)
		if l.has("bread"):s.put("flower",972,982)
	if stage=="prep":
		layout_prep()
	elif stage=="planks":
		s.point("put_down","老树广场",868,944,"放下桌板","过石桥，抬到广场老树下",46)
		if outdoors:
			s.follow=s.npc("zhou",s.hero.position.x-26,s.hero.position.y,"right")
			plank=s.put("plank",s.hero.position.x-13,s.hero.position.y-9)
			plank.z_index=3
			s.point("pause","木工作坊",1155,1110,"歇一会儿","",56)
	elif stage=="eve":
		s.point("bed","PlayerHome",-105,47,"写日记","回家睡一觉，明天开席")
		s.point("poster","老树广场",960,992,"诊所通告")
	elif stage=="festival":
		s.point("feast","老树广场",880,950,"走进宴席","下午去老树下赴宴",68)
		if outdoors:
			s.npc("ma",826,948,"right","item_radish")
			s.npc("zhou",929,966,"up","plank")
			s.npc("he",939,924,"left","ox" if l.bread==1 else "item_wheat")
	elif stage=="bowl":
		s.point("bowl","老树广场",880,958,"摆春菜","把春菜摆到长桌中间",52)
		s.carry("item_radish")
	elif stage=="chair":
		s.point("chair","老树广场",956,959,"放椅子","把第八把椅子放在桌子右端",34)
		s.carry("chair")
	elif stage in ["snap","run"]:
		if outdoors:
			s.put("camera",885,1035)
			var xu=s.npc("xu",910,1034,"up")
			if stage=="run":s.follow=xu
		if stage=="snap":s.point("snap","老树广场",885,1035,"按定时快门","到长桌南边的相机旁",26)
		else:s.point("run","老树广场",l.seat,971,"入镜","跑回自己的椅子旁",22)
	elif stage=="dinner":
		s.point("leave","老树广场",882,1006,"离席","吃好后到长桌南边离席",21)
		for id in SPOTS:
			var pt=SPOTS[id]
			s.point("chat_"+id,"老树广场",pt.x,pt.y,"聊一聊","",26)
	elif stage=="after":
		s.point("bed","PlayerHome",-105,47,"睡到明早","回家休息 · 周六聚餐" if day>l.photo_day else "回家休息，明早收合照")
		s.point("poster","老树广场",960,992,"看公告")
		if s.place=="" and day>l.photo_day:
			s.npc("chen",306,462)
			s.point("casual_chess","老果园",306,462,"下一盘棋")
		if day>=l.photo_day+2:
			s.point("visit_xu","Clinic",-28,32,"询问近况","",30)
			if s.place=="Clinic":s.npc("xu",-28,32)
	elif stage=="weekend":
		s.point("cancel","Kitchen",0,70,"帮忙开饭","去公共厨房准备周末晚饭",41)
		if s.place=="Kitchen":s.npc("ma",71,38,"left","soup")
	elif stage=="bowls":
		s.point("bowls","Kitchen",-55,14,"拿七只碗","到厨房北墙的柜子拿碗",37)
		if s.place=="Kitchen":
			s.npc("ma",71,38,"left","soup")
			s.npc("xu",56,84,"up","notice")
			s.npc("he",46,47,"right","item_bread")
			s.npc("zhou",-91,78,"right")
	elif stage=="delivery":
		s.point("deliver","老果园",475,430,"送汤","把带盖的汤碗送到陈伯家",35)
		s.carry("soup")
		if outdoors:s.npc("chen",475,430,"down")
	elif stage=="take_chair":
		s.point("take","老树广场",959,959,"接过椅子","去广场收最后一把椅子",40)
		if outdoors:
			s.npc("zhou",856,961,"up")
			s.npc("xiao",935,967,"left","bowl")
	elif stage=="station":
		s.point("station","火车站",942,1440,"放在檐下","把椅子搬到车站东侧屋檐下",40)
		s.carry("chair")
		if outdoors:s.follow=s.npc("xiao",s.hero.position.x+21,s.hero.position.y,"down","letter")
	elif stage=="homeward":
		s.point("bed","PlayerHome",-105,47,"休息","回家过夜，明天开始第三章")
		s.point("paper","火车站",942,1440,"读椅背上的字")
		if outdoors:
			s.put("chair",942,1440)
			s.put("notice",942,1429)
	if stage in ["prep","after","eve","festival"]:egg_layout()

func layout_prep():
	var target="筹备 %d/3 · "%(int(l.has("wood"))+int(l.has("veg"))+int(l.has("bread")))
	s.point("board","老树广场",960,992,"写下日期" if ready() else "看筹备画",("在广场公告栏约定祭期" if ready() else target+"广场公告栏"),37)
	if not l.has("veg"):
		if l.has("picked") or l.has("borrowed"):
			s.point("cook","Kitchen",-89,25,"拌春菜",target+"厨房左上角洗菜",35)
			if s.place=="Kitchen":s.npc("ma",-61,43,"left","item_radish")
		elif s.ready_crop():
			s.point("crop","我的家",392,1168,"收成",target+"采收院子里的萝卜")
		elif s.clock.day>=l.start+1:
			s.point("garden","春梅家",493,927,"搭把手",target+"帮妈妈收菜")
			if outdoors:s.npc("ma",493,927,"right","item_radish")
		else:s.point("garden","春梅家",493,927,"看菜地",target+"春梅家菜园明早可采")
	if not l.has("wood"):
		s.point("lift","老果园",306,462,"翻桌板",target+"果园找陈伯")
		if outdoors:
			s.npc("chen",306,462,"right")
			s.npc("zhou",351,468,"left")
			s.put("plank",328,484)
		if not l.has("gloves"):
			s.point("gloves","木工作坊",1302,1206,"取手套")
			if outdoors:s.put("gloves",1302,1206)
	if not l.has("bread"):
		if l.has("pressed"):
			s.point("bakery","Bakery",12,32,"送请柬",target+"进面包店送请柬",42)
			if s.place=="Bakery":s.npc("he",12,32)
		elif l.has("bouquet"):
			s.point("press","Clinic",-26,34,"压花",target+"去诊所压花")
			if s.place=="Clinic":
				s.npc("xu",-26,34,"right")
				s.npc("xiao",8,41,"left","flower")
			if outdoors:s.follow=s.npc("xiao",s.hero.position.x+16,s.hero.position.y,"left","flower")
		else:
			for i in 3:
				var x=[817,850,942][i]
				var y=[770,785,778][i]
				if l.has("petal"+str(i)):continue
				s.point("petal"+str(i),"老石桥",x,y,"采白花",target+"桥南采两束花",24)
				if outdoors:s.put("flower",x,y)
			if outdoors:s.npc("xiao",893,783,"left")
	s.point("bed","PlayerHome",-105,47,"睡到明天","回家休息，明天继续" if not ready() or s.clock.minutes>1020 else "")

func egg_layout():
	if not l.has("egg_day") or l.egg_day!=s.clock.day:
		if not l.has("holding_egg"):s.point("egg","Kitchen",106,54,"拿水煮蛋","",27)
	if l.has("holding_egg") or l.has("fish_day"):
		if l.has("bouquet") and not l.has("pressed"):return
		if outdoors and not s.cast.has("xiao"):s.npc("xiao",893,783,"left")
		if l.has("holding_egg"):s.point("give","老石桥",893,783,"送鸡蛋","",22)
		elif s.clock.day>l.fish_day:
			if outdoors:s.put("rods",909,779)
			s.point("fish","老石桥",893,783,"一起钓鱼","",23)
func tick(delta):
	if s.stage=="planks" and outdoors:
		var a=s.hero.position
		var b=s.follow.position
		plank.position=(a+b)/2-Vector2(0,11)
		plank.rotation=(a-b).angle()
		plank.scale.x=clampf(a.distance_to(b)/40,0.65,1.4)
		if abs(a.y-704)<75 and s.hero.velocity.length()>88 and not l.has("slow"):
			s.note("老周　慢点，桥窄。")
			l.slow=true
	if s.stage=="festival" and s.clock.minutes>=1020 and outdoors and not l.has("called"):
		call_to_feast()
	if s.stage=="run" and outdoors:
		elapsed+=delta
		s.countdown.show()
		s.countdown.text="快门  %d"%maxi(1,ceili(5-elapsed))
		if s.story.near(Vector2(l.seat,971),24) or elapsed>=5:take_photo()

func call_to_feast():
	s.story.waiting=true
	l.called=true
	var kid=s.npc("xiao",s.hero.position.x+48,s.hero.position.y+5,"left")
	await s.walk(kid,s.hero.position+Vector2(19,0)).finished
	kid.emote("hop")
	if await s.say("come",["一起过去","我一会儿来"])==0:
		await s.open_scene("",Vector2(880,998))
		await feast()
	s.finish()

func board():
	if not ready():
		var lines=s.text.board.duplicate()
		for key in ["veg","wood","bread"]:lines.append_array(s.text[key+("_yes" if l.has(key) else "_no")])
		await s.story.dialog.play(lines)
		return
	if s.clock.minutes>1020:
		await s.say("late")
		s.request="bed"
		return
	if await s.say("announce",["写下明天的日期","改天再写"])!=0:return
	l.notice=s.clock.day
	await s.gesture()
	await s.jump(1020)
	await s.say("radio")
	var xu=s.npc("xu",1005,901,"down","notice")
	await s.walk(xu,Vector2(983,1031)).finished
	xu.pose("left")
	await xu.emote("offer").finished
	s.put("notice",957,982)
	s.npc("he",1022,1035,"left")
	s.npc("chen",918,1018,"right")
	await s.say("poster")
	await s.say("flour")
	xu.emote("nod")
	await s.say("pin")
	s.stage="eve"

func prep(id):
	match id:
		"board":await board()
		"gloves":
			await s.gesture()
			await s.say("gloves")
			l.gloves=true
		"garden":
			if s.clock.day<=l.start:await s.say("garden")
			else:
				await s.gesture()
				s.cast.ma.emote("offer")
				await s.say("help")
				l.borrowed=true
		"crop":
			await s.gesture()
			s.f.farm=0
			l.picked=true
			await s.say("picked")
		"cook":
			await s.gesture()
			s.cast.ma.emote("offer")
			l.odd=await s.say("radish",["摆在正中","切片拌进去"])
			await s.say("recipe")
			for i in 3:
				var order=[["先撒盐","切薄片","直接装盘"],["拌一撮盐","装盘"],["装盘"]][i]
				while await s.tell("灶台",["洗掉泥沙，下一步呢？","切好了，下一步呢？","盐拌匀了。"][i],order)!=[1,0,0][i]:
					await s.say("retry"+str(i))
				s.carry("item_radish" if i<2 else "bowl")
				await s.gesture("offer")
			l.veg=true
			await s.say("done_salad")
		"lift":
			if await s.say("planks",["和老周一起抬","等一会儿再搬"])!=0:return
			await s.gesture()
			await s.say("measure")
			if not l.has("gloves"):await s.say("lend")
			s.stage="planks"
		"pause":await s.say("pause")
		"put_down":
			await s.gesture()
			l.side=await s.say("side",["刻痕朝上","刻痕朝下"])
			l.wood=true
			s.stage="prep"
		"press":
			await s.gesture()
			s.cast.xiao.emote("hop")
			await s.say("press")
			l.pressed=true
		"bakery":
			s.carry("letter")
			await s.gesture("offer")
			l.bread=await s.say("invitation",["一大穗麦子","一头小牛"])
			s.cast.he.emote("wave")
			await s.say("finish_invite")
			l.letter=s.clock.day
		_:
			if id.begins_with("petal"):
				await s.gesture()
				l[id]=true
				if int(l.has("petal0"))+int(l.has("petal1"))+int(l.has("petal2"))>=2:
					l.bouquet=true
					s.cast.xiao.emote("wave")
					await s.say("bouquet")
				else:await s.say("first_flower")

func use(id):
	match id:
		"bed":await bedtime()
		"egg":
			if await s.say("again_egg" if l.has("egg_day") else "egg",["装进口袋","自己吃掉"])==0:l.holding_egg=true
			l.egg_day=s.clock.day
		"give":
			s.carry("item_egg")
			await s.gesture("offer")
			s.cast.xiao.emote("hop")
			l.erase("holding_egg")
			if not l.has("fish_day"):
				l.fish_day=s.clock.day
				await s.say("fish_later")
			else:await s.say("thanks")
		"fish":await fish()
		"poster":
			if s.stage=="after" and not l.has("market"):
				await s.tell("广场公告栏","长桌先留在树下。下一顿公共晚饭在"+s.clock.date_text(int(l.weekend))+"。")
			else:await s.say("closed_market" if l.has("market") else "poster")
		"visit_xu":await s.say("waiting")
		"casual_chess":await s.tell("陈伯","你吃我的车？放下放下，那步我没看清。")
		"feast":await feast()
		"bowl":
			await s.gesture("offer")
			l.seat=882 if await s.say("seat",["中间靠小满","右边靠阿禾"])==0 else 922
			s.cast.zhou.hold("chair")
			await s.say("seat_eight")
			s.stage="chair"
		"chair":
			await s.gesture("nod")
			s.carry()
			s.put("chair_back",959,958)
			s.put("letter",951,939)
			s.put("bowl",952,936)
			s.cast.xiao.emote("hop")
			await s.jump(1020)
			await s.say("train")
			await s.say("timer")
			s.stage="snap"
		"snap":
			await s.gesture()
			elapsed=0.0
			s.stage="run"
		"run":await take_photo(false)
		"leave":
			await s.say("leave")
			l.photo_day=s.clock.day
			l.weekend=s.clock.saturday_from(s.clock.day+3)
			s.stage="after"
			await s.jump(1110)
		"cancel":
			await s.jump(1020)
			var xu=s.npc("xu",0,100,"up","notice")
			await s.walk(xu,Vector2(56,84)).finished
			await s.say("cancel")
			s.stage="bowls"
		"bowls":
			s.carry("bowl")
			await s.gesture("offer")
			s.cast.ma.emote("offer")
			await s.say("serve")
			l.soup=await s.say("delivery",["我给陈伯送","让知秋顺路带去"])
			s.stage="delivery" if l.soup==0 else "take_chair"
		"deliver":
			await s.gesture("offer")
			s.cast.chen.hold("soup")
			await s.say("deliver")
			s.stage="take_chair"
		"take":
			await s.gesture("nod")
			s.cast.zhou.emote("nod")
			await s.say("stranger")
			s.stage="station"
		"station":
			await s.gesture("nod")
			s.carry()
			s.put("chair",942,1440)
			s.put("notice",942,1429)
			s.follow.emote("offer")
			await s.say("paper")
			l.stay=await s.say("platform",["坐下吃汤","回家再吃"])
			if l.stay==0:
				s.carry("soup")
				s.pose("down")
				await s.gesture("offer")
			await s.jump(1140)
			await s.say("bell")
			s.stage="homeward"
		_:
			if id.begins_with("chat_"):await s.say(id)
			else:await prep(id)

func fish():
	s.carry("rods")
	if not l.has("fished"):await s.say("fish_tip")
	if s.f.has("boots"):await s.say("stone")
	var result=await s.float_game.cast_line(s.f.has("boots"))
	if result:
		await s.wait(0.4)
		await s.gesture("offer")
		s.carry("item_fish")
		await s.say("catch")
	else:await s.say("miss")
	l.fished=result

func bedtime():
	match s.stage:
		"prep":
			if await s.say("rest",["睡到明天","留在今天"]):return
			await s.dawn()
			await s.clipping()
			if s.clock.day==l.start+1 and not l.has("veg"):await s.say("ripe")
		"eve":
			await s.dawn()
			s.stage="festival"
			await s.say("festival_day")
		"after":
			if l.has("market") and s.clock.day+1<l.weekend:
				if await s.tell("日历","这几天仍能自由走动。也可以直接等到聚餐当天。",["等到周六","只睡一晚"])==0:
					s.clock.day=int(l.weekend)-1
			await s.dawn()
			if s.clock.day==l.photo_day+1:
				await s.say("print")
				await s.view_photo()
				l.print=await s.say("display",["摆在床边","收进相册"])
			if s.clock.day==l.photo_day+2:
				l.market=true
				await s.say("closed_market")
			if s.clock.day>=l.weekend:
				s.stage="weekend"
				await s.say("weekend")
			else:await s.tell("日历",s.clock.date_text(int(l.weekend))+"，公共厨房，下一顿晚饭。")
		"homeward":
			await s.dawn()
			l.chapter=3
			s.stage="quiet"
			await s.winter.wake()

func feast():
	if s.clock.minutes<840 and await s.say("early",["一起布置到下午","先去逛逛"]):return
	await s.jump(900)
	await s.walk(s.cast.he,Vector2(918,918)).finished
	s.cast.zhou.emote("nod")
	await s.say("feast")
	if l.odd==0:
		var root=s.put("item_radish",869,935)
		root.z_index=2
		for i in 3:
			await s.create_tween().tween_property(root,"position",root.position+Vector2(6,-5),0.1).finished
			await s.create_tween().tween_property(root,"position:y",935,0.1).finished
		await s.say("legs")
	await s.say("top" if l.side==0 else "bottom")
	await s.say("wings" if l.bread==1 else "wheat")
	s.stage="bowl"

func take_photo(auto_finish=true):
	s.story.waiting=true
	s.countdown.hide()
	assisted=elapsed>=5 and not s.story.near(Vector2(l.seat,971),24)
	if assisted:
		if s.story.near(TABLE,145):
			var kid=s.cast.xiao
			await s.walk(kid,s.hero.position+Vector2(-18,0),144).finished
			kid.emote("wave")
		await s.say("late_run")
	if not s.story.near(TABLE,105):await s.open_scene("",Vector2(883,1001))
	s.stage="dinner"
	s.rebuild()
	for piece in s.pieces:
		if piece is Label:piece.hide()
	s.hero.position=Vector2(l.seat,977)
	s.pose("down")
	var xu=s.cast.xu
	xu.position=Vector2(808,988)
	await s.walk(xu,Vector2(821,914),114).finished
	s.cast.ma.position=Vector2(835,976)
	for id in s.cast:s.cast[id].pose("down")
	var blossom=s.put("flower",959,939)
	blossom.scale=Vector2(0.65,0.65)
	blossom.z_index=3
	var cam=Camera2D.new()
	cam.position=Vector2(880,924)
	cam.zoom=Vector2(2.7,2.7)
	s.story.world.add_child(cam)
	cam.make_current()
	s.cast.chen.close_eyes=true
	s.story.inside.hint.hide()
	await s.get_tree().process_frame
	await s.snap_picture()
	cam.queue_free()
	s.story.world.camera.make_current()
	l.photo=true
	await s.view_photo()
	await s.say("click")
	if auto_finish:s.finish()
