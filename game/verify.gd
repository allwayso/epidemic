extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var scene=load("res://village.tscn").instantiate()
	root.add_child(scene)
	await physics_frame
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,224,200)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for obstacle in scene.get_node("Obstacles").get_children():
		var r=Rect2(obstacle.position-obstacle.shape.size/2,obstacle.shape.size).grow(5)
		for x in range(maxi(0,floori(r.position.x/8)),mini(224,ceili(r.end.x/8))):
			for y in range(maxi(0,floori(r.position.y/8)),mini(200,ceili(r.end.y/8))):
				if r.has_point(Vector2(x*8,y*8-4)):grid.set_point_solid(Vector2i(x,y))
	var start=Vector2i(112,118)
	var ok=true
	for dest in [Vector2i(56,89),Vector2i(36,75),Vector2i(33,57),Vector2i(76,57),Vector2i(79,75),Vector2i(48,75),Vector2i(56,43),Vector2i(53,24),Vector2i(86,18),Vector2i(79,30),Vector2i(20,44),Vector2i(29,26),Vector2i(25,70)]:
		var path=grid.get_id_path(start,dest*2)
		print(dest," path steps ",path.size())
		if path.is_empty():ok=false
	# Closing only the steps must isolate the windmill from both flanks.
	grid.fill_solid_region(Rect2i(170,46,4,1))
	var isolated=grid.get_id_path(start,Vector2i(172,36)).is_empty()
	print("Windmill isolated without stairs: ",isolated)
	ok=ok and isolated
	# Close the crossing. The north bank must now be inaccessible.
	grid.fill_solid_region(Rect2i(106,86,14,2))
	ok=ok and grid.get_id_path(start,Vector2i(112,64)).is_empty()
	Input.action_press("ui_up")
	for i in 12: await physics_frame
	Input.action_release("ui_up")
	ok=ok and scene.player.position.y<59*16-6
	scene.toggle_guide()
	await process_frame
	ok=ok and scene.guide_camera.is_current()
	scene.toggle_guide()
	ok=ok and scene.camera.is_current()
	var evening=scene.get_node("Evening")
	ok=ok and evening.lamps.size()==8 and evening.nearest==null
	for lamp in evening.lamps:
		scene.player.position=lamp.get_parent().position+Vector2(0,16)
		await physics_frame
		await physics_frame
		if evening.nearest!=lamp:ok=false
		evening.change_light()
		if lamp.get_node("Glow").enabled:ok=false
		evening.change_light()
		if not lamp.get_node("Glow").enabled:ok=false
	evening.timer=10.0
	var before=evening.train.position.x
	evening.set_evening(true,0.05)
	await create_timer(0.14).timeout
	ok=ok and evening.train.position.x>before and evening.windows.get_shader_parameter("dusk")>0.95
	print("Porch lights: ",evening.lamps.size(),", train X: ",evening.train.position.x)
	print("Checks passed: ",ok)
	quit(0 if ok else 1)
