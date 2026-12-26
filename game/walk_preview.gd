extends Control

# A viewer over the running scene. Keep the same Person sprite, direction
# and playback speed as gameplay, but sample one shared walk cycle.
const Person=preload("res://person.gd")
const FONT=preload("res://paper.gd").FONT
const NAMES=preload("res://dialogue.gd").NAMES
const CAST=["me","ma","he","chen","zhou","xiao","xu"]
const DIRS=["down","left","right","up"]
const TITLES=["向下","向左","向右","向上"]
const RATES=[0.25,0.5,1.0,Person.SPRINT_RATE]
const INK=Color("203d36")
const DEEP=Color("152f2c")
const LINE=Color("49675a")
const CREAM=Color("fff1cb")
const GOLD=Color("ffcf70")
const BRIGHT=Color("f7e3af")
const FIELD=Rect2i(8,79,624,256)

var standalone=false
var was_paused=false
var playing=true
var rate=2
var shift_held=false
var phase=0.0
var selected=-1
var hover=""
var actors=[]
var faces=[]
var hits={}

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	size=Vector2(640,360)
	hide()
	set_process(false)
	if standalone:open()

func open():
	if visible:return
	was_paused=get_tree().paused
	get_tree().paused=true
	if actors.is_empty():
		for id in CAST:
			faces.append(Person.portrait(id,"neutral"))
			for dir in DIRS:
				var actor=Person.new(id)
				actor.process_mode=Node.PROCESS_MODE_DISABLED
				actor.pose(dir,true)
				actors.append(actor)
				add_child(actor)
	show()
	set_process(true)
	layout()

func close():
	if standalone:
		get_tree().quit()
		return
	set_process(false)
	hide()
	get_tree().paused=was_paused
	hover=""

func layout():
	for i in CAST.size():
		for d in DIRS.size():
			var actor=actors[i*4+d]
			actor.visible=selected<0 or selected==i
			if selected<0:
				actor.scale=Vector2(2,2)
				actor.position=Vector2(99+i*82,141+d*64)
			else:
				actor.scale=Vector2(6,6)
				actor.position=Vector2(86+d*156,278)
	display_frame()

func display_frame():
	for actor in actors:
		actor.walk_phase=int(phase)
		actor.show_frame()
	queue_redraw()

func playback_rate():
	return RATES.size()-1 if shift_held else rate

func _process(delta):
	var shift=Input.is_key_pressed(KEY_SHIFT)
	if shift!=shift_held:
		shift_held=shift
		queue_redraw()
	if not playing:return
	var old=int(phase)
	phase=fmod(phase+delta*Person.WALK_FPS*RATES[playback_rate()],Person.WALK_FRAMES)
	if old!=int(phase):display_frame()

func activate(key:String):
	match key:
		"play":playing=not playing
		"prev","next":
			playing=false
			phase=posmod(int(phase)+(1 if key=="next" else -1),Person.WALK_FRAMES)
		"close":
			close()
			return
		"all":selected=-1
		_:
			if key.begins_with("cast"):
				var index=int(key.right(1))
				selected=index if index!=selected else -1
			if key.begins_with("frame"):
				playing=false
				phase=int(key.right(1))
			if key.begins_with("rate"):rate=int(key.right(1))
	layout()

func _input(event):
	if not event is InputEventKey or not event.pressed:return
	if event.keycode==KEY_F2:
		get_viewport().set_input_as_handled()
		if event.echo:return
		if visible:close()
		else:open()
		return
	if not visible:return
	get_viewport().set_input_as_handled()
	if event.echo and event.keycode not in [KEY_LEFT,KEY_RIGHT]:return
	match event.keycode:
		KEY_ESCAPE:activate("all" if selected>=0 else "close")
		KEY_SPACE:activate("play")
		KEY_LEFT:activate("prev")
		KEY_RIGHT:activate("next")
		KEY_UP:activate("rate"+str(mini(rate+1,RATES.size()-1)))
		KEY_DOWN:activate("rate"+str(maxi(rate-1,0)))
		KEY_0:activate("all")
		_:
			if event.keycode>=KEY_1 and event.keycode<=KEY_7:
				activate("cast"+str(event.keycode-KEY_1))

func _gui_input(event):
	if not event is InputEventMouse:return
	var target=""
	for key in hits:
		if hits[key].has_point(event.position):
			target=key
			break
	if hover!=target:
		hover=target
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hover!="" else CURSOR_ARROW
		queue_redraw()
	if target!="" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		activate(target)

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func label(text,x,y,c=CREAM):
	var width=FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
	draw_string(FONT,Vector2(roundf(x-width/2),y+5),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,c)

func button(id,x,w,text,active=false):
	var fill=GOLD if active else LINE if hover==id else Color("2f5147")
	var color=DEEP if active else CREAM
	hits[id]=Rect2(x,6,w,24)
	rect(x+1,7,w-2,24,DEEP)
	rect(x,8,w,20,fill)
	rect(x+1,7,w-2,22,fill)
	rect(x+2,7,w-4,1,Color("ffec9e") if active else Color("64816d"))
	if hover==id:rect(x+2,27,w-4,2,CREAM)
	if text!="":label(text,x+w/2,18,color)
	return color

func transport(key,x,sign_x):
	var main=key=="play"
	var color=button(key,x,30 if main else 24,"",main)
	var mid=x+(15 if main else 12)
	if main and playing:
		rect(mid-5,13,3,10,color)
		rect(mid+1,13,3,10,color)
		return
	for n in 5:
		rect(mid+sign_x*(n-2)-1,13+n,2,10-2*n,color)
	if not main:rect(mid+sign_x*5-1,13,2,10,color)

func toolbar():
	rect(0,0,640,360,INK)
	rect(0,0,640,2,LINE)
	draw_texture_rect_region(preload("res://art/flowers_daisy.png"),Rect2(10,10,17,16),Rect2(0,0,17,16))
	label("春见村",50,18,GOLD)
	rect(77,12,1,12,LINE)
	label("四向步行",110,18)
	transport("prev",145,-1)
	transport("play",172,1)
	transport("next",205,1)
	for i in Person.WALK_FRAMES:
		button("frame"+str(i),238+i*20,18,"0"+str(i+1),int(phase)==i)
	for i in RATES.size():
		button("rate"+str(i),406+i*42,40,["0.25×","0.5×","1×","1.5×"][i],playback_rate()==i)
	button("close",588,44,"关闭")

func tabs():
	rect(8,36,624,43,Color("a07f53"))
	rect(8,37,624,40,BRIGHT)
	hits.all=Rect2(8,36,50,43)
	rect(9,38,48,38,GOLD if selected<0 or hover=="all" else BRIGHT)
	label("全员",33,57,INK)
	for i in CAST.size():
		var x=58+i*82
		var key="cast"+str(i)
		hits[key]=Rect2(x,36,82,299 if selected<0 else 43)
		rect(x,37,1,40,Color("bf9e6a"))
		if selected==i or hover==key:
			rect(x+1,37,81,40,GOLD)
			rect(x+1,75,81,3,Color("c46b37"))
		rect(x+5,40,34,34,Color("79523d"))
		draw_texture_rect(faces[i],Rect2(x+6,41,32,32),false)
		label("主角" if i==0 else NAMES[CAST[i]],x+60,57,INK)

func arrow(x,y,d):
	var vec=[Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP][d]
	var cross=Vector2i(vec.y,-vec.x)
	for i in range(-6,7):
		var span=1 if i<0 else 6-i
		for j in range(-span,span+1):
			var p=Vector2i(x,y)+vec*i+cross*j
			rect(p.x,p.y,1,1,GOLD)

func meadow(x,y,w,h,index,highlight):
	var grass=Color("a4c875") if index%2 else Color("96be6e")
	if highlight:grass=Color("bfda80")
	rect(x,y,w,h,grass)
	rect(x,y,1,h,Color("7aa260"))
	rect(x+1,y,w-1,1,Color("b7d381"))
	rect(x,y+h-1,w,1,Color("73985a"))
	var rng=RandomNumberGenerator.new()
	rng.seed=x+128*y
	for i in int(w*h/365):
		var u=rng.randi_range(x+4,x+w-6)
		var v=rng.randi_range(y+4,y+h-4)
		var dark=Color("78a65b")
		var bright=Color("cfe790")
		rect(u,v,2,1,bright if i%2 else dark)
		if i%5==0:
			rect(u-1,v-1,1,1,dark)
			rect(u+2,v-2,1,2,dark)
			rect(u+3,v-3,1,1,bright)

func _draw():
	hits.clear()
	toolbar()
	tabs()
	for d in 4:
		if selected<0:
			var y=FIELD.position.y+d*64
			rect(8,y,50,64,Color("305247"))
			rect(8,y+63,50,1,DEEP)
			arrow(33,y+21,d)
			label(TITLES[d],33,y+42)
			for i in CAST.size():
				meadow(58+i*82,y,82,64,i+d,hover=="cast"+str(i))
		else:
			var x=8+d*156
			meadow(x,79,156,256,d,false)
			rect(x+43,295,70,26,INK)
			arrow(x+60,307,d)
			label(TITLES[d],x+90,308)
	label("点击角色放大" if selected<0 else "点击全员返回",51,347,GOLD)
	label("空格  播放 / 暂停",196,347)
	label("← →  逐帧",316,347)
	label("↑ ↓ 调速   Shift 1.5×",444,347)
	label("F2  关闭" if standalone else "F2  返回游戏",585,347,GOLD)
