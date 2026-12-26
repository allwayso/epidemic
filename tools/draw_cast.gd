extends SceneTree

# Each 24 x 32 cell is grounded at (12,30). Front, rear and right per role.
const ROLES=["xiao","he","ma","xu","me","zhou","chen"]
const INK={
	"#":"37232c","k":"331f2d","@":"fffceb","e":"99401f",
	"s":"ffbb86","a":"e58763","d":"ac5344","p":"f7896f","f":"ffdbab",
	"w":"fff5dc","c":"e7d0bd","v":"9f8196",
	"b":"424668","B":"647aa0","j":"292943",
	"r":"de382d","R":"ff7851","u":"8f2132",
	"t":"37867f","T":"66b99d","g":"245160",
	"o":"a05334","O":"d88840","q":"603142",
	"Y":"fff087","y":"ffba27","z":"d57419"
}
const HAIR={
	"xiao":["41202a","6c3329","ae5636","ffab50"],
	"he":["662936","a34828","de7839","ffb756"],
	"ma":["402432","693b35","985046","e59569"],
	"xu":["261f38","3d3558","655780","af80a0"],
	"me":["241e33","3c3552","60567a","9396b6"],
	"zhou":["42222a","643331","a25231","f59b51"],
	"chen":["9c7780","b4a19a","e0c5a9","fefbb7"]
}
var glyphs={}
var ink={}
var sheet=Image.create(144,32*3*ROLES.size(),false,Image.FORMAT_RGBA8)
var sprite:Image
var role:String
var rear:bool
var side:bool
var blink:bool
var stride:int
var passing:int
var bob:int

func _initialize():
	for path in ["heads","clothes"]:
		var text=FileAccess.get_file_as_string("res://../art/"+path+".txt")
		var key=""
		for line in text.split("\n",false):
			line=line.strip_edges()
			if line.begins_with("["):
				key=line.trim_prefix("[").trim_suffix("]")
				if path=="clothes" and not key in ["bow","hat"]:key="coat_"+key
				glyphs[key]=[]
			elif line!="":
				glyphs[key].append(line)
	for row in ROLES.size()*3:
		side=row%3==2
		rear=row%3==1
		role=ROLES[row/3]
		palette()
		for frame in 6:
			sprite=Image.create(24,32,false,Image.FORMAT_RGBA8)
			blink=frame==1
			stride=[0,0,-1,0,1,0][frame]
			passing=[0,0,0,-1,0,1][frame]
			bob=1 if stride==0 else 0
			draw_sprite()
			sheet.blit_rect(sprite,Rect2i(0,0,24,32),Vector2i(frame*24,row*32))
	var result=sheet.save_png("res://cast/walk.png")
	# Large proof for reviewing one-pixel details without interpolation.
	var proof=Image.create(168,160,false,Image.FORMAT_RGBA8)
	proof.fill(Color("f8dfab"))
	for i in ROLES.size():
		for y in 5:
			var frame=[0,0,0,2,4][y]
			var row=3*i+mini(y,2)
			proof.blend_rect(sheet,Rect2i(frame*24,row*32,24,32),Vector2i(i*24,y*32))
	proof.resize(1008,960,Image.INTERPOLATE_NEAREST)
	proof.save_png("user://cast_proof.png")
	quit(result)

func palette():
	for sym in INK:ink[sym]=Color(INK[sym])
	for i in 4:ink["hHML"[i]]=Color(HAIR[role][i])
	match role:
		"ma":
			ink.t=Color("7eac42")
			ink.T=Color("c2dd72")
			ink.g=Color("32613f")
		"zhou":
			ink.f=Color("ffa861")
			ink.s=Color("e78a52")
			ink.a=Color("b75a3e")
			ink.d=Color("723636")
			ink.o=Color("77372d")
		"chen":
			ink.t=Color("45704e")
			ink.z=Color("bd7032")
			ink.y=Color("eaa346")
			ink.Y=Color("ffe08d")

func stamp(x:int,y:int,lines:Array,mirror=false):
	for j in lines.size():
		var line:String=lines[j]
		for i in line.length():
			var col=line[i]
			if col==".":continue
			var px=x+(line.length()-1-i if mirror else i)
			assert(px>=0 and px<24 and y+j>=0 and y+j<32)
			sprite.set_pixel(px,y+j,ink[col])

func draw_sprite():
	var child=role=="xiao"
	var broad=role=="zhou"
	var hip=24 if child else 22
	var neck=hip-(8 if broad else 5 if child else 6)+bob
	var suffix="_side" if side else "_up" if rear else ""
	var key=role+suffix
	var head=glyphs[key]
	var top=neck+2-head.size()
	if role=="chen":top+=2
	if side:
		side_legs(hip)
		if stride!=0:side_arm(neck,-stride)
	else:
		for sign_x in [-1,1]:
			leg(sign_x,hip)
			var reach=8 if broad else 6 if child else 7
			arm(10+reach if sign_x>0 else 11-reach,neck+1,sign_x>0,sign_x)
	var coat=glyphs["coat_"+key]
	stamp(12-coat[1].length()/2,neck,coat)
	if not side and not rear and stride:
		var near_x=15 if stride==1 else 5
		stamp(near_x,neck+3,[".##.","#sa#","#ad#",".##."])
	if role=="me":
		stamp(6 if side else 5 if rear else 14,hip-2+bob,[".###.","#OOo#","#oyq#","#oooq",".###."])
	if side:
		side_arm(neck,stride)
		if role=="xu":
			stamp(4,neck,["#hHHhh#","#hHHhH#","#HHhhh#","#hHhh#.","#hHhh#.",".#hh#..","..##..."])
	elif role=="xu":
		stamp(4,neck,["#hHh","#hHh","#hHh","#hh#","#hh#",".h#.",".#.."])
		stamp(16,neck,["hHh#","hHh#","hHh#","#hh#","#hh#",".#h.","..#."])
	stamp(4,top,head)
	if role=="xiao" and side:
		stamp(4,top+8,[".##.##.","#RR#RR#",".#rru#.","#HH#u#.",".#MH#.."])
		stamp(3-stride,top+12,[".#MH#",".#Hh#","#Hh#.",".#Hh#","#rr#.","#Hh#.",".##.."])
	elif role=="xiao":
		for sign_x in [-1,1]:
			var x=2 if sign_x<0 else 18
			var offset=stride*sign_x
			stamp(x,top+9,[".##.","#RR#","#ru#","##h#","#MH#",".#h#"],sign_x>0)
			stamp(x+stride,top+14+offset,[".Hh#","#Hh#",".#H#","#rr#",".#h#",".##."] if sign_x<0 else [".Hh#","#rr#",".#h#",".##."],sign_x>0)
	if role=="he":stamp(1 if not rear else 16,top+4,glyphs.bow,rear)
	if role=="chen":
		stamp(0,top-3,glyphs.hat,rear)
	if blink and not rear:close_eyes(top,head)

func leg(sign_x:int,hip:int):
	var left=sign_x<0
	var x=8 if left else 12
	var lift=2*maxi(0,sign_x*stride)+maxi(0,sign_x*passing)
	var y=hip+2-lift
	if lift==1:x-=sign_x
	var boot=["#Oo#","####"]
	if rear:boot=["#oq#","####"]
	if role=="xiao":boot=["#Rr#","####"]
	if role=="zhou":
		x+=sign_x
		boot=["#oq#","####"]
	if role=="xu":boot=["#vj#","####"]
	var cloth=["#Bbj","#Bbj","#bbj","#bb#"]
	if role=="xiao":cloth=["#rur","#rru"]
	elif role=="he":cloth=["#ooo","#oqo","#ssq","#ss#"]
	elif role=="ma":cloth=["#gtg","#gtg","#bbj","#bb#"]
	elif role=="chen":cloth=["#Bbj","#Bbj","#cBj","#bb#"] if left else cloth
	stamp(x,y-1,cloth,not left)
	stamp(x,y+cloth.size()-1,["#bj#"] if role!="xiao" else ["#rr#"],not left)
	stamp(x,28-lift,boot,not left)

# Keep the shape of each limb consistent while changing fabric and leather.
func tint_lines(lines:Array,keys:String,colors:String):
	var result=[]
	for line in lines:
		var pixels=""
		for ch in line:
			var i=keys.find(ch)
			pixels+=colors[i] if i>=0 else ch
		result.append(pixels)
	return result

func side_legs(hip):
	var y=hip+2
	var colors={"xiao":"RrurRu","xu":"bjvvjq","he":"fsaqOo"}.get(role,"BbjqOo")
	var x=10
	var back=[]
	var front=[]
	if passing:
		# One foot is under the hips. The passing foot clears the ground.
		var planted=["#Bb#..","#Bb#..","#bb#..","#jj#..","#Ooo#.","#####."]
		var lifted=["..#bb#","..#bb#",".#bb#.","#bj#..","#qqq#.","#####."]
		if role=="xiao":
			planted=planted.slice(2)
			lifted=lifted.slice(2)
		if passing<0:
			stamp(8,y-2,tint_lines(lifted,"BbjqOo",colors))
			stamp(10,y,tint_lines(planted,"BbjqOo",colors))
		else:
			stamp(10,y,tint_lines(planted,"BbjqOo",colors))
			stamp(8,y-2,tint_lines(lifted,"BbjqOo",colors))
		return
	if stride==0:
		back=[".#bj#",".#bj#",".#jj#",".#jj#",".#qqq#",".#####"]
		front=["#Bb#.","#Bb#.","#bb#.","#jj#.","#Ooo#","#####"]
		x=9
	else:
		# Contact pose. Back leg lifts at the heel and the front foot lands.
		back=["..#bbb#.","..#bbj#.",".#bbj#..","#qjj#...","#oq#....",".###...."]
		front=["#Bbb#..",".#Bb#..",".#Bbb#.","..#jj#.","..#Ooo#","..#####"]
		if stride<0:
			for i in front.size():
				front[i]=front[i].replace("B","b").replace("O","q")
			for i in back.size():
				back[i]=back[i].replace("b","B")
	if role=="xiao":
		back=back.slice(2)
		front=front.slice(2)
	stamp(7 if stride else 11,y-int(stride!=0),tint_lines(back,"BbjqOo",colors))
	stamp(x,y,tint_lines(front,"BbjqOo",colors))

func side_arm(y,swing):
	var colors={"xiao":"Yyz","he":"wcv","ma":"wcv","xu":"wcv","zhou":"fsa","chen":"Bbj"}.get(role,"Ttg")
	var sleeve=[".###.","#tTT#","#ttT#","#ttt#","#gtg#","#ggg#","#asa#",".#a#.","..#.."]
	if swing:
		sleeve=["....###.","...#tTT#","..#tTTt#",".#tttt#.",".#ggg#..","#ass#...","#da#....",".##....."]
	if role=="xiao":sleeve.remove_at(2)
	if role=="zhou":sleeve.insert(1,sleeve[1])
	stamp(9-passing if not swing else 6 if swing==1 else 10,y+1,tint_lines(sleeve,"Ttg",colors),swing<0)

func arm(x,y,mirror,sign_x=0):
	var sleeve=[".###","#tTT","#Ttg","#Tt#","#gc#","#as#","#ad#",".##."]
	match role:
		"xiao":sleeve=[".###","#YYy","#Yyz","#yz#","#sa#",".##."]
		"zhou":sleeve=[".###","#ass","#ffs","#fs#","#sa#","#sa#","#ss#","#sa#","#ad#",".##."]
		"chen":sleeve=[".###","#bBB","#BBb","#bb#","#bb#","#bj#","#sa#",".##."]
		"he","ma","xu":sleeve=[".###","#wwc","#wwc","#wc#","#cv#","#sa#","#ad#",".##."]
	if sign_x==1:x-=1
	var swing=stride*sign_x
	for i in sleeve.size():
		var reach=i>=sleeve.size()-3
		var dx=sign_x if i>=2 and not reach else 0
		if reach and passing==sign_x:dx=-sign_x
		if reach and swing!=0:dx=-sign_x
		if reach and not rear and swing==1:break
		stamp(x+dx,y+i-maxi(0,swing),[sleeve[i]],mirror)

func close_eyes(y:int,head:Array):
	for j in head.size():
		for i in head[j].length():
			if head[j][i] in ["k","@","e"]:
				var closed=head[j][i]=="e"
				if i>0 and head[j][i-1]=="e":closed=true
				sprite.set_pixel(4+i,y+j,ink.k if closed else ink.s)
				if closed:sprite.set_pixel(3+i,y+j,ink.k)
