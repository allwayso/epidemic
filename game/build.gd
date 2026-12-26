# Run via --headless --script build.gd after importing the art.
extends SceneTree

const W = 112
const H = 100
const DIRS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var world := Node2D.new()
var objects := Node2D.new()
var shapes := StaticBody2D.new()
var tiles := TileSet.new()
var sizes = JSON.parse_string(FileAccess.get_file_as_string("res://art/sizes.json"))
var rng := RandomNumberGenerator.new()
var used := {}
var paths := {}
var water := {}
var paving := {}
var dirt := {}
var walls := {}
var north := []
var south := []
var decor: TileMapLayer
var borders: TileMapLayer

func put(parent: Node, node: Node, label: String):
	node.name = label
	parent.add_child(node, true)
	node.owner = world
	return node

func layer(label: String) -> TileMapLayer:
	var n := TileMapLayer.new()
	n.tile_set = tiles
	put(world,n,label)
	return n

func uv(i: int) -> Vector2i:
	return Vector2i(i%16, i/16)

func tile(n: TileMapLayer, x: int, y: int, i: int):
	n.set_cell(Vector2i(x,y),0,uv(i))

func make_tiles():
	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://art/spring.png")
	atlas.texture_region_size = Vector2i(16,16)
	tiles.add_source(atlas,0)
	for i in range(1072):
		if i >= 656 and i < 704: continue
		atlas.create_tile(uv(i))
		if i >= 640 and i < 656:
			atlas.set_tile_animation_columns(uv(i),1)
			atlas.set_tile_animation_frames_count(uv(i),4)
			atlas.set_tile_animation_speed(uv(i),4.0)
	var rail := TileSetAtlasSource.new()
	rail.texture = load("res://art/rail.png")
	tiles.add_source(rail,1)
	rail.create_tile(Vector2i.ZERO)

func block(x: float,y: float,w: float,h: float):
	var box := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w,h)*16
	box.shape = rect
	box.position = Vector2(x,y)*16
	put(shapes,box,"Block")

func fill(set_: Dictionary,x:int,y:int,w:int,h:int):
	for a in range(x,x+w):
		for b in range(y,y+h):
			set_[Vector2i(a,b)] = true

func reserve(x:int,y:int,w:int,h:int):
	fill(used,x,y,w,h)

func stroke(points: Array, radius:float):
	for k in range(1,points.size()):
		var a = Vector2(points[k-1][0],points[k-1][1])
		var b = Vector2(points[k][0],points[k][1])
		for i in range(int(a.distance_to(b)*2)+1):
			var p = a.move_toward(b,i*0.5)
			for x in range(floori(p.x)-2,ceili(p.x)+3):
				for y in range(floori(p.y)-2,ceili(p.y)+3):
					if Vector2(x,y).distance_to(p) <= radius:
						paths[Vector2i(x,y)] = true
						reserve(x-1,y-1,3,3)

# Corner masks keep the winding shoreline and paths on the same 16 px grid.
func paint(label:String, field:Dictionary, start:int, plain:int=0):
	var n = layer(label)
	for y in H:
		for x in W:
			var mask = 0
			for k in 4:
				if field.has(Vector2i(x+k%2,y+k/2)): mask |= 1<<k
			if mask:
				var index = start+mask
				if mask==15 and plain: index=plain+rng.randi_range(0,2)
				tile(n,x,y,index)

func terrain():
	var base = layer("Meadow")
	var material=ShaderMaterial.new()
	material.shader=load("res://meadow.gdshader")
	base.material=material
	for x in W:
		for y in H:
			tile(base,x,y,rng.randi_range(1,8))
	for x in W+1:
		var bend = roundi(1.9*sin((x-56)*0.119)+0.8*sin((x-56)*0.26))
		var top = 40+bend
		var bottom = 46+bend+roundi(1.1*sin((x-56)*0.205))
		if abs(x-56)<=8:
			top=40
			bottom=46
		north.append(top)
		south.append(bottom)
		fill(water,x,top,1,bottom-top+1)
		reserve(x,top-2,1,bottom-top+5)
		if x<54 or x>=58:
			var lo = 45 if x>=19 and x<22 else top
			block(x+0.5,(bottom+lo)*0.5,1,bottom-lo)
	stroke([[56,90],[56,81],[58,76],[58,71],[56,65],[56,28],[53,23],[53,11]],1.78)
	stroke([[14,61],[28,61],[38,59],[56,59],[68,59],[76,60],[89,60],[101,56]],1.55)
	stroke([[20,81],[27,79],[40,79],[48,76],[58,76],[67,77],[77,76],[90,78]],1.48)
	stroke([[33,56],[33,61],[36,67],[36,74],[39,79]],1.26)
	stroke([[76,56],[76,65],[79,70],[79,76],[83,83]],1.32)
	stroke([[20,43],[20,33],[30,33],[42,31],[57,32],[69,31],[79,33],[95,30]],1.42)
	stroke([[31,34],[31,26],[26,21],[26,12]],1.34)
	stroke([[79,33],[79,25],[86,21],[86,14]],1.34)
	stroke([[48,73],[48,77]],1.18)
	stroke([[49,90],[49,88],[67,88]],1.5)
	for x in range(44,69):
		for y in range(49,69):
			if Vector2(x-51,y-55).length()<2.8: continue
			if Vector2((x-56)/11.0,(y-58)/7.1).length()<1:
				paving[Vector2i(x,y)]=true
				reserve(x-2,y-2,5,5)
	fill(paving,40,87,33,5)
	reserve(36,84,41,10)
	for p in [[19,66,11,8],[21,53,7,5],[85,64,9,5],[14,18,8,6]]:
		fill(dirt,p[0],p[1],p[2],p[3])
		reserve(p[0]-2,p[1]-2,p[2]+4,p[3]+4)
	paint("Footpaths",paths,560,16)
	paint("Square",paving,576,20)
	paint("Garden",dirt,608)
	paint("SpringRiver",water,640)
	decor=layer("Crossings")
	for y in range(39,47):
		for x in range(54,58): tile(decor,x,y,rng.randi_range(20,22))
		for x in [53,58]: tile(decor,x,y,720+(4 if y==39 else 1 if y==46 else 5))
	for x in [53.5,58.5]: block(x,43,0.8,8)
	for y in range(40,45):
		for x in range(19,22):
			tile(decor,x,y,755+(x-19)+(0 if y==40 else 32 if y==44 else 16))
	block(20.5,45,3,0.4)
	for x in W:
		decor.set_cell(Vector2i(x,92),1,Vector2i.ZERO)
		decor.set_cell(Vector2i(x,94),1,Vector2i.ZERO)
	block(56,92.1,W,0.45)
	block(56,5,W,1)
	for x in [5,107]: block(x,49,1,90)
	borders=layer("Borders")

func prop(key:String,x:float,y:float,scale_factor:float=1.0,solid:float=0,frame:int=0) -> Sprite2D:
	var a = sizes[key]
	var s := Sprite2D.new()
	s.texture=load("res://art/"+key+".png")
	s.centered=false
	s.offset=-Vector2(a[0],a[1])
	s.hframes=int(a[2])
	s.frame=frame
	s.scale=Vector2.ONE*scale_factor
	s.position=(Vector2(x,y)*16).round()
	if a[3]>0 and not key.begins_with("crop") and not key.begins_with("door"):
		s.set_meta("fps",a[3])
	put(objects,s,key)
	if solid>0:
		block(x,y-0.28,solid,0.62)
	if key.begins_with("tree_") or solid>0:
		var shade=Sprite2D.new()
		shade.texture=load("res://art/shadow_large.png" if key.begins_with("tree_") else "res://art/shadow_medium.png")
		shade.position=s.position+Vector2(2,-1)
		shade.scale=s.scale*Vector2(2.35,1.9) if key.begins_with("tree_") else s.scale*Vector2(1.45,1.35)
		shade.modulate.a=0.28
		put(world,shade,"Shade")
	return s

func fence(x:int,y:int,w:int,h:int,gap:int,base:int=704):
	for a in range(x,x+w+1):
		for b in range(y,y+h+1):
			if a!=x and a!=x+w and b!=y and b!=y+h: continue
			if b==y+h and abs(a-gap)<=1: continue
			walls[Vector2i(a,b)]=base
	for p in walls:
		var mask=0
		for k in 4:
			if walls.has(p+DIRS[k]): mask |= 1<<k
		tile(borders,p.x,p.y,walls[p]+mask)

func original(parent:Node, key:String, pos:Vector2) -> Sprite2D:
	var s=Sprite2D.new()
	s.texture=load("res://pixels/"+key+".png")
	s.centered=false
	s.offset=Vector2(-s.texture.get_width()/2,-s.texture.get_height())
	s.position=pos.round()
	put(parent,s,key)
	return s

func street_prop(key:String,x:float,y:float,width:float):
	original(objects,key,Vector2(x,y)*16)
	block(x,y-0.27,width,0.64)

func home(label:String,x:int,y:int,chimney:int=0):
	var group=Node2D.new()
	group.position=Vector2(x,y)*16
	put(objects,group,label)
	var facade=original(group,label,Vector2(0,2))
	facade.set_meta("windows",label!="School")
	var w=(facade.texture.get_width()-12)/16
	block(x,y-2,w,4)
	reserve(x-w/2-2,y-6,w+4,9)
	if chimney:
		var smoke=prop("smoke",x+chimney/16.0,y-5.55)
		smoke.owner=null
		smoke.reparent(group)
		smoke.owner=world
	if label!="School":
		var lamp=original(group,"LightOn",Vector2(15,-10))
		lamp.set_meta("porch",true)
	if label in ["PlayerHome","SpringHome","OrchardHouse","Bakery","Carpenter"]:
		prop("mailbox",x-3.6,y+0.8,1,0.5)
	if label in ["SpringHome","Bakery","Kitchen","Clinic"]:
		prop("flower_pot",x+1.45,y+0.4,1,0.45)
		prop("flower_bed",x-2,y+0.5,1,1.6)

func tree(key:String,x:float,y:float,factor:float=1):
	var s=prop("tree_"+key,x,y,factor,0.9*factor)
	s.modulate=Color.from_hsv(rng.randf_range(0.16,0.36),rng.randf_range(0.0,0.095),rng.randf_range(0.9,1.0))

func gardens():
	for v in [[19,66,10,7],[21,53,6,4],[85,64,8,4],[14,18,7,5]]:
		for x in range(v[0],v[0]+v[2]):
			for y in range(v[1],v[1]+v[3]):
				if x==v[0]+4 or y==v[1]+3: continue
				var stage=rng.randi_range(2,4)
				if v[0]==19:
					# Abandoned plot. Keep gaps between weedy clumps.
					if (x+y*3)%5<2:prop(["fern","rock_small","mushrooms","pebbles"][(x*y)%4],x+0.5,y+1)
				else:
					prop(["crop_radish","crop_peas","crop_strawberry","crop_carrot"][(x/3+y/4)%4],x+0.5,y+1,1,0,stage)
	fence(17,64,14,11,25)
	fence(19,51,10,7,25)
	fence(83,62,13,9,90)
	prop("scarecrow",23.5,70,1,0.7).rotation=-0.14
	prop("watering_can",30,73)
	prop("wheelbarrow",31,77,1,1.5)
	prop("crate_carrots",29,58,1,1)
	prop("chicken_coop",90,74,1,2.8)
	prop("chicken_eat",92,75)
	prop("chicken_idle",88,74)
	for y in [14,19,24,29]:
		for x in [11,16,21,35,40]:
			if y in [19,24] and x in [16,21]:continue
			tree("apple",x+rng.randf_range(-0.4,0.4),y)
	reserve(9,10,34,21)
	for x in [34,38,42]:
		prop("beehive_box",x,27,1,0.9)
	prop("crate_apples",23,28,1,1)
	prop("ladder",21,28)
	prop("basket",15,27)
	prop("barrel",18,38,1,0.75)
	prop("crate",17,38.4,1,0.9)
	prop("bucket",22.6,39.8)
	prop("sign",22,35,1,0.55)
	for k in [24,27,30,33,36]:
		prop("flowers_daisy",k,north[k]-1.4)
	for k in [7,10,13,16,19,22,28,31,34,37]:
		tree("pine",k,9)
	for k in [43,47,51,55,59,63]:
		tree("apple",k,17)
	prop("bench",47,25,1,2)
	prop("notice_board",57,25,1,1.6)
	prop("flower_bed",50,24)
	prop("flower_bed",56,24)
	prop("bench",75,31,1,2)
	prop("flower_bed",82,30)
	prop("bush_flowers",75,30)
	prop("sign",81,31)
	reserve(43,16,23,12)
	reserve(74,23,10,10)

const Hill = preload("res://hill.gd")

func windmill_hill():
	# Repaint only the approach so the seeded village scatter stays unchanged.
	var saved_used=used.duplicate()
	var trail=world.get_node("Footpaths")
	for y in range(18,28):
		for x in range(77,90):
			paths.erase(Vector2i(x,y))
	stroke([[85,32],[85,28],[86,26],[86,18]],1.34)
	used=saved_used
	for y in range(18,33):
		for x in range(76,90):
			var mask=0
			for k in 4:
				if paths.has(Vector2i(x+k%2,y+k/2)): mask |= 1<<k
			if mask: tile(trail,x,y,560+mask)
			else: trail.erase_cell(Vector2i(x,y))
	var hill=Hill.new()
	put(world,hill,"WindmillHill")
	for x in range(Hill.PROFILE[0][0], Hill.END):
		var span=Hill.bounds(x)
		block(x+0.5,span.x,1,0.55)
		if x not in [Hill.STAIRS,Hill.STAIRS+1]:
			block(x+0.5,span.y+1,1,2)
		for side in [-1,1]:
			var other=Hill.bounds(x+side)
			var edge=x+0.5+0.5*side
			if other==Vector2i.ZERO:
				block(edge,(span.x+span.y)*0.5,0.55,span.y-span.x)
			elif other.x>span.x:
				block(edge,(span.x+other.x)*0.5,0.55,other.x-span.x)
			if other.y>0 and other.y<span.y:
				block(edge,(span.y+other.y)*0.5,0.55,span.y-other.y)
	for at in [[66,18],[68,22],[72,24],[94,24],[97,23],[100,17],[72,10],[95,9]]:
		prop("bush_round",at[0],at[1])
		prop("flowers_daisy",at[0]+0.75,at[1]+0.4)
	for at in [[68,21],[96,23.7],[100.5,19],[73,9],[99,12]]:
		prop("rock_small",at[0],at[1])
	reserve(67,21,32,4)
	var scatter_state=rng.state
	for at in [[66,14],[69,11],[75,9],[80,8],[94,9],[99,12],[101,16],[69,23],[97,25]]:
		tree("pine_small",at[0],at[1],1.1)
	for at in [[69,17],[72,13],[74,12],[81,18],[89,19],[90,14],[95,17],[97,15],[76,20],[88,21],[79,12]]:
		prop("flowers_daisy",at[0],at[1])
	for at in [[70,15],[78,11],[91,11],[96,14]]:
		prop("bush_flowers",at[0],at[1])
	rng.state=scatter_state

func village():
	home("SpringHome",33,56,37)
	home("Bakery",76,56,34)
	home("PlayerHome",36,74)
	home("Carpenter",79,74)
	home("Kitchen",48,74,44)
	home("School",53,23)
	home("Clinic",79,29)
	home("OrchardHouse",29,25)
	home("Station",47,87)
	street_prop("BoatFrame",73.8,68,4.4)
	street_prop("BreadBox",78.6,56.6,1.85)
	street_prop("RailSign",55,89.7,1.3)
	street_prop("Shelter",61,89.3,4.3)
	prop("bench",61,89.6,1,2)
	prop("picnic_table",80.5,58.5,1,2.2)
	prop("chair",78.7,58.7,1,0.58)
	prop("chair",16.9,28,1,0.6)
	prop("chair",19.1,28,1,0.6)
	prop("stool",18,27.7,1,0.5)
	prop("washing_line",38,55,1,2.8)
	prop("basket",36.4,56.2)
	for k in [45,47,49,51,56,60]:
		prop("fern",k,23.6+sin(k))
	prop("tree_stump",60,26,1,1)
	prop("log",62,25,1,1.3)
	for x in [41,51,59,66,71]:
		prop("lamp_post",x,88,1,0.5)
	for x in [52.5,68]: prop("bench",x,89,1,2)
	prop("notice_board",49.3,89,1,1.6)
	prop("signpost",58.5,84,1,0.6)
	prop("mill",86,17,1,3)
	prop("mill_sails",86,12.1).z_index=1
	reserve(81,8,11,13)
	for x in [71,74,78,82,91,95]:
		for y in [15,18,21]:
			if not used.has(Vector2i(x,y)):
				var fx=x+rng.randf_range(-1.1,1.1)
				var fy=y+rng.randf_range(-0.7,0.7)
				prop("sunflower",fx,minf(fy,Hill.bounds(floori(fx)).y-0.65))
	for x in [17.6,23.4,52.6,59.4]:
		tree("willow",x,north[roundi(x)]-0.6)
	prop("boat",23.6,44,1,2.3)
	for x in [53.5,58.5]:
		for y in [39.5,46.9]:prop("lamp_post",x,y,1,0.45)
	tree("oak",51,56,2.0)
	prop("bench",49,58,1,2)
	prop("flowers_daisy",52,56.5)
	prop("bush_flowers",49.2,56.3)
	prop("fountain",62,56,1,2.45)
	for x in [49,50,51,52,53]:
		prop("flowers_daisy",x,56.8+0.3*sin(x))
	for x in [46,50,54,58,62,66]:
		prop("lamp_post",x,51,1,0.48)
		if x!=66: prop("bunting",x+2,49.28).z_index=1
	for x in [41,46,68,72]:
		prop("bush_flowers",x,53)
		prop("bush_round",x+1,53.4)
	for x in [37,40,69,72]:
		tree("oak",x,50)
	for x in [46,66]:
		prop("planter",x,61,1,1.35)
		prop("flowers_lavender",x,61)
	for x in [52,61]:
		for y in [66,70,74,80,84]:
			if not paths.has(Vector2i(x,y)) and not (x==52 and y==74): tree("apple",x,y)
	for x in range(37,78,3):
		if x<43 or x>60: tree("apple",x,85.1)
	for x in [54,58]:
		for y in [49,68,82]:prop("flowers_tulip",x,y)

	prop("notice_board",60,62,1,2)
	for x in [47,65]:
		for y in [57,62]:
			prop("lamp_post",x,y,1,0.5)
			prop("flower_pot",x+0.7,y+0.2)
		prop("bench",x+2 if x<56 else x-2,63,1,2)
	for x in [44,68]:
		tree("apple",x,56,1.25)
		tree("apple",x,64,1.25)
	for p in [["stall_red",70.5,56.5],["well",41,64],["cart",39,57],["barrel",74,58],["basket",70,58],["crate",32,72],["log_pile",84,74],["chopping_block",84,76],["crate",87,76],["picnic_table",43,75.5],["signpost",59,68],["signpost",54,33],["sign",35,77],["cat_sleep",43,60]]:
		prop(p[0],p[1],p[2],1,1.2)
	gardens()
	for p in walls: block(p.x+0.5,p.y+0.6,1,0.82)

func wilderness():
	var noise = FastNoiseLite.new()
	reserve(39,48,35,19)
	reserve(50,65,13,22)
	reserve(70,51,12,8)
	reserve(81,71,15,7)
	reserve(70,12,25,10)
	reserve(17,36,9,6)
	reserve(17,62,16,15)
	reserve(18,50,13,10)
	reserve(26,10,8,15)
	noise.seed=371
	noise.frequency=0.067
	for x in range(2,W-2):
		if abs(x-56)>5 and abs(x-21)>4:
			if x%3==0:prop("flowers_daisy",x,north[x]-0.7)
			if x%4==0:prop("reeds",x,south[x]-0.15)
			if x%7==0:prop("water_lily",x,north[x]+2)
			if x%5==0:prop("flowers_daisy",x,south[x]+1.4)
	for y in range(H):
		for x in range(W):
			var p=Vector2i(x,y)
			if used.has(p) or y in [92,93,94,95]: continue
			var outside_hill=not Rect2i(66,8,35,16).has_point(p) and not Rect2i(83,24,6,9).has_point(p) and not Rect2i(71,64,8,6).has_point(p)
			var border=x<8 or x>103 or y<8 or y>95
			var density=noise.get_noise_2d(x,y)
			var r=rng.randf()
			if (border or density>0.2) and r<(0.39 if border else 0.15):
				var kind=["pine","pine","oak","birch","pine_small"] if y<35 or border else ["oak","birch","apple","oak"]
				var species=kind[rng.randi()%kind.size()]
				var size=rng.randf_range(0.9,1.18)
				if outside_hill:
					tree(species,x+0.5,y+0.7,size)
				else:
					# Keep the seeded scatter in the rest of the village unchanged.
					for skip in 3: rng.randf()
				reserve(x-1,y,3,2)
			elif r<0.045:
				var keys=["bush_round","bush_flowers","bush_berries","bush_evergreen","rock_small","fern"]
				var shrub=keys[rng.randi()%keys.size()]
				if outside_hill: prop(shrub,x+0.5,y+0.7)
			elif r>0.89 and (density<0.1 or border):
				var flowers=["flowers_tulip","flowers_blue","flowers_daisy","flowers_lavender","mushrooms"]
				var flower=flowers[(x/6+y/5+rng.randi_range(0,1))%5]
				if outside_hill: prop(flower,x+0.4,y+0.6)
	for k in 32:
		var petal=prop("petal",rng.randf_range(44,68),rng.randf_range(50,66))
		petal.set_meta("fall",petal.position)
		petal.z_index=3
	for k in 60:
		var s=prop("butterfly_blue" if k%2 else "butterfly_yellow",rng.randf_range(10,100),rng.randf_range(12,87))
		s.set_meta("drift",s.position)
		s.z_index=2

func _initialize():
	rng.seed=738
	put(world,shapes,"Obstacles")
	world.name="Chunjian"
	make_tiles()
	terrain()
	put(world,objects,"Village")
	village()
	windmill_hill()
	wilderness()

	world.move_child(objects,-1)
	objects.y_sort_enabled=true
	for n in objects.get_children():
		n.owner=world
		for c in n.get_children():c.owner=world
	world.set_script(load("res://walk.gd"))
	var packed=PackedScene.new()
	var packed_result=packed.pack(world)
	assert(packed_result==OK)
	var path="res://village.tscn"
	var uid=ResourceLoader.get_resource_uid(path)
	var result=ResourceSaver.save(packed,path)
	if result==OK and uid!=ResourceUID.INVALID_ID: ResourceSaver.set_uid(path,uid)
	print("Scene saved: ",result)
	world.free()
	quit(result)
