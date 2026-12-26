extends Control

signal result(caught:bool)
const Paper=preload("res://paper.gd")
var elapsed=0.0
var bite=1.7
var tolerance=1.0
var info=Label.new()
var caption=Label.new()


func _ready():
	hide()
	position=Vector2(140,225)
	size=Vector2(360,119)
	build_labels()

func build_labels():
	add_child(caption)
	Paper.style(caption,"wood")
	caption.position=Vector2(6,0)
	add_child(info)
	Paper.style(info,"night")
	info.position=Vector2(11,81)

func cast_line(has_stone):
	elapsed=0
	bite=randf_range(1.55,2.8)
	tolerance=1.5 if has_stone else 1.0
	caption.text="石桥垂钓　·　圆石压线" if has_stone else "石桥垂钓"
	info.text="等鱼漂沉下去再按 F 收线　　　 Esc 收竿"
	show()
	return await result

func key(code):
	if code==KEY_ESCAPE:finish(false)
	elif code in [KEY_F,KEY_ENTER,KEY_SPACE]:
		if elapsed>=bite and elapsed<=bite+tolerance:finish(true)
		elif elapsed>0.25:
			finish(false)

func finish(caught):
	hide()
	result.emit(caught)

func _process(delta):
	if not visible:return
	elapsed+=delta
	if elapsed>bite+tolerance:
		finish(false)
		return
	if elapsed>=bite:info.text="咬钩了！　 F 收线"
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,13,360,106),Color("412635"))
	draw_rect(Rect2(3,16,354,100),Color("e7af62"))
	draw_rect(Rect2(6,19,348,94),Color("275465"))
	for i in 25:
		var x=14+fmod(i*73+elapsed*12,316)
		var y=31+(i*19)%49
		draw_rect(Rect2(floor(x),y,20,2),Color("60969d55"))
	var focus=clampf((elapsed-bite+1.2)/1.3,0.0,1.0)
	var fx=round(320-130*focus)
	draw_rect(Rect2(fx,61,18,7),Color("143f50"))
	draw_rect(Rect2(fx+18,59,5,12),Color("143f50"))
	var down=clampf((elapsed-bite)*7,0.0,1.0)
	var cy=40+round(sin(elapsed*9)*2+down*22)
	draw_line(Vector2(61,35),Vector2(171,cy),Color("ffefc1"),1)
	draw_rect(Rect2(169,cy-6,4,15),Color("fff4cf"))
	draw_rect(Rect2(168,cy-8,6,9),Color("ff6942"))
	draw_rect(Rect2(162,48,18,2),Color("a8e5e3"))
	if down>0:
		for i in 4:
			draw_rect(Rect2(151+i*12,45-i%2*6,4,3),Color("f5f4bb"))
