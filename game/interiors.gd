extends Node2D

const HOMES=["PlayerHome","SpringHome","Bakery","Kitchen","Clinic","Carpenter","OrchardHouse","School","Station"]
const ANCHOR=Vector2(-2048,-2048)
var scene:Node2D
var room:Node2D
var room_camera=Camera2D.new()
var overlay=CanvasLayer.new()
var shade=ColorRect.new()
var hint=Label.new()
var panel=Label.new()
var title=Label.new()
var door:Node2D
var target:Sprite2D
var leaving=false
var busy=false
var inspectables:Array[Sprite2D]=[]
var motion:Array[Sprite2D]=[]
var return_position:Vector2
var font=SystemFont.new()

func _ready():
	scene=get_parent()
	room_camera.enabled=false
	room_camera.position=ANCHOR+Vector2(0,42)
	room_camera.zoom=Vector2(2,2)
	add_child(room_camera)
	overlay.layer=10
	add_child(overlay)
	font.font_names=PackedStringArray(["Microsoft YaHei","SimHei","Noto Sans CJK SC"])
	font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	for label in [hint,panel,title]:
		overlay.add_child(label)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font",font)
		label.add_theme_font_size_override("font_size",15 if label==panel else 13)
		label.add_theme_color_override("font_color",Color("fff1cc"))
		var style=StyleBoxFlat.new()
		style.bg_color=Color("2d202cf5")
		style.border_color=Color("c99b60")
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		style.content_margin_left=9
		style.content_margin_right=9
		style.content_margin_top=4
		style.content_margin_bottom=4
		label.add_theme_stylebox_override("normal",style)
		label.hide()
	overlay.add_child(shade)
	shade.color=Color("1c1523")
	shade.size=Vector2(640,360)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.modulate.a=0

func frozen()->bool:
	return busy or panel.visible

func _physics_process(_delta):
	if room:
		for s in motion:s.frame=int(scene.elapsed*s.get_meta("fps"))%s.hframes
	update_focus()

func update_focus():
	hint.hide()
	door=null
	target=null
	leaving=false
	if scene.guide.visible or frozen():return
	if not room:
		for key in HOMES:
			var n=scene.get_node("Village/"+key)
			var d=scene.player.global_position-n.global_position
			if abs(d.x)<=19 and d.y>=0 and d.y<=30:
				door=n
				var has_lamp=key!="School"
				show_tip("F  进屋    E  晚安灯" if has_lamp else "F  进屋",n.get_global_transform_with_canvas().origin+Vector2(0,-95))
				break
		return
	var pos=scene.player.position
	leaving=abs(pos.x)<=21 and pos.y>=91
	if leaving:
		show_tip("F  出门",Vector2(395,310))
		return
	var best=32.0
	for obj in inspectables:
		var dist=pos.distance_to(obj.position+Vector2(0,-2))
		if dist<best:
			target=obj
			best=dist
	if target:
		var tip=target.get_global_transform_with_canvas().origin
		show_tip("F  "+target.get_meta("title"),tip+Vector2(0,-96 if tip.y>125 else 28))

func show_tip(text:String,pos:Vector2):
	hint.text=text
	hint.reset_size()
	hint.position=Vector2(clamp(pos.x-hint.size.x/2,5,635-hint.size.x),clamp(pos.y,4,327)).round()
	hint.show()

func _unhandled_key_input(event):
	if not event.pressed or event.echo or busy or scene.guide.visible:return
	if panel.visible:
		if event.keycode in [KEY_ESCAPE,KEY_F,KEY_SPACE,KEY_ENTER]:
			panel.hide()
		return
	if event.keycode!=KEY_F:return
	update_focus()
	if door:transition(door)
	elif leaving:transition(null)
	elif target:
		panel.text=target.get_meta("title")+"   ·   F  收起\n"+target.get_meta("description")
		panel.reset_size()
		panel.size.x=maxf(400,panel.size.x)
		panel.position=Vector2(320-panel.size.x/2,350-panel.size.y).round()
		panel.show()
		hint.hide()

func transition(home):
	busy=true
	hint.hide()
	var fade=create_tween()
	fade.tween_property(shade,"modulate:a",1.0,0.14)
	await fade.finished
	if home:enter(home)
	else:leave()
	var back=create_tween()
	back.tween_property(shade,"modulate:a",0.0,0.18)
	await back.finished
	busy=false

func enter(home):
	return_position=home.global_position+Vector2(0,18)
	room=load("res://rooms/"+str(home.name)+".tscn").instantiate()
	title.text=room.get_meta("title")
	title.reset_size()
	title.position=Vector2(6,4)
	title.show()
	room.position=ANCHOR
	add_child(room)
	var evening=scene.get_node("Evening")
	evening.hint.hide()
	if evening.transition:evening.transition.kill()
	evening.tint.color=Color("fff2df") if evening.night else Color.WHITE
	scene.camera.enabled=false
	scene.player.reparent(room.get_node("Furniture"),false)
	scene.player.position=Vector2(0,95)
	scene.player.velocity=Vector2.ZERO
	scene.facing="up"
	scene.actor.flip_h=false
	room_camera.enabled=true
	room_camera.make_current()
	var light=preload("res://daylight.gd").new()
	light.night=evening.night
	light.dusty=home.name=="School"
	room.get_node("Floor").add_child(light)
	for n in room.find_children("*","Sprite2D",true,false):
		if n.has_meta("description"):inspectables.append(n)
		if n.has_meta("fps"):motion.append(n)
		if n.has_meta("window"):
			light.windows.append(n.position.x)
			if evening.night:n.modulate=Color("7e80af")
		if n.name.begins_with("lamp_table_lit") or n.name.begins_with("stove") or n.name.begins_with("fireplace") or n.name.begins_with("Oven"):
			var glow=PointLight2D.new()
			glow.texture=evening.light_map
			glow.position.y=-15
			glow.energy=0.50
			n.add_child(glow)

func leave():
	title.hide()
	motion.clear()
	inspectables.clear()
	target=null
	scene.player.reparent(scene.get_node("Village"),false)
	scene.player.position=return_position
	scene.player.velocity=Vector2.ZERO
	scene.facing="down"
	scene.actor.flip_h=false
	room_camera.enabled=false
	scene.camera.enabled=true
	scene.camera.make_current()
	scene.get_node("Evening").set_evening(scene.get_node("Evening").night,0)
	remove_child(room)
	room.queue_free()
	room=null
	leaving=false
