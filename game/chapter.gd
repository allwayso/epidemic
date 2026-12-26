extends CanvasLayer

const Paper=preload("res://paper.gd")
var save_path="user://first_spring.json"
const GOALS={
	"meet":"月台  ·  和辫子女孩说话","case":"帮小满放倒行李箱",
	"home":"向北到路口，左拐回蓝顶小屋",
	"settle":"试种小萝卜，或到床边写日记","bread":"有空去广场东边的面包店还盘子",
	"walk":"想聚餐时，去公共厨房摆碗","photo":"查看厨房北墙上的旧照片",
	"night":"回蓝顶小屋，在床边写日记","end":"床边睡到明天，开始第二章","spring":""
}
const FIELD=Vector2(392,1168)
const FARM=["除草","翻土","播种小萝卜","浇水"]
var data=JSON.parse_string(FileAccess.get_file_as_string("res://story/day1.json"))
@onready var world=get_parent()
@onready var inside=world.indoors
@onready var dusk=world.get_node("Evening")
@onready var village=world.get_node("Village")
@onready var hero=world.player
var sounds=preload("res://village_audio.gd").new()
var dialog=preload("res://dialogue.gd").new()
var objective=Label.new()
var tip=Label.new()
var curtain=ColorRect.new()
var season=preload("res://season.gd").new()
var phase="meet"
var flags={"farm":0,"lamp":false}
var outdoors={}
var bag:Sprite2D
var soil:Sprite2D
var plant:Sprite2D
var boots:Sprite2D
var waiting=false
var last_room=""
var focus=""
var testing=false
var guests=[]
var calendar=preload("res://village_time.gd").new()
var clock_label=Label.new()
var illustration=TextureRect.new()
var cg_base=ColorRect.new()
var marker=Label.new()
var stone:Sprite2D
const FREE_DAYS=["settle","bread","walk"]
var thought=0.0
var worry=false

func _ready():
	layer=20
	add_child(sounds)
	add_child(clock_label)
	Paper.style(clock_label)
	clock_label.position=Vector2(7,6)
	clock_label.hide()
	add_child(marker)
	Paper.style(marker,"wood")
	marker.text=" ▼ "
	marker.hide()
	add_child(objective)
	Paper.style(objective)
	add_child(tip)
	tip.hide()
	objective.hide()
	Paper.style(tip,"wood")
	illustration.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	illustration.size=Vector2(640,360)
	illustration.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(illustration)
	illustration.hide()
	add_child(cg_base)
	cg_base.position.y=244
	cg_base.size=Vector2(640,116)
	cg_base.color=Color("21192a")
	cg_base.hide()
	add_child(curtain)
	curtain.color=Color("151421")
	curtain.size=Vector2(640,360)
	add_child(dialog)
	dialog.introductions=data.introductions
	outdoors.xiao=actor(village,"xiao",Vector2(908,1400))
	outdoors.ma=actor(village,"ma",Vector2(916,1344))
	outdoors.zhou=actor(village,"zhou",Vector2(1298,1206))
	outdoors.chen=actor(village,"chen",Vector2(306,461))
	bag=prop(village,"res://pixels/Case.png",Vector2(917,1438))
	boots=Sprite2D.new()
	var img=Image.create(13,9,false,Image.FORMAT_RGBA8)
	for x in [0,7]:
		img.fill_rect(Rect2i(x,0,4,8),Color("712c41"))
		img.fill_rect(Rect2i(x,1,4,5),Color("ed5440"))
		img.fill_rect(Rect2i(x,5,6,3),Color("ac3040"))
		img.fill_rect(Rect2i(x,7,6,2),Color("592e35"))
		img.fill_rect(Rect2i(x,1,4,1),Color("ffe0ac"))
	boots.texture=ImageTexture.create_from_image(img)
	village.add_child(boots)
	soil=prop(village,"res://art/soil_bed_rough.png",FIELD)
	soil.hframes=4
	plant=prop(village,"res://art/crop_radish.png",FIELD)
	plant.hframes=5
	for obj in village.get_children():
		if obj is Sprite2D and obj.position.distance_to(FIELD)<2:obj.hide()
	flags.known={}
	dialog.known=flags.known
	add_child(season)
	season.setup(self)
	begin()

func prop(parent,path,pos):
	var node=Sprite2D.new()
	node.texture=load(path)
	node.position=pos
	node.centered=false
	node.offset=Vector2(-node.texture.get_width()/2,-node.texture.get_height())
	parent.add_child(node)
	return node

func actor(parent,id,pos):
	var n=preload("res://person.gd").new(id)
	n.position=pos
	parent.add_child(n)
	return n

func begin():
	hero.position=Vector2(896,1436)
	world.facing="up"
	dusk.timer=6
	if testing:save_path="user://chapter_test_"+str(OS.get_process_id())+".json"
	if FileAccess.file_exists(save_path):
		var old=JSON.parse_string(FileAccess.get_file_as_string(save_path))
		if old is Dictionary and old.has("phase") and old.phase in GOALS:
			if await dialog.play(["春见村|"+("第 %d 章"%int(old.life.chapter) if old.has("life") else "第一章　回村")],["继续上次的故事","从月台重新开始"])==0:
				flags.merge(old,true)
				flags.farm=int(flags.farm)
				phase=old.phase
				dialog.known=flags.known
				if not old.has("day"):
					flags.day=1 if phase in ["meet","case","home"] else 2
					flags.minutes=1200 if phase in ["night","end"] else 1100 if phase=="photo" else 480
					if flags.farm==4:flags.sown=1
				calendar.restore(flags)
				hero.position=Vector2(old.x,old.y)
				if phase=="spring":season.load_life()

				curtain.hide()
				refresh()
				return
	refresh()
	waiting=true
	if not testing:
		rail_sound()
		await get_tree().create_timer(1.15,false).timeout
	await say("arrival")
	dusk.timer=7.5
	var fade=create_tween()
	fade.tween_property(curtain,"modulate:a",0.0,0.5)
	await fade.finished
	curtain.hide()
	waiting=false

func rail_sound():
	var stream=AudioStreamWAV.new()
	stream.mix_rate=22050
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	var samples=PackedByteArray()
	samples.resize(22050*5*2)
	var rumble=0.0
	for i in 110250:
		var t=i/22050.0
		var beat=fmod(t,0.64)
		var pulse=beat if beat<0.16 else beat-0.16
		rumble=rumble*0.87+randf_range(-0.13,0.13)
		var sound=rumble*0.32+exp(-pulse*33)*(rumble+sin(pulse*660)*0.27)
		samples.encode_s16(i*2,int(clampf(sound,-1,1)*24000*(1-t/5)))
	stream.data=samples
	var audio=AudioStreamPlayer.new()
	audio.stream=stream
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()

func save():
	var pos=inside.return_position if inside.room else hero.position
	flags.merge({"phase":phase,"x":pos.x,"y":pos.y,"day":calendar.day,"minutes":calendar.minutes},true)
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(flags))

func step(next):
	phase=next
	refresh()
	save()

func refresh():
	var early=phase in ["meet","case"]
	bag.visible=early
	if phase in FREE_DAYS:
		outdoors.ma.position=Vector2(431,1181) if calendar.day==1 else Vector2(527,920)
	boots.position=Vector2(912 if flags.has("boots") else 869,769)
	soil.visible=season.active or phase in FREE_DAYS or phase in ["photo","night","end"]
	soil.offset=Vector2(-7,-15)
	plant.offset=Vector2(-8,-17)
	soil.texture=load("res://art/soil_bed_"+["rough","rough","dry","dry","wet"][flags.farm]+".png")
	plant.visible=soil.visible and (flags.farm==0 or flags.farm>=3)
	plant.frame=3 if flags.farm==0 else clampi(calendar.day-int(flags.get("sown",calendar.day)),0,4)
	schedule()
	apply_time()

func schedule():
	var early=phase in ["meet","case"]
	var free=phase in FREE_DAYS
	var t=calendar.minutes
	outdoors.ma.visible=early or (free and t<1070)
	outdoors.xiao.visible=early or (free and t<1080)
	if free:outdoors.xiao.position=Vector2(924,766) if t>=540 else Vector2(1274,1210)
	boots.visible=free and t>=540 and t<1080
	outdoors.zhou.visible=free and t>=480 and t<1080
	outdoors.chen.visible=free and t>=450 and t<1050
	for obj in village.get_node("Kitchen").get_children():
		if obj.name.begins_with("smoke"):obj.visible=(season.active and season.stage in ["prep","weekend","bowls","after"] and t>=960) or phase in ["photo","night","end"] or (phase=="walk" and t>=1020)
	for lamp in dusk.lamps:
		var key=str(lamp.get_parent().name)
		var on=flags.lamp if key=="PlayerHome" else t>=1050+int(lamp.get_parent().position.x/22)
		if key=="SpringHome":on=t>=1020
		if season.active and key!="PlayerHome":on=season.lamps(key,on)
		lamp.texture=dusk.ON if on else dusk.OFF
		lamp.get_node("Glow").enabled=on

func apply_time():
	calendar.apply_to(dusk,inside)
	clock_label.text=calendar.caption()
	clock_label.reset_size()
	inside.title.position=Vector2(8,37)

func can_inspect(obj):
	if season.active:return season.inspectable(obj.get_meta("title"))
	match obj.get_meta("title"):
		"七年前的春见祭":return phase in ["photo","night","end"]
		"收银台","远方来客":return phase in ["bread","walk","photo","night","end"]
		_:return true

func guide_target():
	if season.active:return season.guide_target()
	match phase:
		"meet","case":return "火车站"
		"home","night","settle":return "我的家"
		"bread":return "面包店"
		"walk","photo":return "公共厨房"
	return ""

func locked():
	return waiting or dialog.visible

func covers_hint():
	return locked() or hotspot()!=""

func place():
	return str(inside.room.name) if inside.room else ""

func near(point,distance=34):
	return hero.position.distance_to(point)<=distance

func hotspot():
	if season.active:return season.hot()
	match place():
		"PlayerHome":
			if near(Vector2(-105,47),34):
				if phase=="night":return "sleep"
				if phase=="end":return "continue"
				if phase in FREE_DAYS:return "rest"
			if phase in FREE_DAYS and not flags.has("called") and near(Vector2(68,31),30):return "phone"
			if is_instance_valid(stone) and near(stone.position,23):return "stone"
		"Clinic":
			if phase in FREE_DAYS and near(Vector2(-27,32)):return "xu_chat" if flags.has("xu") else "xu"
		"Bakery":
			if phase in FREE_DAYS and near(Vector2(12,32),25):return "he_chat"
		"Kitchen":
			if phase=="walk" and abs(hero.position.x+10)<78 and hero.position.y<91 and hero.position.y>25:return "table"
			if phase=="photo" and near(Vector2(0,-6),38):return "photo"
		"":
			if near(Vector2(789,1424),30):return "station_sign"
			if phase=="meet" and near(outdoors.xiao.position,42):return "meet"
			if phase=="case" and near(bag.position,40):return "case"
			if phase in FREE_DAYS and flags.farm<4 and near(FIELD):return "farm"
			if phase in FREE_DAYS:
				if outdoors.ma.visible and near(outdoors.ma.position,26):return "ma"
				for id in ["chen","zhou"]:
					if outdoors[id].visible and near(outdoors[id].position):return id if not flags.has(id) else id+"_chat"
				if outdoors.xiao.visible and near(outdoors.xiao.position,20):return "xiao_chat"
				if boots.visible and not flags.has("boots") and near(boots.position):return "boots"
	return ""

func _process(delta):
	season.banner.hide()
	objective.hide()
	clock_label.hide()
	marker.hide()
	tip.hide()
	if inside.busy or inside.panel.visible or world.guide.visible:return
	if locked():return
	if last_room!=place():
		last_room=place()
		room_changed()
		if locked():return
	if (phase in FREE_DAYS or (season.active and season.can_tick())) and calendar.advance(delta):
		schedule()
		apply_time()
	if season.active:
		season.tick(delta)
		if locked():return
	if not inside.room and not worry and boots.visible and near(boots.position,62) and not flags.has("boots"):
		worry=true
		thought=5
	clock_label.show()
	show_marker()
	thought=maxf(0,thought-delta)
	objective.text=GOALS[phase]+("   M 地图" if not inside.room else "")
	if season.active:objective.text=season.objective()
	if phase=="settle":
		if place()=="PlayerHome":
			objective.text="左上床边休息 · 右上旧电话 · 下方出门"
		elif not inside.room:
			objective.text="家门左边篱笆里按 F 试种   M 地图" if flags.farm<4 else "回家到床边休息，或继续逛逛   M 地图"
	if phase in FREE_DAYS and calendar.minutes>=calendar.LIMIT:objective.text="夜深了，回外婆的小屋到床边休息"
	if thought>0:objective.text="石头晒了一天，她上来会烫脚吧。"
	if phase=="walk" and place()=="Kitchen":objective.text="靠近长桌，按 F 摆碗"
	if not season.active and dusk.night and not inside.room and near(Vector2(576,1184),44):
		objective.text="今天过得不好，可以来敲我的门。"
	objective.reset_size()
	objective.position=Vector2(632-objective.size.x,6)
	objective.show()
	focus=hotspot()
	if focus!="":
		var prompts={"continue":"第二章　清晨","station_sign":"站务公告","phone":"旧电话","rest":"休息 / 过夜","ma":"和妈妈说话","stone":"圆石头","meet":"打个招呼","case":"放倒箱子","table":"摆碗","photo":"看旧照片","sleep":"写日记，入睡","zhou":"看看接站牌","chen":"陪陈伯走一步","boots":"把红靴放到岸边","xu":"和医生说话","farm":FARM[mini(flags.farm,3)]}
		tip.text="F  "+(season.targets[focus].verb if season.active else prompts.get(focus,"聊聊"))
		tip.reset_size()
		var pos=hero.get_global_transform_with_canvas().origin
		if focus in ["meet","case"]:pos=outdoors.xiao.get_global_transform_with_canvas().origin+Vector2(0,16)
		tip.position=Vector2(clampf(pos.x-tip.size.x/2,6,634-tip.size.x),maxf(42,pos.y-(100 if inside.room else 75))).round()
		tip.show()
		if season.active:
			tip.position.y=clampf(pos.y+7,42,325)
		inside.hint.hide()

func show_marker():
	if season.active:return
	var point
	if inside.room:
		if place()=="PlayerHome" and phase in ["night","settle"]:
			point=inside.room.get_global_transform_with_canvas()*Vector2(-105,-4)
		elif place()=="Kitchen" and phase=="photo":
			point=inside.room.get_global_transform_with_canvas()*Vector2(0,-26)
	elif phase=="home" or phase=="night":
		point=village.get_node("PlayerHome").get_global_transform_with_canvas().origin-Vector2(0,98)
	elif phase=="settle" and flags.farm<4:
		point=soil.get_global_transform_with_canvas().origin-Vector2(0,43)
	if point!=null and hotspot()=="" and not inside.door:
		marker.position=(point+Vector2(-marker.size.x/2,sin(world.elapsed*3)*3)).round()
		marker.show()

func _input(event):
	if not event is InputEventKey or not event.pressed or event.keycode==KEY_F2:return
	if locked():
		get_viewport().set_input_as_handled()
		if season.active and season.float_game.visible and not event.echo:season.float_game.key(event.keycode)
		elif dialog.visible and not event.echo:dialog.key(event.keycode)
		return
	if event.echo or inside.busy or inside.panel.visible:return
	if season.active and event.keycode==KEY_Q and not season.choices.is_empty():
		season.cursor=(season.cursor+1)%season.choices.size()
		season.select_target()
		get_viewport().set_input_as_handled()
	if world.guide.visible:return
	if season.active and event.keycode==KEY_J:
		get_viewport().set_input_as_handled()
		season.read_journal()
		return
	if event.keycode==KEY_N:
		get_viewport().set_input_as_handled()
	if event.keycode==KEY_E and not inside.room and dusk.nearest:
		if dusk.nearest.get_parent().name=="PlayerHome":
			flags.lamp=not flags.lamp
			save()
		else:
			get_viewport().set_input_as_handled()
	if event.keycode==KEY_F:
		var id=hotspot()
		if id!="":
			get_viewport().set_input_as_handled()
			tip.hide()
			if season.active:season.use(id)
			else:act(id)

func say(id,options=""):
	return await dialog.play(data[id],data[options] if options!="" else [])

func room_changed():
	if season.active:
		season.rebuild()
		return
	if not inside.room:return
	var furniture=inside.room.get_node("Furniture")
	match place():
		"PlayerHome":
			if phase=="home":
				hero.position=Vector2(-9,72)
				var mother=actor(furniture,"ma",Vector2(26,39))
				await say("home")
				mother.queue_free()
				calendar.minutes=555
				step("settle")
			if flags.has("boots") and phase in ["night","end"]:
				stone=prop(furniture,"res://art/pebbles.png",Vector2(35,82))
		"Bakery":
			if not phase in FREE_DAYS:return
			actor(furniture,"he",Vector2(12,32))
			if phase=="settle" and not flags.known.has("he"):
				await say("he_early")
				flags.early_bakery=true
				save()
			if phase=="bread":
				hero.position=Vector2(-16,70)
				flags.bread=await say("bakery_again" if flags.has("early_bakery") else "bakery","loaves")
				await say("plate")
				await dialog.play(["纸袋|带上了"+data.loaves[flags.bread]+"面包。"])
				step("walk")
			return
		"Clinic":
			if phase in FREE_DAYS:actor(furniture,"xu",Vector2(-27,32))
		"Kitchen":
			if phase=="photo":seat_guests()

func seat_guests(arriving=false):
	var seats={"zhou":Vector2(-50,48),"xiao":Vector2(-10,48),"he":Vector2(30,48),"chen":Vector2(-83,68),"xu":Vector2(-50,79),"ma":Vector2(30,79)}
	guests.clear()
	for id in seats:
		var guest=actor(inside.room.get_node("Furniture"),id,seats[id])
		if id in ["ma","xu"]:guest.pose("up")
		if id=="chen":guest.pose("right")
		if arriving:
			guest.hide()
		guests.append(guest)

# Guests approach the north chairs through the clear east aisle. The
# player collision circle remains outside the furniture while seated.
func arrive_for_dinner():
	var duration=0.0
	for i in guests.size():
		var guest=guests[i]
		var seat=guest.position
		var pose=guest.direction
		var path=[Vector2(seat.x,98),seat]
		if seat.y<60:
			path=[Vector2(55,98),Vector2(55,25),Vector2(seat.x,25),seat]
		guest.position=Vector2(0,103)
		var walk=create_tween()
		var seconds=0.38*i
		walk.tween_interval(seconds)
		walk.tween_callback(guest.show)
		var pos=guest.position
		for dest in path:
			var d=dest-pos
			var face="up" if d.y<0 else "down"
			if abs(d.x)>abs(d.y):face="left" if d.x<0 else "right"
			var travel=d.length()/84.0
			walk.tween_callback(guest.pose.bind(face,true))
			walk.tween_property(guest,"position",dest,travel)
			pos=dest
			seconds+=travel
		walk.tween_callback(guest.pose.bind(pose))
		duration=maxf(duration,seconds)
	await get_tree().create_timer(duration+0.12,false).timeout

func act(id):
	if id.ends_with("_chat"):
		await say(id)
		return
	match id:
		"continue":await season.begin()
		"station_sign":await say(id)
		"meet":
			var answer=await say("meet","guess")
			await dialog.play(data["right" if answer==0 else "wrong"]+data.case)
			step("case")
		"case":
			waiting=true
			var girl=outdoors.xiao
			await girl.emote("nod").finished
			girl.pose("up",true)
			var run=create_tween().set_parallel()
			run.tween_property(girl,"position",Vector2(895,1350),1.0)
			run.tween_property(bag,"position",Vector2(895,1369),1.0)
			await run.finished
			girl.pose("down")
			sounds.reunion()
			girl.emote("hop")
			await show_cg(preload("res://cg/reunion.png"),data.welcome)
			await say("road")
			calendar.minutes=495
			step("home")
			waiting=false
		"ma":
			await say("ma_sprout" if flags.farm==4 and plant.frame>0 else "ma_day")
		"rest":
			await rest()
		"phone":
			if await say("phone","dial")==0:
				await say("call")
				flags.called=true
				save()
		"stone":
			await say("stone")
		"farm":
			if flags.farm==0 and outdoors.ma.visible and calendar.day==1:
				await say("garden")
			await farm_action()
			flags.farm+=1
			if flags.farm==4:flags.sown=calendar.day
			refresh()
			save()
			if flags.farm==4:await say("water" if calendar.day==1 and outdoors.ma.visible else "water_late")
		"boots","zhou","chen","xu":
			if id=="boots":
				waiting=true
				await world.actor.emote("nod").finished
				await create_tween().tween_property(boots,"position",Vector2(912,769),0.45).finished
				outdoors.xiao.emote("wave")
				waiting=false
			flags[id]=true
			refresh()
			if id=="zhou" and boots.visible:await say("zhou_bridge")
			elif id!="boots":await say(id)
			save()
		"table":
			if await say("table","wait")!=0:return
			waiting=true
			if calendar.minutes<1100:await skip_to(1100)
			seat_guests(true)
			# Keep the player's collision circle out of the chair during supper.
			hero.hide()
			await arrive_for_dinner()
			var seat=actor(inside.room.get_node("Furniture"),"me",Vector2(-10,79))
			seat.pose("up")
			var lines=[]
			for key in ["zhou","chen","xu","boots"]:
				lines.append_array(data.get(key+("_yes" if flags.has(key) else "_no"),[]))
			inside.title.hide()
			dialog.position.y=-232
			await dialog.play(lines+data.supper)
			dialog.position.y=0
			inside.title.show()
			seat.queue_free()
			hero.position=Vector2(60,86)
			hero.show()
			calendar.minutes=maxf(1140,calendar.minutes)
			step("photo")
			waiting=false
		"photo":
			await show_cg(preload("res://cg/festival.png"),data.festival_caption+data.photo.slice(0,7))
			flags.job=await dialog.play(data.photo.slice(7),data.jobs)
			await say("promise")
			calendar.minutes=maxf(1200,calendar.minutes)
			for guest in guests:guest.queue_free()
			guests.clear()
			step("night")
		"sleep":
			await dialog.play(["床边日记|回村第 %d 天。"%calendar.day]+data.diary)
			waiting=true
			curtain.show()
			curtain.modulate.a=0
			var fade=create_tween()
			fade.tween_property(curtain,"modulate:a",1.0,1.0)
			await fade.finished
			step("end")
			await dialog.play(["第一章　完|回村","床边日记|在床边再按 F，睡到明早。"])
			curtain.hide()
			waiting=false

func fade_to(alpha:float,seconds=0.28):
	curtain.show()
	var fade=create_tween()
	fade.tween_property(curtain,"modulate:a",alpha,seconds)
	await fade.finished
	if alpha==0:curtain.hide()

func show_cg(texture,lines):
	waiting=true
	await fade_to(1)
	illustration.texture=texture
	illustration.show()
	cg_base.show()
	dialog.cinematic=true
	await fade_to(0)
	await dialog.play(lines)
	await fade_to(1)
	dialog.cinematic=false
	illustration.hide()
	cg_base.hide()
	await fade_to(0)
	waiting=season.active

func skip_to(minutes):
	await fade_to(1)
	calendar.minutes=minutes
	refresh()
	await fade_to(0)

func rest():
	var early=calendar.minutes<1050
	var answer=await say("rest" if early else "rest_late","sleep_options" if early else "sleep_late")
	if early and answer==1:
		waiting=true
		await skip_to(1050)
		save()
		waiting=false
		return
	if answer!=0:return
	waiting=true
	if calendar.minutes<1200:await skip_to(1200)
	var first=phase=="settle"
	if first:
		await first_lamp()
		var diary=data.first_diary.duplicate()
		if flags.has("called"):diary+=data.call_diary
		if flags.farm==4:diary+=data.field_diary
		await dialog.play(diary)
	await fade_to(1,0.45)
	calendar.tomorrow()
	hero.position=Vector2(-82,54)
	world.facing="down"
	refresh()
	await fade_to(0,0.45)
	if calendar.day==5:
		await say("wire")
		flags.clipping=true
	if first:
		var history=data.morning_again if flags.has("early_bakery") else data.morning_he
		await dialog.play(data.morning_start+history+data.morning)
		step("bread")
	else:save()
	waiting=false

func farm_action():
	waiting=true
	var tools=["hoe","hoe","seeds_radish","watering_can"]
	var tool=prop(village,"res://art/"+tools[flags.farm]+".png",FIELD+Vector2(7,-8))
	tool.z_index=3
	tool.rotation=0.7
	var move=create_tween()
	move.tween_property(tool,"rotation",-0.65,0.19)
	for i in 6:
		var speck=Polygon2D.new()
		speck.polygon=PackedVector2Array([Vector2.ZERO,Vector2(2,0),Vector2(2,2),Vector2(0,2)])
		speck.color=[Color("8eb842"),Color("9a5734"),Color("ffdd8c"),Color("8eddf6")][flags.farm]
		speck.position=FIELD+Vector2(0,-7)
		speck.z_index=4
		village.add_child(speck)
		var hop=create_tween()
		hop.tween_property(speck,"position",FIELD+Vector2(i*3-8,-14-i%3),0.14)
		hop.tween_property(speck,"position:y",FIELD.y-5,0.16)
		hop.tween_callback(speck.queue_free)
	move.tween_interval(0.16)
	await move.finished
	tool.queue_free()
	waiting=false
func first_lamp():
	await fade_to(1)
	inside.title.hide()
	var view=Camera2D.new()
	view.position=Vector2(535,911)
	view.zoom=Vector2(1.65,1.65)
	world.add_child(view)
	view.make_current()
	var mother=outdoors.ma
	var chen=outdoors.chen
	mother.position=Vector2(550,911)
	mother.pose("right")
	mother.show()
	chen.position=Vector2(579,919)
	chen.pose("left")
	chen.show()
	dusk.tint.color=calendar.tint(calendar.SKY)
	await fade_to(0)
	await say("lamp_start")
	mother.pose("up",true)
	await create_tween().tween_property(mother,"position",Vector2(551,899),0.38).finished
	mother.pose("up")
	mother.emote("nod")
	await say("lamp_end")
	var choice=await dialog.play(["我|隔着窗户，我看见妈妈又搬出了那把小凳子。"],data.lamp_answer if not flags.lamp else ["我这儿也亮着","陪她坐一会儿","让她静一静"])
	flags.first_light=choice
	if choice==0:
		if flags.lamp:await dialog.play(data.lamp_mine.slice(1))
		else:await say("lamp_mine")
		flags.lamp=true
	elif choice==1:
		var me=actor(village,"me",Vector2(520,955))
		me.pose("up",true)
		await create_tween().tween_property(me,"position",Vector2(520,911),0.67).finished
		me.pose("right")
		mother.pose("left")
		await say("lamp_together")
		me.queue_free()
	else:await say("lamp_quiet")
	await fade_to(1)
	inside.room_camera.make_current()
	view.queue_free()
	inside.title.show()
	chen.position=Vector2(306,461)
	chen.pose("down")
	mother.pose("down")
	refresh()
	await fade_to(0)
