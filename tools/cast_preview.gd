extends SceneTree

const Person=preload("res://person.gd")
const Names=preload("res://dialogue.gd").NAMES
const Paper=preload("res://paper.gd")
const ORDER=["me","ma","he","chen","zhou","xiao","xu"]
const W=864
const H=252

func _initialize():
	call_deferred("run")

# With a transparent margin, both the body and its background must each
# have a single edge-connected region. This catches diagonal-only joints,
# detached pixels and holes in the middle of moving limbs.
func check_connections(pixels:Image, cell:Vector2i):
	var size=pixels.get_size()+Vector2i(2,2)
	var mask=PackedByteArray()
	mask.resize(size.x*size.y)
	for y in pixels.get_height():
		for x in pixels.get_width():
			if pixels.get_pixel(x,y).a>0.5:mask[(y+1)*size.x+x+1]=1
	for value in [0,1]:
		var start=mask.find(value)
		assert(start>=0)
		var queue=[start]
		mask[start]=2
		while not queue.is_empty():
			var pos=queue.pop_back()
			for delta in [1,-1,size.x,-size.x]:
				var next=pos+delta
				if next<0 or next>=mask.size() or mask[next]!=value:continue
				if abs(pos%size.x-next%size.x)>1:continue
				mask[next]=2
				queue.append(next)
		var gap=mask.find(value)
		assert(gap==-1,"Atlas cell %s, %s at (%d, %d)" % [cell,"loose pixels" if value else "hole",gap%size.x-1,gap/size.x-1])

func check_art():
	assert(Person.WALK.get_size()==Vector2(240,672))
	assert(Person.FACES.get_size()==Vector2(400,700))
	var sheet=Person.WALK.get_image()
	for row in 21:
		for col in 10:
			var cell=Vector2i(col,row)
			check_connections(sheet.get_region(Rect2i(cell*Vector2i(24,32),Vector2i(24,32))),cell)
	for id in ORDER:
		for mood in Person.MOODS:
			var face=Person.portrait(id,mood)
			assert(face.region.position.x>=0 and face.region.position.y>=0)
		var p=Person.new(id)
		for direction in ["up","down","left","right"]:
			var seen=[]
			for i in Person.WALK_FRAMES:
				p.pose(direction,true)
				if i:p._process(0.125)
				assert(p.frame_coords.x==i+2 and p.flip_h==(direction=="left"))
				var origin=p.frame_coords*Vector2i(24,32)
				var pixels=sheet.get_region(Rect2i(origin,Vector2i(24,32)))
				assert(pixels.get_used_rect().end.y==30)
				assert(not pixels.get_data() in seen,"%s %s repeats pose %d" % [id,direction,i+1])
				seen.append(pixels.get_data())
			p._process(0.115)
			assert(p.frame_coords.x==9)
			p._process(0.01)
			assert(p.frame_coords.x==2)
			p._process(0.125)
			p.pose(direction,true,true)
			p._process(0.25)
			assert(p.frame_coords.x==6)
			p.pose(direction,true)
			p._process(0.25)
			assert(p.frame_coords.x==8)
			p.pose(direction)
		p.free()
	print("Verified all 210 silhouettes, portraits, eight distinct poses per direction and foot anchors.")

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
