extends Node

# Chapter 2 onward. Only life is serialized. Locations, cast and held
# objects are reconstructed from that record after every transition.
const Prop=preload("res://keepsake.gd")
const PLACE={"PlayerHome":"我的家","SpringHome":"春梅家","Kitchen":"公共厨房","Bakery":"面包店","Clinic":"诊所","Station":"火车站","School":"旧小学","Carpenter":"木工作坊","OrchardHouse":"老果园"}
var story
var clock
var hero
var f
var life
var place=""
var stage:String:
	get:return life.stage
	set(value):life.stage=value
var chapter:int:
	get:return int(life.chapter)
var part
var festival
var winter
var text={}
var targets={}
var cast={}
var pieces=[]
var choices=[]
var cursor=0
var request=""
var track=""
var message=""
var moment=0.0
var phase_time=0
var active=false
var escort_path=[]
var follow=null
var flash=ColorRect.new()
var banner=Label.new()
var countdown=Label.new()
var scene_root
var snapshot
var float_game=preload("res://float_game.gd").new()

func setup(owner_story):
	story=owner_story
	clock=story.calendar
	hero=story.hero
	f=story.flags
	for file in ["festival","distance"]:
		text.merge(JSON.parse_string(FileAccess.get_file_as_string("res://story/"+file+".json")))
	festival=preload("res://festival.gd").new(self)
	winter=preload("res://distance.gd").new(self)
	story.add_child(float_game)
	story.add_child(banner)
	story.Paper.style(banner,"wood")
	banner.position=Vector2(7,38)
	story.add_child(countdown)
	story.Paper.style(countdown,"parchment",24)
	countdown.position=Vector2(276,45)
	countdown.hide()
	banner.hide()
	story.add_child(flash)
	flash.size=Vector2(640,360)
	flash.mouse_filter=Control.MOUSE_FILTER_IGNORE
	flash.hide()

func load_life():
	life=f.life
	active=true
	rebuild()

func begin():
	story.waiting=true
	await story.fade_to(1)
	clock.tomorrow()
	f.life={"stage":"prep","chapter":2,"start":clock.day}
	story.phase="spring"
	load_life()
	story.refresh()
	await story.fade_to(0)
	story.sounds.sound_effect("door")
	await say("knock")
	await say("basket" if int(f.get("job",0))==0 else "glove")
	await say("begin")
	await clipping()
	finish()

func clipping():
	if clock.day>=5 and not f.has("clipping") and stage=="prep":
		f.clipping=true
		await story.say("wire")

func say(id,options=[]):
	return await story.dialog.play(text[id],options)

func tell(who,line,options=[]):
	return await story.dialog.play([who+"|"+line],options)

func wait(seconds):
	await get_tree().create_timer(seconds,false).timeout

func jump(time):
	if clock.minutes>=time:return
	await story.skip_to(time)

func pose(face):
	story.world.facing=face
	story.world.actor.pose(face)

func gesture(kind="nod"):
	await story.world.actor.emote(kind).finished

func carry(what=""):
	story.world.actor.hold(what)

func walk(who,to,speed=74.0):
	var d=to-who.position
	var face="up" if d.y<0 else "down"
	if abs(d.x)>abs(d.y):face="left" if d.x<0 else "right"
	who.pose(face,true,speed>90)
	var t=create_tween()
	t.tween_property(who,"position",to,d.length()/speed)
	t.tween_callback(who.pose.bind(face))
	return t

func put(kind,x,y):
	var obj=Prop.new(kind)
	obj.position=Vector2(x,y)
	scene_root.add_child(obj)
	pieces.append(obj)
	return obj

func npc(id,x,y,face="down",what=""):
	if cast.has(id):return cast[id]
	var obj=story.actor(scene_root,id,Vector2(x,y))
	obj.pose(face)
	obj.hold(what)
	pieces.append(obj)
	cast[id]=obj
	return obj

# Targets are also used to draw the map. A blank goal marks an optional
# interaction: it never appears in the route selector or the task arrows.
func point(id,where,x,y,verb,goal="",radius=32):
	var room=where if PLACE.has(where) else ""
	var pos=Vector2(x,y)
	var outdoor=story.village.get_node(room).position if room!="" else pos
	targets[id]={"room":room,"pos":pos,"world":outdoor,"name":PLACE.get(where,where),"verb":verb,"goal":goal,"r":radius}
	if goal!="":choices.append(id)

func rebuild():
	if not active:return
	for obj in pieces:
		if is_instance_valid(obj):
			if obj is StaticBody2D:obj.collision_layer=0
			obj.hide()
			obj.queue_free()
	pieces.clear()
	cast.clear()
	targets.clear()
	choices.clear()
	follow=null
	escort_path.clear()
	place=story.place()
	scene_root=story.village if place=="" else story.inside.room.get_node("Furniture")
	carry()
	part=festival if chapter==2 else winter
	part.layout()
	shared()
	cursor=maxi(0,choices.find(request))
	select_target()
	phase_time=period()
	paint_signs()
	if story.locked():hide_signs()

func shared():
	if chapter<=3 and not life.has("eaten") and clock.minutes<720 and stage not in ["planks","snap","run","dinner","take_chair"]:
		if place=="" and chapter==2 and life.start==clock.day and int(f.get("job",0))==0:put("basket_eggs",600,1198)
		point("breakfast","我的家",611,1199,"接过早饭" if clock.minutes<495 and chapter==2 and not (stage=="prep" and clock.day>life.start and not life.has("veg")) else "取早饭","",23)
		if place=="":
			if chapter==2 and clock.minutes<495 and not cast.has("ma"):npc("ma",611,1199,"left","soup")
			else:put("soup",611,1199)
	if life.has("print"):
		var bedside=life.print==0
		var x=-77 if bedside else -9
		var y=28 if bedside else 62
		point("album","PlayerHome",x,y,"看合照","",22)
		if place=="PlayerHome":put("print",x,y-13)
	if chapter==2 and life.has("letter") and not life.has("read_invite") and (clock.day>life.letter or clock.minutes>=1020):
		point("invite_home","PlayerHome",38,94,"拆请柬","",19)
		if place=="PlayerHome":put("letter",38,94)
	if f.has("boots") and place=="PlayerHome":
		story.stone=story.prop(scene_root,"res://art/pebbles.png",Vector2(35,74))
		pieces.append(story.stone)
	if life.has("photo_day") and clock.day>life.photo_day and chapter==2 and place=="":
		put("chair",1216,480)
		put("chair",1240,480)
	if chapter>=3 and not life.get("chair_home",false) and stage not in ["bring"]:
		point("paper","火车站",942,1440,"读椅背上的字","",25)
		if place=="":
			put("chair",942,1440)
			put("notice",942,1429)
	if not targets.has("bed"):
		point("not_yet","PlayerHome",-105,47,"翻日记","",32)
	if stage in ["prep","after","quiet","epilogue","settled","visits","habits","mail"] and not targets.has("crop"):
		point("plant","我的家",392,1168,story.FARM[mini(3,int(f.farm))] if f.farm<4 else ("拔萝卜" if ready_crop() else "看看菜苗"),"",27)

func ready_crop():
	return f.farm==4 and clock.day>=int(f.get("sown",clock.day))+2

func paint_signs():
	for id in choices:
		var mark=targets[id]
		if mark.room!=place:continue
		var tag=Label.new()
		tag.add_theme_font_override("font",story.Paper.FONT)
		tag.add_theme_font_size_override("font_size",12)
		tag.add_theme_color_override("font_color",Color("ffdf6b"))
		tag.add_theme_color_override("font_outline_color",Color("513435"))
		tag.add_theme_constant_override("outline_size",3)
		tag.text="▼"
		tag.z_index=6
		tag.position=mark.pos-Vector2(6,43)
		scene_root.add_child(tag)
		pieces.append(tag)

func hide_signs():
	for piece in pieces:
		if is_instance_valid(piece) and piece is Label:piece.hide()

func select_target():
	track=choices[cursor] if not choices.is_empty() else ""
	request=track
	if story.world.guide.visible:story.world.guide.get_child(0).queue_redraw()

func guide_target():
	return targets[track].name if track!="" else ""

func objective():
	var label=targets[track].goal if track!="" else "自由散步"
	var hint="  J 日记" if place!="" else "  M 地图  J 日记"
	if choices.size()>1:hint="  Q 换目标"+hint
	if moment>0:return message
	return label+hint

func note(line,seconds=4.0):
	message=line
	moment=seconds

func hot():
	if story.place()!=place:return ""
	if place!="" and abs(hero.position.x)<=21 and hero.position.y>=91:return ""
	if place=="":
		for key in PLACE:
			var d=hero.position-story.village.get_node(key).position
			if absf(d.x)<=19 and d.y>=0 and d.y<=30:
				return "shut_"+key if targets.has("shut_"+key) else ""
	var best=""
	var distance=999.0
	for id in targets:
		var p=targets[id]
		if p.room!=place:continue
		var dist=p.pos.distance_to(hero.position)
		if dist>p.r:continue
		if p.goal!="":dist-=5
		if dist<distance:
			distance=dist
			best=id
	return best

func period():
	var t=clock.minutes
	return int(t>=495)+int(t>=540)+int(t>=720)+int(t>=900)+int(t>=1020)+int(t>=1021)+int(t>=1080)+int(t>=1200)

func tick(delta):
	if story.place()!=place:rebuild()
	moment=maxf(0,moment-delta)
	if period()!=phase_time and stage!="run":rebuild()
	if follow!=null and not story.world.guide.visible:follow_player()
	part.tick(delta)
	if not story.locked():
		for piece in pieces:
			if piece is Label:piece.show()
	banner.visible=place=="" and not story.locked()
	banner.text=["","","二　 第八把椅子","三　 八点的灯","四　 请记得我","五　 面要坨了"][chapter]
	banner.reset_size()

func follow_player():
	if follow.position.distance_to(hero.position)>72:
		follow.position=hero.position-Vector2(30,0)
		escort_path.clear()
	if escort_path.is_empty():escort_path.append(hero.position)
	if escort_path.back().distance_to(hero.position)>=2:escort_path.append(hero.position)
	if escort_path.size()>13:
		var to=escort_path.pop_front()
		var d=to-follow.position
		if d.length()>0.5:
			follow.position=to
			follow.pose(("left" if d.x<0 else "right") if abs(d.x)>abs(d.y) else ("up" if d.y<0 else "down"),true)
	else:follow.pose(follow.direction)

func read_journal():
	story.waiting=true
	var lines=[]
	for id in choices:lines.append("日记 · "+targets[id].name+"|"+targets[id].goal)
	if chapter==2 and stage=="prep":
		lines.append("日记|厨房有水煮蛋。回家睡一晚，菜苗会长大。")
	if chapter==3:lines.append("日历　隔离第 %d 天|头一天开始分饭，第二天约好八点亮灯。"%winter.day)
	if stage=="habits":lines.append("日历|"+clock.date_text(int(life.diagnosis)+3)+"，列车恢复。")
	if life.has("weekend") and stage=="after":lines.append("下次聚餐|"+clock.date_text(int(life.weekend))+"，公共厨房。")
	if life.has("tickets") and life.tickets!=2:lines.append("票根|旧车票上印着海边的终点站。一共留了 %d 张。"%(2-int(life.tickets)))
	if life.has("memory"):lines.append("我写给自己的话|"+life.memory)
	if lines.is_empty():lines.append("日记|今年春天，我在这里住过。")
	await story.dialog.play(lines)
	story.waiting=false

func use(id):
	if not targets.has(id):return
	story.waiting=true
	banner.hide()
	hide_signs()
	if request==id:request=""
	var d=targets[id].pos-hero.position
	pose(("left" if d.x<0 else "right") if abs(d.x)>abs(d.y) else ("up" if d.y<0 else "down"))
	match id:
		"breakfast":
			await gesture()
			await say("hot" if cast.has("ma") and cast.ma.position.distance_to(hero.position)<40 else "cold")
			life.eaten=true
		"invite_home":
			await say("invite_date" if life.has("notice") else "invite_blank")
			life.read_invite=true
		"paper":await say("paper")
		"album":await view_photo()
		"not_yet":
			await read_journal()
			story.waiting=true
		"plant":
			if f.farm<4:
				await story.farm_action()
				story.waiting=true
				f.farm+=1
				if f.farm==4:f.sown=clock.day
			elif ready_crop():
				await gesture()
				f.farm=0
				life.picked=true
				await say("picked" if stage=="prep" and not life.has("veg") else "harvest")
			else:await say("seedling")
		_:await part.use(id)
	finish()

func finish():
	story.refresh()
	rebuild()
	story.save()
	story.waiting=false

func dawn():
	await story.fade_to(1)
	clock.tomorrow()
	life.erase("eaten")
	life.erase("holding_egg")
	hero.position=Vector2(-82,54)
	pose("down")
	story.refresh()
	await story.fade_to(0)

func view_photo():
	if not snapshot and FileAccess.file_exists(story.save_path+".png"):
		var img=Image.load_from_file(story.save_path+".png")
		if img:snapshot=ImageTexture.create_from_image(img)
	if not snapshot:
		await say("see_print")
		return
	var portrait=Control.new()
	story.add_child(portrait)
	story.move_child(portrait,story.dialog.get_index())
	var back=ColorRect.new()
	portrait.add_child(back)
	back.size=Vector2(640,360)
	back.color=Color("23192cf2")
	var paper=ColorRect.new()
	portrait.add_child(paper)
	paper.position=Vector2(114,6)
	paper.size=Vector2(412,240)
	paper.color=Color("fff0cb")
	var image=TextureRect.new()
	paper.add_child(image)
	image.texture=snapshot
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.position=Vector2(6,5)
	image.size=Vector2(400,225)
	await say("see_print")
	portrait.queue_free()
func inspectable(title):
	if chapter>=3 and title in ["时刻表","七个人的饭桌","早餐","收银台","远方来客","旧电话","一篮草莓"]:return false
	return true

func lamps(key,ordinary):
	if chapter==3:
		if clock.day==life.weekend+2:return life.has("lit") and clock.minutes>=1200
		if clock.minutes>=1200 and clock.day==life.weekend+1:return true
		if clock.day>=life.weekend+3:return ordinary and key in ["Clinic","SpringHome","Bakery"]
	if chapter>=4:return ordinary and key=="Clinic"
	return ordinary

func can_tick():
	if stage in ["bowl","chair","snap","run","dinner","delivery","take_chair","station","bowls"]:return false
	if stage=="festival" and clock.minutes>=1020:return false
	if stage=="weekend" and clock.minutes>=1020:return false
	return true

func open_scene(loc,pos):
	await story.fade_to(1)
	if story.inside.room:story.inside.leave()
	hero.position=pos
	if loc!="":
		story.inside.enter(story.village.get_node(loc))
		hero.position=pos
	story.last_room=story.place()
	rebuild()
	story.refresh()
	await story.fade_to(0)

func snap_picture():
	flash.hide()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var img=get_viewport().get_texture().get_image()
		if img:
			img.save_png(story.save_path+".png")
			snapshot=ImageTexture.create_from_image(img)
	story.sounds.sound_effect("camera")
	flash.show()
	flash.color=Color.WHITE
	await create_tween().tween_property(flash,"color:a",0.0,0.45).finished
	flash.hide()
