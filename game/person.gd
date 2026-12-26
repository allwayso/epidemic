extends Sprite2D

# Sheet order shared with art/portraits and the two Godot import tools.
const IDS=["xiao","he","ma","xu","me","zhou","chen"]
const MOODS=["neutral","happy","thinking","surprised"]
const FACES=preload("res://cast/faces.png")
const WALK_SPEED=76.0
const WALK_FRAMES=8
const WALK_FPS=8.0
const SPRINT_RATE=1.5
const WALK=preload("res://cast/walk.png")
var role:int
var clock=0.0
var direction="down"
var moving=false
var walk_rate=1.0
var walk_phase=0.0
var blink_offset:float

static func portrait(id:String,mood:String)->AtlasTexture:
	var view=AtlasTexture.new()
	view.atlas=FACES
	view.region=Rect2(100*MOODS.find(mood),100*IDS.find(id),100,100)
	view.filter_clip=true
	return view

func _init(id:String):
	role=IDS.find(id)
	texture=WALK
	hframes=2+WALK_FRAMES
	vframes=IDS.size()*3
	centered=false
	offset=Vector2(-12,-30)
	blink_offset=fmod(0.6+role*1.37,3.7)
	pose("down")
	var shadow=Sprite2D.new()
	shadow.texture=preload("res://art/shadow_small.png")
	shadow.modulate.a=0.34
	shadow.show_behind_parent=true
	shadow.position.y=-1
	add_child(shadow)

func pose(facing:String,walking:bool=false,sprinting:bool=false):
	direction=facing
	moving=walking
	walk_rate=SPRINT_RATE if sprinting else 1.0
	if not moving:walk_phase=0.0
	show_frame()

func _process(delta):
	clock+=delta
	if moving:walk_phase=fmod(walk_phase+delta*WALK_FPS*walk_rate,WALK_FRAMES)
	show_frame()

func show_frame():
	var row=role*3+int(direction=="up")
	if direction in ["left","right"]:row=role*3+2
	flip_h=direction=="left"
	var column=0
	if moving:
		column=2+int(walk_phase)
	elif direction!="up" and fmod(clock+blink_offset,3.7)<0.12:
		column=1
	frame_coords=Vector2i(column,row)
