extends Sprite2D

# Sheet order shared with art/portraits and the two Godot import tools.
const IDS=["xiao","he","ma","xu","me","zhou","chen"]
const MOODS=["neutral","happy","thinking","surprised"]
const FACES=preload("res://cast/faces.png")
const WALK_SPEED=76.0
const WALK_FRAMES=8
const CYCLE_PIXELS=28.0
const STEP_PIXELS=CYCLE_PIXELS/WALK_FRAMES
const WALK=preload("res://cast/walk.png")
var role:int
var clock=0.0
var direction="down"
var speed=0.0
var travel=0.0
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

func pose(facing:String,pixels_per_second=0.0):
	direction=facing
	speed=pixels_per_second
	if speed==0.0:travel=0
	show_frame()

func _process(delta):
	clock+=delta
	travel=fmod(travel+speed*delta,CYCLE_PIXELS)
	show_frame()

func show_frame():
	var row=role*3+int(direction=="up")
	if direction in ["left","right"]:row=role*3+2
	flip_h=direction=="left"
	var column=0
	if speed>0:
		column=2+int(travel/STEP_PIXELS)%WALK_FRAMES
	elif direction!="up" and fmod(clock+blink_offset,3.7)<0.12:
		column=1
	frame_coords=Vector2i(column,row)
