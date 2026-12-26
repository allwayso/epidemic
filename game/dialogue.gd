extends Control

signal finished(answer:int)
const Paper=preload("res://paper.gd")
const NAMES={"xiao":"小满","ma":"春梅","he":"阿禾","me":"我","zhou":"老周","chen":"陈伯","xu":"许知秋"}
var body=Label.new()
var badge=Label.new()
var frame=TextureRect.new()
var face=TextureRect.new()
var action=Label.new()
var rows=[]
var choices=[]
var selected=0
var lines=[]
var box:StyleBoxTexture

func _ready():
	hide()
	add_child(body)
	box=Paper.style(body,"parchment",24)
	box.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	body.position=Vector2(32,254)
	body.size=Vector2(576,94)
	body.autowrap_mode=TextServer.AUTOWRAP_ARBITRARY
	body.add_theme_constant_override("line_spacing",1)
	box.content_margin_right=18
	box.content_margin_bottom=16
	box.content_margin_top=12
	add_child(frame)
	frame.texture=preload("res://art/portrait.png")
	frame.position=Vector2(38,238)
	frame.scale=Vector2(2,2)
	add_child(face)
	face.position=frame.position+Vector2(6,6)
	add_child(badge)
	Paper.style(badge,"wood")
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	add_child(action)
	action.add_theme_font_override("font",Paper.FONT)
	action.add_theme_font_size_override("font_size",12)
	action.add_theme_color_override("font_color",Color("93492e"))
	action.position=Vector2(520,324)
	for i in 3:
		var row=Label.new()
		add_child(row)
		rows.append(row)

func play(script:Array,options=[]):
	lines=script.duplicate()
	choices=options
	selected=0
	show()
	advance()
	return await finished

func advance():
	if lines.is_empty():
		hide()
		finished.emit(selected)
		return
	var parts=lines.pop_front().split("|")
	var who=parts[0]
	frame.visible=NAMES.has(who)
	face.visible=frame.visible
	if frame.visible:
		face.texture=preload("res://person.gd").portrait(who,parts[2] if parts.size()>2 else "neutral")
	box.content_margin_left=128 if frame.visible else 20
	badge.text=NAMES.get(who,who)
	badge.position=Vector2(156 if frame.visible else 48,238)
	badge.size=Vector2(72,28)
	body.text=parts[1]
	action.text="F  继续"
	refresh()

func refresh():
	var choosing=lines.is_empty() and not choices.is_empty()
	for i in rows.size():
		var row=rows[i]
		row.visible=choosing and i<choices.size()
		if row.visible:
			Paper.style(row,"wood" if i==selected else "night")
			row.text=("▶  " if i==selected else "   ")+choices[i]
			row.position=Vector2(422,247-32*(choices.size()-i))
			row.size=Vector2(180,30)
	if choosing:action.text="↑↓  F 确定"

func key(code):
	if code in [KEY_F,KEY_SPACE,KEY_ENTER]:
		advance()
	elif lines.is_empty() and not choices.is_empty():
		if code in [KEY_W,KEY_UP,KEY_A,KEY_LEFT]:selected=posmod(selected-1,choices.size())
		if code in [KEY_S,KEY_DOWN,KEY_D,KEY_RIGHT]:selected=(selected+1)%choices.size()
		refresh()
