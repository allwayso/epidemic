extends Node2D

# Lighting preview only. No story time elapses when testing dusk.
const ON=preload("res://pixels/LightOn.png")
const OFF=preload("res://pixels/LightOff.png")
var lamps:Array[Sprite2D]=[]
var windows=ShaderMaterial.new()
var tint=CanvasModulate.new()
var night=false
var train=Node2D.new()
var timer=0.0
var light_map=GradientTexture2D.new()
var transition:Tween
var hint=Label.new()
var nearest:Sprite2D
var scene:Node2D

func _ready():
	scene=get_parent()
	add_child(tint)
	windows.shader=preload("res://windows.gdshader")
	windows.set_shader_parameter("dusk",0.0)
	var grad=Gradient.new()
	grad.offsets=PackedFloat32Array([0.0,0.20,0.48,1.0])
	grad.colors=PackedColorArray([Color("ffedaf"),Color("ffa550bd"),Color("ff993460"),Color("ffad4400")])
	light_map.gradient=grad
	light_map.width=96
	light_map.height=96
	light_map.fill=GradientTexture2D.FILL_RADIAL
	light_map.fill_from=Vector2(0.5,0.5)
	light_map.fill_to=Vector2(0.5,0)
	for s in scene.get_node("Village").find_children("*","Sprite2D",true,false):
		if s.get_meta("windows",false):s.material=windows
		if s.has_meta("porch"):
			lamps.append(s)
			var glow=PointLight2D.new()
			glow.texture=light_map
			glow.name="Glow"
			glow.position=Vector2(0,-9)
			glow.energy=0.65
			glow.texture_scale=1.2
			s.add_child(glow)
		elif s.name.begins_with("lamp_post"):
			var street=PointLight2D.new()
			street.texture=light_map
			street.position=Vector2(0,-32)
			street.texture_scale=1.55
			street.energy=0.74
			street.enabled=false
			street.add_to_group("streetlights")
			s.add_child(street)
	hint.material=CanvasItemMaterial.new()
	hint.material.light_mode=CanvasItemMaterial.LIGHT_MODE_UNSHADED
	hint.text=" E "
	preload("res://paper.gd").style(hint)
	hint.z_index=5
	add_child(hint)
	hint.hide()
	add_child(train)
	train.position=Vector2(1100,93*16-4)
	train.z_index=1
	for k in 4:
		var car=Sprite2D.new()
		car.texture=preload("res://pixels/LocalTrain.png")
		car.position=Vector2(-88*k,-18)
		train.add_child(car)

func change_light():
	if not is_instance_valid(nearest): return
	var on=nearest.texture==OFF
	nearest.texture=ON if on else OFF
	nearest.get_node("Glow").enabled=on

func set_evening(value:bool,seconds:float=1.0):
	night=value
	if transition: transition.kill()
	var color=Color("8685be") if value else Color.WHITE
	if seconds>0:
		transition=create_tween()
		transition.tween_property(tint,"color",color,seconds)
		transition.parallel().tween_property(windows,"shader_parameter/dusk",float(value),seconds)
	else:
		tint.color=color
		windows.set_shader_parameter("dusk",float(value))
	for lamp in get_tree().get_nodes_in_group("streetlights"):
		lamp.enabled=value

func _unhandled_key_input(event):
	if scene.indoors.room or scene.indoors.busy or scene.guide.visible or not event.pressed or event.echo:return
	if event.keycode==KEY_N: set_evening(not night)
	if event.keycode==KEY_E: change_light()

func _physics_process(delta):
	nearest=null
	var best=39.0
	for s in lamps:
		var diff=scene.player.position-s.get_parent().position
		if diff.y>=-1 and diff.length()<best:
			best=diff.length()
			nearest=s
	hint.visible=(not scene.story or (nearest and nearest.get_parent().name=="PlayerHome" and not scene.story.covers_hint())) and nearest!=null and not scene.guide.visible and not scene.indoors.room and not scene.indoors.busy and scene.indoors.door==null
	if hint.visible:hint.position=nearest.global_position-Vector2(20,59)
	# The independent scenery preview loops. The story uses the village clock.
	if scene.story:
		var current=scene.story
		if current.phase in ["meet","case"]:
			if not current.curtain.visible:timer+=delta
			train.visible=timer<20
			train.position.x=1100+roundf(pow(maxf(0,timer-8),2)*14)
		else:
			var chapter=current.season.chapter if current.season.active else 1
			train_at(current.calendar.minutes,chapter)
		return
	# Dwell at the platform, then accelerate and brake smoothly on each loop.
	timer=fmod(timer+delta,32.0)
	var t=maxf(timer-8.0,0.0)
	var travel=5*t*t if t<4 else (40*t-80 if t<20 else 800-5*(24-t)*(24-t))
	train.position.x=roundf(1100+travel*3.2)
	if train.position.x>2210:train.position.x-=2560

func train_at(minutes,chapter):
	train.hide()
	if chapter in [3,4]:return
	var stops=[480,1020]
	if chapter<5:stops.append(1044)
	for stop in stops:
		var t=minutes-stop
		if t < -10 or t > 12:continue
		var way=-1 if stop==1044 else 1
		train.show()
		train.position.x=1100+way*roundf(14*(pow(maxf(0,t-2),2)-pow(minf(0,t),2)))
		return
