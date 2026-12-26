# Regenerate only the interiors. Units are pixels from the middle of the back wall.
extends SceneTree

const TILE = preload("res://art/house.png")
var sizes = JSON.parse_string(FileAccess.get_file_as_string("res://art/sizes.json"))
var room: Node2D
var furniture: Node2D
var collision: StaticBody2D
var floor_layer: Node2D
var tiles:=TileSet.new()
var rng:=RandomNumberGenerator.new()
var half:int

func add(parent:Node,n:Node,label:String):
	n.name=label
	parent.add_child(n,true)
	n.owner=room
	return n

func rect(node, x,y,w,h,c):
	var poly=Polygon2D.new()
	poly.polygon=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	poly.color=Color(c)
	return add(node,poly,"Trim")

func block(x,y,w,h):
	var box=CollisionShape2D.new()
	box.position=Vector2(x,y)
	box.shape=RectangleShape2D.new()
	box.shape.size=Vector2(w,h)
	add(collision,box,"Block")

func sprite(parent,key,x,y):
	var n=Sprite2D.new()
	var src=sizes.get(key)
	n.texture=load(("res://art/" if src else "res://pixels/")+key+".png")
	n.centered=false
	n.offset=-Vector2(src[0],src[1]) if src else Vector2(-n.texture.get_width()/2,-n.texture.get_height())
	if src:
		n.hframes=int(src[2])
		if src[3]>0:n.set_meta("fps",src[3])
	n.position=Vector2(x,y)
	return add(parent,n,key)

func item(key,x,y,w=0,depth=11):
	var n=sprite(furniture,key,x,y)
	if w>0:
		block(x,y-depth/2.0,w,depth)
		var shadow=Sprite2D.new()
		shadow.texture=preload("res://art/shadow_large.png")
		shadow.scale=Vector2(w/17.0,1.1)
		shadow.modulate.a=0.31
		shadow.position=Vector2(x+1,y-1)
		add(floor_layer,shadow,"Shadow")
	return n

func point(n,label,text):
	n.set_meta("title",label)
	n.set_meta("description",text)
	return n

func top(base,key,x=0,y=-14):
	return sprite(base,key,x,y)

func rug(x,y,w,h,color):
	rect(floor_layer,x-w/2,y-h/2,w,h,"653e3b")
	rect(floor_layer,x-w/2+1,y-h/2+1,w-2,h-2,color)
	for s in [-1,1]:
		rect(floor_layer,x-w/2+3,y+s*(h/2-4),w-6,1,"eac186")
		rect(floor_layer,x+s*(w/2-4),y-h/2+3,1,h-6,"eac186")
	for dx in range(8,w-6,12):
		for dy in range(8,h-6,10):
			rect(floor_layer,x-w/2+dx,y-h/2+dy,2,2,"ffe09b88")

func window(x):
	var n=sprite(floor_layer,"window_inside",x,-4)
	n.set_meta("window",true)

func init_room(key,title,width,wall,floor_index,accent,check_from=999):
	room=Node2D.new()
	room.name=key
	room.set_meta("title",title)
	room.set_meta("accent",Color(accent))
	half=width*8
	rng.seed=key.hash()
	floor_layer=add(room,Node2D.new(),"Floor")
	furniture=add(room,Node2D.new(),"Furniture")
	furniture.y_sort_enabled=true
	collision=add(room,StaticBody2D.new(),"Collision")
	rect(floor_layer,-200,-90,400,290,"241b27")
	rect(floor_layer,-half-12,-41,width*16+24,166,"130f1a")
	rect(floor_layer,-half-8,-39,width*16+16,159,"472535")
	rect(floor_layer,-half-7,-38,width*16+14,156,"965336")
	rect(floor_layer,-half-5,-36,width*16+10,152,"d58f56")
	rect(floor_layer,-half-3,-34,width*16+6,148,"462431")
	var layer=add(floor_layer,TileMapLayer.new(),"Tiles")
	layer.tile_set=tiles
	for x in range(-width/2,width/2):
		var variant=0 if x==-width/2 else 3 if x==width/2-1 else 2 if x%4==0 else 1
		for y in range(-2,7):
			var tile=wall+variant+(y+2)*16
			if y>=0:
				tile=floor_index+rng.randi_range(0,3) if floor_index!=9 else 9
				if x*16>=check_from:tile=9
			layer.set_cell(Vector2i(x,y),0,Vector2i(tile%16,tile/16))
	for x in range(-half,half,16):
		rect(floor_layer,x,-38,15,2,"e6a958")
		rect(floor_layer,x,115,15,2,"e6a958")
	rect(floor_layer,-half,0,half*2,4,"451b342b")
	for side in [-1,1]:
		var edge=-half if side<0 else half-4
		rect(floor_layer,edge,0,4,112,"44122229")
		block(side*(half+4),44,8,170)
	block(0,-4,half*2,8)
	block(0,118,half*2,10)
	rug(0,105,38,14,accent)
	rect(floor_layer,-19,112,38,12,"462431")
	for i in 3:
		rect(floor_layer,-17,112+i*4,34,3,"d8995e")
	for j in 3:rect(floor_layer,-5+j*2,114+j*2,10-j*4,2,"fff2b4")

func save():
	var packed=PackedScene.new()
	var result=packed.pack(room)
	assert(result==OK)
	var path="res://rooms/"+room.name+".tscn"
	var uid=ResourceLoader.get_resource_uid(path) if FileAccess.file_exists(path) else -1
	result=ResourceSaver.save(packed,path)
	assert(result==OK)
	if uid!=-1: ResourceSaver.set_uid(path,uid)
	print("Saved ",path)
	room.free()

func cottage():
	init_room("PlayerHome","外婆的小屋",16,16,1,"355d85")
	window(-61)
	window(76)
	sprite(floor_layer,"picture_farm",-105,-8)
	sprite(floor_layer,"wall_shelf",42,-11)
	rug(-8,54,84,48,"993d47")
	item("bed_blue",-105,47,25,38)
	item("lamp_table_lit",-81,33,13)
	item("bookshelf",-31,11,28,13)
	item("fireplace",8,13,44,15)
	item("wardrobe",108,14,28,15)
	var phone=point(item("chest_of_drawers",68,31,24,14),"旧电话","旁边贴着我在城里的号码。前三位描了好几遍。\n上次说好晚一点打回去。后来打了吗？")
	top(phone,"Phone",0,-22)
	var album=point(item("table_round",-9,62,28,17),"外婆的相册","封面里夹着半张旧照片。\n只露出一只装满草莓的竹篮。")
	top(album,"Album",0,-13)
	item("armchair",-41,61,21,15)
	item("stool",20,62,13)
	point(item("Case",-96,87,24,14),"行李箱","衣服只带了一个季节的。\n旁边却放着一床刚晒过的厚被子。")
	item("storage_chest",-70,87,20)
	item("plant",-116,105,17)
	item("plant",112,102,17)
	item("cat_sleep",78,91)
	sprite(floor_layer,"rug_green",78,83)
	save()

func spring():
	init_room("SpringHome","春梅家",16,16,1,"ae4042",48)
	window(-82)
	window(61)
	sprite(floor_layer,"pan_rack",101,-7)
	sprite(floor_layer,"picture_cow",-41,-7)
	item("bed_red",-107,46,25,38)
	item("lamp_table_lit",-83,33,13)
	item("dresser",-12,15,30)
	item("clock",14,15,13)
	item("kitchen_sink",56,23,27)
	item("stove",84,22,24)
	item("kitchen_counter",111,22,33)
	rug(-18,60,79,49,"67814a")
	var t=point(item("table",-16,70,39,18),"早餐","两副碗筷，一只倒扣的盘子。\n妈妈还是习惯多做一份。")
	top(t,"basket_eggs",-8,-14)
	top(t,"item_milk",10,-14)
	item("chair",-47,68,11)
	item("chair_back",16,68,11)
	var berries=point(item("kitchen_counter",96,71,36,15),"一篮草莓","最红的那颗被单独挑了出来，搁在一边。")
	top(berries,"Berries",0,-18)
	item("plant",-110,97,17)
	item("watering_can",-86,96,14)
	item("crate_cabbages",110,100,19)
	item("crate_carrots",89,100,19)
	save()

func bakery():
	init_room("Bakery","阿禾的面包店",18,16,1,"b23e38",48)
	window(-66)
	window(13)
	sprite(floor_layer,"picture_cow",-11,-9)
	sprite(floor_layer,"pan_rack",107,-12)
	item("dresser",-103,13,30)
	item("clock",-32,13,12)
	item("Oven",69,17,46,17)
	item("kitchen_counter",112,22,34,14)
	item("sack_grain",129,41,16)
	var bill=point(item("kitchen_counter",-16,55,35,16),"收银台","抽屉没关严。两张叠在一起的纸票露出一角。")
	top(bill,"Tickets",0,-21)
	for x in [26,74]:
		var tray=item("Pastry",x,55,47,17)
		if x==26:point(tray,"远方来客","标价牌下多写了一行小字。\n「挑个最像面包的。」")
	item("plant",-128,38,17)
	for y in [32,84]:
		var t=item("table_round",-93,y,29,18)
		top(t,"item_bread",0,-15)
		item("chair",-117,y,11)
		item("chair_back",-69,y,11)
	item("barrel",127,100,17)
	item("basket",104,103,16)
	item("flower_pot",-40,102,12)
	item("flower_pot",40,102,12)
	save()

func kitchen():
	init_room("Kitchen","公共厨房",18,80,1,"964036",80)
	window(-92)
	window(57)
	sprite(floor_layer,"wall_shelf",-54,-9)
	var photo=sprite(floor_layer,"OldPhoto",0,-6)
	point(photo,"七年前的春见祭","老树下的桌子一直排到照片尽头。\n最远的那几个人，小得像一粒米。")
	item("kitchen_counter",-123,19,35)
	item("kitchen_sink",-90,19,27)
	item("dresser",-55,14,31)
	var spare=point(item("kitchen_counter",73,21,35),"给路人的饭","盖着一菜一饭。木牌上写着：\n「不必敲门，碗放水池里就好。」")
	top(spare,"Bowls",0,-15)
	item("stove",104,20,24)
	item("barrel",130,21,18)
	item("crate_cabbages",126,55,19)
	item("basket_eggs",106,54,17)
	rug(-10,60,142,52,"754044")
	for x in [-50,-10,30]:
		var table=item("table",x,68,40,19)
		top(table,"Bowls" if x==-10 else "item_bread" if x<0 else "basket_eggs",0,-15)
		if x==-10:point(table,"七个人的饭桌","数了一遍。三把在这边，三把在对面，\n还有一把挤在桌子头上。")
		item("chair",x,45,11)
		item("chair_back",x,86,11)
	item("chair",-83,67,11)
	item("plant",-126,104,18)
	item("plant",124,106,18)
	save()

func clinic():
	init_room("Clinic","许知秋的诊所",16,48,5,"366f71")
	window(-42)
	window(78)
	sprite(floor_layer,"Medicines",11,-3)
	item("bed_blue",-106,46,25,38)
	point(item("bed_blue",-76,46,25,38),"陪护床","两张床，一样厚的褥子，一样软的枕头。\n床头贴着：陪你来的人也要睡个好觉。")
	item("Screen",-43,47,30,6)
	item("bookshelf",109,14,28)
	item("kitchen_sink",59,20,26)
	item("chest_of_drawers",11,23,23)
	var t=point(item("table",27,65,39,18),"速写本","陈伯在打瞌睡，春梅在洗菜。\n翻到最后一页，也没看见画画的人。")
	top(t,"Sketch",0,-14)
	item("chair",28,42,12)
	item("stool",-4,65,13)
	for y in [70,99]:item("bench",-92,y,33)
	item("plant",112,97,17)
	item("clock",-15,12,13)
	point(item("armchair",80,84,21,15),"一把椅子","扶手边有一个杯底留下的圆印。")
	save()

func workshop():
	init_room("Carpenter","老周的木工作坊",18,112,1,"84503b")
	window(-84)
	window(47)
	sprite(floor_layer,"Tools",106,-3)
	item("ladder",-128,21,14)
	item("bookshelf",-38,13,29)
	item("fireplace",0,13,45)
	item("storage_chest",105,22,21)
	item("bed_red",-115,80,25,38)
	item("chair_back",-84,81,11)
	rug(-98,88,65,22,"365b77")
	var t=point(item("table",3,67,39,17),"航海图","河道用铅笔描过很多遍。\n一条线出了村，一直往海边去。")
	top(t,"RiverMap",0,-14)
	item("stool",-29,67,13)
	var model=point(item("table",89,69,40,17),"木船模型","小船的帆用红布和白布拼在一起。\n船底刻着两个小字，满满。")
	top(model,"ToyBoat",0,-13)
	item("stool",119,68,13)
	item("log_pile",112,99,32)
	item("chopping_block",75,100,16)
	item("sack",-130,103,16)
	save()

func orchard():
	init_room("OrchardHouse","陈伯的果园小屋",16,80,1,"5b7638")
	window(-62)
	window(54)
	sprite(floor_layer,"picture_farm",4,-7)
	item("bed_red",-105,47,25,38)
	item("wardrobe",-27,16,28)
	item("lamp_table_lit",-79,29,13)
	item("stove",103,20,24)
	item("kitchen_counter",71,21,34)
	rug(-7,56,88,51,"657e47")
	var t=point(item("table_round",-7,64,29,16),"两把椅子","一把的坐垫磨得发亮。\n另一把也擦得很干净。")
	top(t,"item_apple",0,-13)
	item("chair",-33,65,11)
	item("chair_back",19,65,11)
	for x in [80,104]:
		item("crate_apples",x,58,19)
		item("crate",x,80,19)
	point(item("seedling_tray",-85,93,12),"育苗盘","六张褪色的木牌旁，躺着一张崭新的。\n上面只写了一个「七」。")
	item("watering_can",-108,96,14)
	item("plant",115,104,16)
	save()

func school():
	init_room("School","停办的小学",18,80,1,"76604b")
	window(-78)
	window(78)
	sprite(floor_layer,"Chalkboard",0,-2)
	item("bookshelf",-124,15,28)
	item("bookshelf",124,15,28)
	point(item("SchoolDesk",0,20,40),"讲台","放学前的最后一道题还留在黑板上。\n「今天，有谁因为你而过得好了一点？」")
	for x in [-96,-35,35,96]:
		for y in [53,87]:
			if x==96 and y==87:continue
			var n=item("SchoolDesk",x,y,40,13)
			if x==-35 and y==53:point(n,"旧课桌","桌角刻着两个名字。\n其中一个，像是我小时候的字。")
			item("chair_back",x,y+12,11)
	item("storage_chest",106,99,21)
	item("leaf_pile",78,97)
	item("leaf_pile",-133,69)
	save()

func station():
	init_room("Station","春见村候车室",18,48,5,"2b7075")
	window(-76)
	window(83)
	sprite(floor_layer,"Timetable",-22,-5)
	item("clock",5,17,12)
	item("plant",-124,25,18)
	item("plant",125,25,18)
	var t=point(item("kitchen_counter",-26,29,36,15),"时刻表","早上八点，下午五点。末班车会折返一次。\n「没赶上车的旅客，请在灯下等我们。」")
	top(t,"Tickets",0,-17)
	item("kitchen_counter",-62,29,36,15)
	for x in [-93,-56,56,93]:
		for y in [58,88]:item("bench",x,y,33)
	point(item("Case",64,27,24,13),"失物招领","箱子上系着一块硬纸板。\n背面写着「请等我回来」。")
	item("storage_chest",98,27,21)
	item("barrel",128,103,17)
	save()

func _initialize():
	var atlas=TileSetAtlasSource.new()
	atlas.texture=TILE
	atlas.texture_region_size=Vector2i(16,16)
	tiles.add_source(atlas,0)
	for i in 144:atlas.create_tile(Vector2i(i%16,i/16))
	cottage()
	spring()
	bakery()
	kitchen()
	clinic()
	workshop()
	orchard()
	school()
	station()
	quit()
