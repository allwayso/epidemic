extends Node2D

@onready var player := CharacterBody2D.new()
@onready var actor := Sprite2D.new()
@onready var camera := Camera2D.new()
var facing := "down"
var elapsed := 0.0
var frames := {}
var animated := []
var trees := []
@onready var guide := CanvasLayer.new()
@onready var guide_camera := Camera2D.new()
var story
var pulse := 0.0
@onready var indoors=preload("res://interiors.gd").new()


func _ready():
	for motion in ["idle","walk"]:
		for side in ["down","up","side"]:
			var key=motion+"_"+side
			frames[key]=load("res://art/farmer_"+key+".png")
	for s in $Village.find_children("*","Sprite2D",true,false):
		if s.has_meta("fps"): animated.append(s)
		if s.name.begins_with("tree_"): trees.append(s)
	$Village.add_child(player)
	player.position = Vector2(56,59)*16
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var feet = CollisionShape2D.new()
	feet.shape = CircleShape2D.new()
	feet.shape.radius=5
	feet.position.y=-4
	player.add_child(feet)
	var shadow=Sprite2D.new()
	shadow.texture=preload("res://art/shadow_small.png")
	player.add_child(shadow)
	player.add_child(actor)
	actor.centered=false
	actor.offset=Vector2(-24,-39)
	player.add_child(camera)
	camera.limit_left=0
	camera.limit_top=0
	camera.limit_right=112*16
	camera.limit_bottom=100*16
	camera.position.y=-24
	add_child(guide_camera)
	guide_camera.enabled=false
	guide_camera.position=Vector2(896,800)
	guide_camera.zoom=Vector2.ONE*0.22
	add_child(guide)
	guide.hide()
	var map_ui = preload("res://guide.gd").new()
	guide.add_child(map_ui)
	map_ui.avatar=player
	var evening=preload("res://evening.gd").new()
	evening.name="Evening"
	add_child(evening)
	indoors.name="Interiors"
	add_child(indoors)
	if "--rooms" in OS.get_cmdline_user_args():
		room_photos()
	if "--photos" in OS.get_cmdline_user_args():
		photos()
	elif not "--rooms" in OS.get_cmdline_user_args() and not "--free" in OS.get_cmdline_user_args() and not "--script" in OS.get_cmdline_args():
		start_story()

func start_story(testing=false):
	story=preload("res://chapter.gd").new()
	story.testing=testing
	add_child(story)

func _physics_process(delta):
	var d=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	d+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	if guide.visible or indoors.frozen() or (story and story.locked()): d=Vector2.ZERO
	player.velocity=d.normalized()*(124 if Input.is_key_pressed(KEY_SHIFT) else 76)
	player.move_and_slide()
	elapsed+=delta
	if d.x:
		facing="side"
		actor.flip_h=d.x<0
	elif d.y:
		facing="up" if d.y<0 else "down"
		actor.flip_h=false
	var moving=d.length_squared()>0
	var action="walk" if moving else "idle"
	actor.texture=frames[action+"_"+facing]
	actor.hframes=6 if moving else 4
	actor.frame=int(elapsed*(11 if moving else 4))%actor.hframes
	pulse-=delta
	if pulse<=0:
		pulse=0.06
		for tree in trees:
			var local=tree.to_local(player.position-Vector2(0,10))
			tree.modulate.a=0.45 if player.position.y<tree.position.y and tree.get_rect().has_point(local) else 1.0
	for s in animated:
		s.frame=int(elapsed*s.get_meta("fps"))%s.hframes
		if s.has_meta("fall"):
			var start=s.get_meta("fall")
			var t=fmod(elapsed+start.x,6.0)
			s.position=start+Vector2(t*7+sin(t*3)*4,t*12-52)
			s.modulate.a=clampf(min(t,6-t),0,1)
		if s.has_meta("drift"):
			var p=s.get_meta("drift")
			s.position=p+Vector2(sin(elapsed+p.x)*18,cos(elapsed*1.5+p.y)*8)

func _unhandled_key_input(event):
	if indoors.room or indoors.busy:return
	if event.pressed and not event.echo:
		if event.keycode==KEY_M or (guide.visible and event.keycode==KEY_ESCAPE):
			toggle_guide()

func toggle_guide():
	guide.visible=not guide.visible
	guide_camera.enabled=guide.visible
	if guide.visible:
		guide_camera.make_current()
		guide.get_child(0).queue_redraw()
	else:
		camera.make_current()

func photos():
	for spot in [["door",36,75],["square",56,59],["river",56,44],["farm",33,76],["mill",84,17],["approach",84,27],["west",69,18],["east",99,17],["station",56,88],["dock",20,38],["orchard",26,27],["spring",33,60],["bakery",76,60],["workshop",80,77],["school",53,26],["dusk",36,75],["guide",56,59],["overview",56,50]]:
		player.position=Vector2(spot[1],spot[2])*16
		if spot[0]=="dusk": $Evening.set_evening(true,0)
		if spot[0]=="guide":
			$Evening.set_evening(false,0)
			toggle_guide()
		if spot[0]=="overview":
			toggle_guide()
			camera.zoom=Vector2.ONE*0.22
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://"+spot[0]+".png")
	print(ProjectSettings.globalize_path("user://"))
	get_tree().quit()


func room_photos():
	await get_tree().physics_frame
	for key in indoors.HOMES:
		indoors.enter(get_node("Village/"+key))
		player.position=Vector2(0,90) if key=="PlayerHome" else Vector2(14,90)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://room_"+key+".png")
		if key=="PlayerHome":
			var press=InputEventKey.new()
			press.keycode=KEY_F
			press.pressed=true
			indoors._unhandled_key_input(press)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("user://room_Note.png")
			indoors._unhandled_key_input(press)
		indoors.leave()
	get_tree().quit()
