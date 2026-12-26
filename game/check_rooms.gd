extends SceneTree

var errors=[]
var inspected=0

func _initialize():
	call_deferred("run")

func check(ok:bool,note):
	if not ok:
		errors.append(note)
		push_error(str(note))

func press_f():
	var event=InputEventKey.new()
	event.keycode=KEY_F
	event.pressed=true
	root.push_input(event)
	event.pressed=false
	root.push_input(event)

func test_floor(v):
	var i=v.indoors
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(-76,0,153,60)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for block in i.room.get_node("Collision").get_children():
		var r=Rect2(block.position-block.shape.size*0.5,block.shape.size).grow(5)
		for x in range(-76,77):
			for y in range(60):
				if r.has_point(Vector2(x*2,y*2-4)):grid.set_point_solid(Vector2i(x,y))
	for point in i.inspectables:
		var found=false
		var goal=Vector2i(point.position/2)
		for dy in range(5,16,2):
			if found:break
			for dx in [0,-5,5,-9,9,-12,12]:
				var cell=goal+Vector2i(dx,dy)
				if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):continue
				v.player.position=Vector2(cell*2)
				i.update_focus()
				if i.target!=point:continue
				if grid.get_id_path(Vector2i(0,48),cell).is_empty():continue
				found=true
				press_f()
				check(i.panel.visible and i.panel.text.contains(point.get_meta("title")),point.name)
				press_f()
				check(not i.panel.visible,"close")
				inspected+=1
				break
		check(found,str(i.room.name)+" unreachable "+point.get_meta("title"))

func run():
	var v=load("res://village.tscn").instantiate()
	root.add_child(v)
	await physics_frame
	var i=v.indoors
	v.get_node("Evening").set_evening(true,0)
	for key in i.HOMES:
		var door=v.get_node("Village/"+key)
		var expected=door.position+Vector2(0,18)
		v.player.position=expected
		await physics_frame
		await physics_frame
		press_f()
		await create_timer(0.45).timeout
		check(i.room!=null and i.room.name==key and i.room_camera.is_current(),"enter "+key)
		if i.room==null:break
		Input.action_press("ui_up")
		for frame in 5:await physics_frame
		Input.action_release("ui_up")
		check(v.player.position.y<94,"walk "+key)
		test_floor(v)
		v.player.position=Vector2(0,96)
		press_f()
		await create_timer(0.45).timeout
		check(not i.room and v.camera.is_current() and v.player.position.distance_to(expected)<1,"exit "+key)
		check(v.get_node("Evening").night,"preserve dusk")
		print(key," checked")
	print("Inspected ",inspected," objects. Failures: ",errors)
	quit(0 if errors.is_empty() else 1)
