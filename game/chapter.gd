extends CanvasLayer

const Paper=preload("res://paper.gd")
var save_path="user://first_spring.json"
const GOALS={
	"meet":"月台  ·  和辫子女孩说话","case":"帮小满放倒行李箱",
	"home":"沿路往北，再向西回蓝顶小屋","bread":"去东北面的面包店还盘子",
	"walk":"随处逛逛，或去公共厨房摆碗","photo":"查看厨房北墙上的旧照片",
	"night":"回蓝顶小屋，在床边写日记","end":"第一章完  ·  自由散步"
}
const FIELD=Vector2(392,1168)
const FARM=["除草","翻土","播种小萝卜","浇水"]
var data=JSON.parse_string(FileAccess.get_file_as_string("res://story/day1.json"))
@onready var world=get_parent()
@onready var inside=world.indoors
@onready var dusk=world.get_node("Evening")
@onready var village=world.get_node("Village")
@onready var hero=world.player
var dialog=preload("res://dialogue.gd").new()
var objective=Label.new()
var tip=Label.new()
var curtain=ColorRect.new()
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
var walk_time=0.0
var thought=0.0
var worry=false

func _ready():
	layer=20
	add_child(objective)
	Paper.style(objective)
	add_child(tip)
	tip.hide()
	objective.hide()
	Paper.style(tip,"wood")
	add_child(curtain)
	curtain.color=Color("151421")
	curtain.size=Vector2(640,360)
	add_child(dialog)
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
	for obj in village.get_node("Kitchen").get_children():
		if obj.name.begins_with("smoke"):obj.hide()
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
			if await dialog.play(["春见村|第一章　回村"],["继续上次的故事","从月台重新开始"])==0:
				flags.merge(old,true)
				flags.farm=int(flags.farm)
				phase=old.phase
				hero.position=Vector2(old.x,old.y)

				curtain.hide()
				dusk.set_evening(phase in ["photo","night","end"],0)
				refresh()
				return
	refresh()
	waiting=true
	if not testing:
		rail_sound()
		await get_tree().create_timer(1.15).timeout
	await say("arrival")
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
	flags.merge({"phase":phase,"x":pos.x,"y":pos.y},true)
	var file=FileAccess.open(save_path,FileAccess.WRITE)
	if file:file.store_string(JSON.stringify(flags))

func step(next):
	phase=next
	refresh()
	save()

func refresh():
	var early=phase in ["meet","case"]
	bag.visible=early
	outdoors.ma.visible=early
	outdoors.xiao.visible=early or phase=="walk"
	if phase in ["photo","night","end"]:smoke()
	if phase=="walk":outdoors.xiao.position=Vector2(924,766)
	boots.visible=phase=="walk"
	boots.position=Vector2(912 if flags.has("boots") else 869,769)
	outdoors.zhou.visible=phase=="walk"
	outdoors.chen.visible=phase=="walk"
	soil.visible=phase in ["bread","walk","photo","night","end"]
	soil.offset=Vector2(-7,-15)
	plant.offset=Vector2(-8,-17)
	soil.texture=load("res://art/soil_bed_"+["rough","rough","dry","dry","wet"][int(flags.farm)]+".png")
	plant.visible=flags.farm==0 or flags.farm>=3
	plant.visible=plant.visible and soil.visible
	plant.frame=3 if flags.farm==0 else 0
	for lamp in dusk.lamps:
		var key=str(lamp.get_parent().name)
		var on=flags.lamp if key=="PlayerHome" else phase in ["night","end"] or key=="SpringHome"
		lamp.texture=dusk.ON if on else dusk.OFF
		lamp.get_node("Glow").enabled=on

func locked():
	return waiting or dialog.visible

func covers_hint():
	return locked() or hotspot()!=""

func place():
	return str(inside.room.name) if inside.room else ""

func near(point,distance=34):
	return hero.position.distance_to(point)<=distance

func hotspot():
	match place():
		"PlayerHome":
			if phase=="night" and near(Vector2(-105,47),37):return "sleep"
		"Clinic":
			if phase=="walk" and not flags.has("xu") and near(Vector2(-27,32)):return "xu"
		"Kitchen":
			if phase=="walk" and abs(hero.position.x+10)<78 and hero.position.y<91 and hero.position.y>25:return "table"
			if phase=="photo" and near(Vector2(0,-6),38):return "photo"
		"":
			if phase=="meet" and near(outdoors.xiao.position,42):return "meet"
			if phase=="case" and near(bag.position,40):return "case"
			if soil.visible and flags.farm<4 and near(FIELD):return "farm"
			if phase=="walk":
				for id in ["chen","zhou"]:
					if not flags.has(id) and near(outdoors[id].position):return id
				if not flags.has("boots") and near(boots.position):return "boots"
	return ""

func _process(delta):
	objective.hide()
	tip.hide()
	if inside.busy or inside.panel.visible or world.guide.visible:return
	if locked():return
	if last_room!=place():
		last_room=place()
		room_changed()
		if locked():return
	if phase=="walk":
		walk_time+=delta
		if walk_time>=120 and not dusk.night and not inside.room:
			dusk.set_evening(true,4)
			smoke()
		if not inside.room and not worry and near(boots.position,62) and not flags.has("boots"):
			worry=true
			thought=5
	thought=maxf(0,thought-delta)
	objective.text=GOALS[phase]+("   M 地图" if not inside.room else "")
	if thought>0:objective.text="石头晒了一天，她上来会烫脚吧。"
	if phase=="walk" and place()=="Kitchen":objective.text="靠近长桌，按 F 摆碗"
	if phase=="night" and not inside.room and near(Vector2(576,1184),44):
		objective.text="今天过得不好，可以来敲我的门。"
	objective.reset_size()
	objective.position=Vector2(632-objective.size.x,6)
	objective.show()
	focus=hotspot()
	if focus!="":
		var prompts={"meet":"打个招呼","case":"放倒箱子","table":"摆碗","photo":"看旧照片","sleep":"写日记，入睡","zhou":"看看接站牌","chen":"陪陈伯走一步","boots":"把红靴放到岸边","xu":"和医生说话","farm":FARM[mini(flags.farm,3)]}
		tip.text="F  "+prompts[focus]
		tip.reset_size()
		var pos=hero.get_global_transform_with_canvas().origin
		if focus in ["meet","case"]:pos=outdoors.xiao.get_global_transform_with_canvas().origin+Vector2(0,16)
		tip.position=Vector2(clampf(pos.x-tip.size.x/2,6,634-tip.size.x),maxf(42,pos.y-(100 if inside.room else 75))).round()
		tip.show()
		inside.hint.hide()

func smoke():
	for obj in village.get_node("Kitchen").get_children():
		if obj.name.begins_with("smoke"):obj.show()

func _input(event):
	if not event is InputEventKey or not event.pressed or event.keycode==KEY_F2:return
	if locked():
		get_viewport().set_input_as_handled()
		if dialog.visible and not event.echo:dialog.key(event.keycode)
		return
	if event.echo or inside.busy or inside.panel.visible or world.guide.visible:return
	if event.keycode==KEY_N and phase!="end":
		get_viewport().set_input_as_handled()
	if event.keycode==KEY_E and not inside.room and dusk.nearest:
		if dusk.nearest.get_parent().name=="PlayerHome":
			flags.lamp=not flags.lamp
			save()
		elif phase!="end":
			get_viewport().set_input_as_handled()
	if event.keycode==KEY_F:
		var id=hotspot()
		if id!="":
			get_viewport().set_input_as_handled()
			tip.hide()
			act(id)

func say(id,options=""):
	return await dialog.play(data[id],data[options] if options!="" else [])

func room_changed():
	if not inside.room:return
	var furniture=inside.room.get_node("Furniture")
	match place():
		"PlayerHome":
			if phase=="home":
				hero.position=Vector2(-9,72)
				actor(furniture,"ma",Vector2(26,39))
				await say("home")
				step("bread")
		"Bakery":
			var baker=actor(furniture,"he",Vector2(12,32))
			if phase=="bread":
				hero.position=Vector2(-16,70)
				flags.bread=await say("bakery","loaves")
				await say("plate")
				await dialog.play(["纸袋|带上了"+data.loaves[flags.bread]+"面包。"])
				step("walk")
			if phase=="photo":baker.hide()
		"Clinic":
			if phase=="walk":actor(furniture,"xu",Vector2(-27,32))
		"Kitchen":
			if phase=="photo":seat_guests()

func seat_guests():
	var seats={"zhou":Vector2(-50,48),"xiao":Vector2(-10,48),"he":Vector2(30,48),"chen":Vector2(-83,68),"xu":Vector2(-50,79),"ma":Vector2(30,79)}
	guests.clear()
	for id in seats:
		var guest=actor(inside.room.get_node("Furniture"),id,seats[id])
		if id in ["ma","xu"]:guest.pose("up")
		if id=="chen":guest.pose("right")
		guests.append(guest)

func act(id):
	match id:
		"meet":
			var answer=await say("meet","guess")
			await dialog.play(data["right" if answer==0 else "wrong"]+data.case)
			step("case")
		"case":
			waiting=true
			var girl=outdoors.xiao
			girl.pose("up",true)
			var run=create_tween().set_parallel()
			run.tween_property(girl,"position",Vector2(895,1350),1.0)
			run.tween_property(bag,"position",Vector2(895,1369),1.0)
			await run.finished
			girl.pose("down")
			await say("welcome")
			waiting=false
			step("home")
		"farm":
			flags.farm+=1
			refresh()
			save()
			if flags.farm==4:await say("water")
		"boots","zhou","chen","xu":
			flags[id]=true
			refresh()
			save()
			if id!="boots":await say(id)
		"table":
			if await say("table","wait")!=0:return
			dusk.set_evening(true,0)
			dusk.tint.color=Color("fff2df")
			smoke()
			seat_guests()
			# Keep the player's collision circle out of the chair during supper.
			hero.hide()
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
			step("photo")
		"photo":
			flags.job=await say("photo","jobs")
			await say("promise")
			for guest in guests:guest.queue_free()
			guests.clear()
			step("night")
		"sleep":
			await say("diary")
			waiting=true
			curtain.show()
			curtain.modulate.a=0
			var fade=create_tween()
			fade.tween_property(curtain,"modulate:a",1.0,1.0)
			await fade.finished
			step("end")
			await dialog.play(["第一章　完|回村"])
			curtain.hide()
			waiting=false
