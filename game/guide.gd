extends Node2D

const PLACES = [
	["老果园",20,19],["旧小学",53,20],["风车坡",86,12],
	["诊所",79,28],["码头",20,39],["老石桥",56,42],
	["春梅家",31,54],["老树广场",56,53],["面包店",77,54],
	["我的家",30,72],["公共厨房",49,72],["木工作坊",80,72],
	["火车站",51,86]
]
var avatar: Node2D
var font = preload("res://ui/fusion-pixel-12px-monospaced-zh_hans.ttf")
const INK=Color("203c32")
const PAPER=Color("fff3cc")
func _draw():
	for r in [Rect2(0,0,123,360),Rect2(517,0,123,360),Rect2(123,0,394,4),Rect2(123,356,394,4)]:
		draw_rect(r,INK)
	draw_string(font,Vector2(17,48),"春见村",-1,-1,24,PAPER)
	draw_string(font,Vector2(19,73),"村庄导览",-1,-1,12,PAPER)
	draw_string(font,Vector2(20,320),"M  返回",-1,-1,12,PAPER)
	draw_string(font,Vector2(550,49),"北 ↑",-1,-1,12,PAPER)
	draw_circle(Vector2(538,314),5,Color("ff7851"))
	draw_string(font,Vector2(550,319),"你在这里",-1,-1,12,PAPER)
	var story=get_parent().get_parent().story
	var destination=story.guide_target() if story else ""
	if story:
		draw_string(font,Vector2(14,126),"去  "+destination if destination else "自由散步",-1,-1,12,Color("ffd67b"))
	for p in PLACES:
		var pos=Vector2(320,180)+(Vector2(p[1],p[2])*16-Vector2(896,800))*0.22
		var w=font.get_string_size(p[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12).x
		draw_rect(Rect2(pos.x-w/2-4,pos.y-10,w+8,20),Color("994123") if p[0]==destination else Color("213525eb"))
		draw_string(font,pos+Vector2(-w/2,5),p[0],HORIZONTAL_ALIGNMENT_LEFT,-1,12,PAPER)
	var point=Vector2(320,180)+(avatar.position-Vector2(896,800))*0.22
	draw_circle(point,6,Color.WHITE)
	draw_circle(point,4,Color("fa522c"))
	if story and story.season.active:
		var game=story.season
		for key in game.choices:
			var pos=Vector2(320,180)+(game.targets[key].world-Vector2(896,800))*0.22
			draw_circle(pos,4,Color("28223e"))
			draw_circle(pos,3,Color("ffdf63") if key==game.track else Color("9ee3bd"))
		if game.track!="":
			draw_string(font,Vector2(16,160),game.targets[game.track].verb,-1,-1,12,PAPER)
			if game.choices.size()>1:draw_string(font,Vector2(16,190),"Q 切换目标",-1,-1,12,PAPER)
