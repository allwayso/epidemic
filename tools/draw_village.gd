# Godot pixel originals. By default write drafts, never overwrite hand-painted assets.
extends SceneTree

const INK = "342339"
const DARK = "57303a"
const WOOD = "99533c"
const LIGHT = "db9054"
const CREAM = "ffe4a0"
const WHITE = "fff6d8"
const GLASS = "427695"
const PALE = "9be1de"
const ROOFS = {
	"rose":["592642","983449","c74848","e66145","ff9364"],
	"marine":["272646","36477c","4165a1","5387be","88b9df"],
	"reed":["61363b","a25b33","d78a32","f2ac44","ffda75"],
	"mint":["183545","23565e","327d7a","4ea797","88ceb0"],
	"oak":["49283a","733a39","985037","bb693d","f69a54"],
	"old":["393045","604250","865757","aa6f58","da9966"]
}
var pic:Image
var rng=RandomNumberGenerator.new()
var out_dir="user://drafts/"
var xmid:int
var roof:Array

func start(w,h):
	pic=Image.create(w,h,false,Image.FORMAT_RGBA8)
	xmid=w/2

func save(key):
	var error=pic.save_png(out_dir+key+".png")
	if error!=OK:
		push_error(key)
		quit(1)

func box(x,y,w,h,c):
	pic.fill_rect(Rect2i(x,y,w,h),Color(c))

func panel(x,y,w,h,c,b=INK):
	box(x,y,w,h,b)
	box(x+1,y+1,w-2,h-2,c)

func line(x,y,x2,y2,c):
	var n=maxi(absi(x2-x),absi(y2-y))
	for i in n+1:
		var p=Vector2(x,y).lerp(Vector2(x2,y2),float(i)/maxi(n,1)).round()
		box(p.x,p.y,1,1,c)

func disk(x,y,r,c):
	for dy in range(-r,r+1):
		var dx=floori(sqrt(r*r+r*0.3-dy*dy))
		box(x-dx,y+dy,2*dx+1,1,c)

func window(x,y,w,h,shutters=false):
	if shutters:
		for pos in [x-w/2-5,x+w/2]:
			panel(pos,y+1,5,h-2,roof[2])
			for i in range(3,h-2,4):box(pos+1,y+i,3,1,roof[4])
	panel(x-w/2,y,w,h,WOOD)
	panel(x-w/2+2,y+2,w-4,h-4,GLASS)
	box(x-w/2+3,y+5,w-6,h-8,"63b4c1")
	for dx in [-3,2]:
		line(x+dx-2,y+h-5,x+dx+2,y+h-10,PALE)
	box(x-1,y+2,2,h-4,CREAM)
	box(x-w/2+2,y+h/2,w-4,1,CREAM)
	panel(x-w/2-1,y+h-1,w+2,3,LIGHT)

func entrance(x,w,c):
	panel(x-w/2-2,65,w+4,36,DARK)
	panel(x-w/2,67,w,33,c)
	for u in range(2,w-1,4):box(x-w/2+u,68,1,31,"4c2d414a")
	panel(x-w/2+3,70,w-6,11,GLASS)
	box(x-w/2+4,74,w-8,5,PALE)
	box(x,71,1,9,WOOD)
	if w>20:box(x-1,68,2,32,DARK)
	panel(x+w/2-6,86,4,4,"ffcc4e")
	panel(x-w/2-3,99,w+6,4,"c39171")
	box(x-w/2-1,100,w+2,1,CREAM)

func canopy(cx,y,w,c):
	for v in 12:
		var half=w/2+v/3
		box(cx-half-1,y+v,half*2+2,1,INK)
		for dx in range(-half,half):
			var stripe=floori((float(dx)/half+1)*6.5)
			box(cx+dx,y+v,1,1,(c if stripe%2==0 else WHITE) if v<9 else (DARK if stripe%2==0 else LIGHT))
	for i in 13:
		var x=cx-w/2-3+roundi(i*(w+6.0)/13)
		var sw=roundi((w+6.0)/13)
		panel(x,y+10,sw+1,5,c if i%2==0 else CREAM)

func clock_face(x,y):
	disk(x,y,10,INK)
	disk(x,y,9,LIGHT)
	disk(x,y,8,WHITE)
	for v in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		box(x+v.x*7,y+v.y*7,1,1,WOOD)
	line(x,y,x,y-6,INK)
	line(x,y,x-4,y+2,INK)
	disk(x,y,1,DARK)

func gable(x,y,r,fill):
	for i in range(r+1):
		box(x-i-2,y+i,i*2+5,1,INK)
		box(x-i,y+i,i*2+1,1,roof[2])
		if i>5:box(x-i+5,y+i,2*i-9,1,fill)
		for side in [-1,1]:
			box(x+side*i,y+i,1,2,roof[4])
			box(x+side*(i-4),y+i,1,2,DARK)
			if i>6:box(x+side*(i-6),y+i,1,1,LIGHT)
	box(x-r-2,y+r+1,r*2+5,3,DARK)
	box(x-r,y+r+1,r*2,1,LIGHT)
	for i in range(-r+10,r-8,9):
		box(x+i,y+absi(i)+7,2,r-absi(i)-6,WOOD)

func ivy(x,y,count):
	for i in count:
		x+=rng.randi_range(-2,2)
		var yy=y+i*2
		disk(x,yy,2,"2d553b")
		disk(x-1,yy-1,1,"639e41")
		box(x-2,yy-2,2,1,"aacc52")
		if i%5==1:box(x+1,yy-1,2,2,"fff4ae")

func building(key,w,style,wall,door,top,chimney):
	start(w+12,104)
	roof=ROOFS[style]
	var x=xmid
	# Stone footing, wall boards, half-timbering, recessed windows.
	panel(6,58,w,44,wall)
	for row in range(65,96,5):
		box(7,row,w-2,1,"62303828")
	for i in range(7,w+5,9):
		panel(i,96,9,6,"937178")
		box(i+1,97,7,1,"d3af8c")
	for pos in [7,12,w-3,w+1,x-16,x+13]:
		box(pos,60,3,36,DARK)
		box(pos+1,61,1,34,LIGHT)
	box(6,59,w,10,"40213e5c")
	for side in [-1,1]:
		var pos=x+side*32
		window(pos,71,20,19,key not in ["School","Bakery","Carpenter"])
		if w>140:window(x+side*62,70,21,21)
		if key=="Kitchen":window(x+side*53,72,15,18)
	entrance(x,26 if key in ["School","Kitchen","Station","Carpenter"] else 17,door)
	# Staggered clay tiles. The right edge of each tile receives a darker seam.
	for y in range(top,61):
		var inset=(60-y)/5 if key in ["OrchardHouse","Kitchen","Clinic","Station"] else 0
		var a=1+inset
		var b=w+10-inset
		box(a,y,b-a,1,roof[0])
		var row=(y-top)/5
		var v=(y-top)%5
		for dx in range(a+2,b-2):
			var u=(dx+row%2*4)%8
			var value=2 if u<6 else 1
			if v==0:value=1
			if v==1:value=4 if u<5 else 2
			if v==2 or u==0:value=3
			if rng.randf()<0.05:value=clampi(value+1,1,4)
			box(dx,y,1,1,roof[value])
	panel(x-w/2-5,59,w+10,6,roof[0])
	box(3,60,w+6,1,roof[4])
	panel(x-w/2-3+(60-top)/5,top-2,w+6-2*((60-top)/5),5,roof[3])
	for i in range(12,w,9):box(i,62,3,4,DARK)
	if chimney:
		var cx=x+chimney
		panel(cx-5,top-10,11,23,DARK)
		for row in 5:
			for col in 2:box(cx-4+col*5,top-8+row*4,4,3,"b56148" if row%2 else "ce8151")
		panel(cx-7,top-12,15,5,"946254")
		box(cx-6,top-11,13,1,CREAM)
	match key:
		"PlayerHome","SpringHome":
			var cx=x if key=="SpringHome" else x-15
			gable(cx,29,32,wall)
			window(cx,45,15,14)
			if key=="PlayerHome":
				ivy(12,63,16)
				ivy(w-1,61,8)
				for dx in [13,30,62,77]:box(dx,top+8+dx%13,6,2,roof[1])
			else:
				for xx in [x-34,x+34]:
					panel(xx-12,89,25,6,WOOD)
					for i in 11:
						disk(xx-10+i*2,89,2,"447639")
						disk(xx-10+i*2,87+i%2,1,"ff8297" if i%2 else WHITE)
		"Bakery":
			canopy(x,55,w-5,"c6423a")
			panel(x-23,29,47,22,DARK)
			panel(x-21,31,43,18,"fff1b6",LIGHT)
			for j in range(-10,11):
				var v=40+roundi(0.035*j*j)
				disk(x+j,v,4,WOOD)
				disk(x+j,v-1,3,"e39230")
			for i in [-7,-2,3,8]:line(x+i,37,x+i-2,40,WHITE)
		"Clinic":
			gable(x,27,34,WHITE)
			disk(x,49,11,"286464")
			disk(x,49,10,WHITE)
			box(x-2,42,5,15,"318c73")
			box(x-7,47,15,5,"318c73")
			canopy(x,60,36,"378877")
		"Carpenter":
			panel(x-20,64,41,37,WOOD)
			for i in range(-17,19,5):box(x+i,66,2,33,LIGHT)
			for side in [-1,1]:
				line(x+side*18,68,x,97,INK)
				line(x+side*17,68,x,97,DARK)
			box(x-1,65,2,35,DARK)
			panel(x-15,36,31,22,DARK)
			for side in [-1,1]:
				line(x+side*7,40,x-side*7,54,CREAM)
				panel(x+side*7-4,39,9,5,"b5cbd1")
		"OrchardHouse":
			gable(x+12,36,25,wall)
			disk(x+12,52,6,DARK)
			disk(x+12,52,4,PALE)
			ivy(15,63,16)
			ivy(w,63,13)
		"School":
			panel(x-13,16,27,42,"e3bc84")
			panel(x-10,20,21,15,INK)
			disk(x,27,5,LIGHT)
			box(x-6,30,13,2,CREAM)
			gable(x,3,16,DARK)
			gable(x,32,30,"ccb384")
			clock_face(x,51)
			for xx in [x-62,x+32]:
				for dy in [0,7]:
					for k in 4:line(xx-11,74+dy+k,xx+11,70+dy+k,WOOD if k else DARK)
			for xx in [16,23,w-3,w-9]:ivy(xx,62,rng.randi_range(9,17))
		"Kitchen":
			canopy(x,55,w-6,"c17734")
			panel(x-18,28,37,23,DARK)
			box(x-9,38,19,8,CREAM)
			box(x-12,38,25,2,WHITE)
			for j in [-5,0,5]:line(x+j,36,x+j+2,31,WHITE)
		"Station":
			gable(x,25,36,wall)
			clock_face(x,48)
			panel(0,60,w+12,7,"184652")
			box(1,61,w+10,2,"78b6a0")
			for xx in [4,25,w-14,w+7]:
				panel(xx-2,65,5,38,"327477")
				line(xx,74,xx+(-8 if xx>x else 8),66,DARK)
	save(key)

func _initialize():
	if "--write" in OS.get_cmdline_user_args():out_dir="res://pixels/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	rng.seed=210
	building("PlayerHome",112,"marine","edc18b","508888",27,-39)
	building("SpringHome",112,"rose","ffe6b3","5c8b50",21,37)
	building("Bakery",112,"reed","efa765","994439",24,34)
	building("Clinic",112,"mint","fff4db","3c9182",28,-35)
	building("Carpenter",112,"oak","cc8252","994439",30,0)
	building("OrchardHouse",112,"reed","c0874f","784b39",32,-34)
	building("School",176,"old","c2ac89","66515a",31,0)
	building("Kitchen",144,"rose","f5cb86","57878b",25,44)
	building("Station",144,"marine","ead4ac","38626a",29,0)
	props()
	quit()

func props():
	for lit in [false,true]:
		start(12,18)
		panel(4,0,4,5,DARK)
		panel(0,3,12,3,"915039")
		panel(1,6,10,9,"ffd358" if lit else "6c6966")
		box(3,7,4,6,"fffac6" if lit else "c7c29a")
		box(8,6,1,9,DARK)
		panel(0,14,12,3,LIGHT)
		save("LightOn" if lit else "LightOff")
	start(74,37)
	for x in [12,57]:
		panel(x,25,5,12,WOOD)
		panel(x-4,34,13,3,LIGHT)
	for i in 4:
		line(1,8+i,15,28+i,WOOD)
		line(15,28+i,57,28+i,WOOD)
		line(57,28+i,72,4+i,WOOD)
	for x in range(12,64,9):
		panel(x,6+absi(x-34)/5,4,18,WOOD)
		box(x+1,7+absi(x-34)/5,1,13,CREAM)
	for i in 7:
		var c=[INK,LIGHT,WOOD,LIGHT,WOOD,DARK,INK][i]
		line(0,5+i,16,17+i,c)
		box(16,17+i,42,1,c)
		line(57,17+i,73,1+i,c)
	save("BoatFrame")
	start(73,36)
	for x in [2,34,67]:panel(x,9,4,27,"764733")
	for j in range(1,9):box(0,j,73,1,"497e76" if j%3 else "82af9a")
	panel(0,9,73,4,"25454a")
	for x in range(5,67,10):box(x,10,4,1,CREAM)
	save("Shelter")
	start(88,38)
	for x in [5,63]:
		panel(x,30,20,5,INK)
		for dx in [3,15]:
			disk(x+dx,34,3,INK)
			disk(x+dx,34,1,"938898")
	panel(1,3,86,28,"285960")
	panel(3,0,82,6,"5c7e81")
	box(6,1,76,1,"a5bbb0")
	box(2,7,84,14,"ffda89")
	box(2,22,84,2,"e47940")
	for x in range(8,81,12):
		panel(x-4,9,9,10,"366077")
		box(x-3,12,7,6,"82c5ce")
		line(x-2,16,x+2,12,WHITE)
	for x in [17,65]:
		panel(x,7,10,23,"b35234")
		panel(x+1,9,8,10,PALE)
		box(x-1,30,12,1,"899198")
	box(0,23,3,3,"ffe397")
	box(85,23,3,3,"e55747")
	save("LocalTrain")
	start(32,19)
	for x in [3,26]:panel(x,9,4,10,WOOD)
	panel(0,4,32,10,WOOD)
	box(1,5,30,2,LIGHT)
	for x in [5,15,24]:
		disk(x,4,4,"994932")
		disk(x,3,3,"f2af46")
		line(x,1,x-1,4,CREAM)
	save("BreadBox")
	start(27,35)
	panel(12,11,4,24,DARK)
	panel(0,0,27,19,"285b54")
	box(2,2,23,1,CREAM)
	box(2,16,23,1,CREAM)
	panel(7,4,13,10,WHITE)
	box(9,6,9,3,GLASS)
	for x in [9,16]:box(x,11,2,2,LIGHT)
	line(9,14,7,16,CREAM)
	line(17,14,19,16,CREAM)
	save("RailSign")
