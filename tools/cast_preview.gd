extends SceneTree

const Person=preload("res://person.gd")
const Names=preload("res://dialogue.gd").NAMES
const Paper=preload("res://paper.gd")
const ORDER=["me","ma","he","chen","zhou","xiao","xu"]
const W=864
const H=252

func _initialize():
	call_deferred("run")

func check_art():
	assert(Person.WALK.get_size()==Vector2(144,512))
	assert(Person.FACES.get_size()==Vector2(400,700))
	for id in ORDER:
		for mood in Person.MOODS:
			var face=Person.portrait(id,mood)
			assert(face.region.position.x>=0 and face.region.position.y>=0)
		var p=Person.new(id)
		for direction in ["up","down","side"]:
			if direction=="side" and not id in ["me","chen"]:continue
			for i in 4:
				p.travel=i*7
				p.pose(direction,70)
				assert(p.frame_coords.x==i+2)
				var origin=p.frame_coords*Vector2i(24,32)
				var pixels=Person.WALK.get_image().get_region(Rect2i(origin,Vector2i(24,32)))
				assert(pixels.get_used_rect().end.y==30)
		p.free()
	print("Verified portraits, animation strips and foot anchors.")

func run():
	check_art()
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var canvas=SubViewport.new()
	canvas.size=Vector2i(W,H)
	canvas.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	canvas.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(canvas)
	var paper=Label.new()
	Paper.style(paper,"night")
	paper.size=canvas.size
	canvas.add_child(paper)
	for i in ORDER.size():
		var id=ORDER[i]
		var x=72+i*120
		var frame=Sprite2D.new()
		frame.texture=preload("res://art/portrait.png")
		frame.scale=Vector2(2,2)
		frame.position=Vector2(x,73)
		canvas.add_child(frame)
		var face=Sprite2D.new()
		face.texture=Person.portrait(id,["neutral","happy","neutral","happy","neutral","happy","neutral"][i])
		face.position=frame.position
		canvas.add_child(face)
		var label=Label.new()
		Paper.style(label,"wood")
		label.text=Names[id] if id!="me" else "返乡青年"
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.size=Vector2(78,28)
		label.position=Vector2(x-39,122)
		canvas.add_child(label)
		var person=Person.new(id)
		person.scale=Vector2(3,3)
		person.position=Vector2(x,238)
		person.process_mode=Node.PROCESS_MODE_DISABLED
		person.frame_coords.x=0
		canvas.add_child(person)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../Builds"))
	quit(canvas.get_texture().get_image().save_png("res://../Builds/cast.png"))
