extends Node2D

# Props use a bottom-centre pivot so the same piece can sit on a table or move in a hand.
var kind:String
var age=0.0
func _init(what:String):
	kind=what
	if what.begins_with("item_") or what in ["chair","chair_back","table","stool","flowers_daisy","lamp_table_lit","basket_eggs","watering_can","bench","tree_sapling","log","stove","cat_sleep"]:
		var sprite=Sprite2D.new()
		sprite.texture=load("res://art/"+what+".png")
		if what=="flowers_daisy":sprite.hframes=4
		sprite.position.y=-sprite.texture.get_height()/2
		add_child(sprite)
	set_process(what in ["soup","tea","rods","flower","shimmer"])

func _process(delta):
	age+=delta
	queue_redraw()

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func line(x,y,x2,y2,c):
	draw_line(Vector2(x,y),Vector2(x2,y2),Color(c),1)

func _draw():
	match kind:
		"tea","soup","bowl":
			box(-7,-7,14,4,"633e41")
			box(-5,-3,10,3,"633e41")
			box(-6,-6,12,3,"ffeacd")
			box(-4,-3,8,2,"a9c9d7")
			box(-5,-7,10,2,"ee9b54" if kind!="bowl" else "c1c4d1")
			if kind!="bowl":
				for i in 3:
					var y=fmod(i*3+age*6,10)
					box(round(sin(y+i))+i*3-4,-8-int(y),1,2,"fffee6aa")
		"letter","print","notice","notes":
			box(-9,-12,18,12,"693e36")
			box(-8,-11,16,10,"fff1c4")
			if kind=="print":
				box(-7,-10,14,7,"73976a")
				box(-6,-6,12,2,"bd673b")
				for i in 4:box(-6+i*3,-8,2,2,"fff1a3")
			elif kind=="letter":
				line(-8,-10,0,-4,"c08a6e")
				line(0,-4,8,-10,"c08a6e")
				box(-1,-6,3,3,"ac3644")
			else:
				for i in 3:box(-6,-9+i*3,12-i*2,1,"975e4e")
				box(-1,-12,2,2,"ce4243")
		"chair_down":
			for x in [-6,4]:box(x,-13,3,10,"6b3d2a");box(x,-12,2,8,"dfa363")
			box(-8,-5,16,5,"502f32")
			box(-7,-4,14,2,"c87c43")
		"plank":
			box(-24,-9,48,9,"583033")
			box(-23,-8,46,6,"cd8646")
			box(-21,-8,36,1,"f9c676")
			for i in 5:box(-18+i*6,-6,1,i%3+2,"774033")
		"camera":
			for x in [-10,10,0]:line(x,0,0,-20,"563a3f")
			box(-10,-26,20,12,"382738")
			box(-7,-28,7,3,"453c51")
			box(-9,-24,18,4,"aa9c89")
			box(-4,-24,9,9,"221f32")
			box(-3,-23,7,7,"627a89")
			box(-2,-22,4,4,"2c3753")
			box(-2,-22,2,1,"ffffff")
			box(6,-25,2,2,"ff715b")
		"flower","shimmer":
			for i in 3:
				var x=i*5-5
				var y=-8-((i*7)%5)
				line(x,y,0,0,"356331")
				box(x-3,y-1,7,3,"fffadc")
				box(x-1,y-3,3,7,"ffffff")
				box(x-1,y-1,3,3,"ffb441")
			var m=int(age*5)%4
			box(6,-16-m,1,3,"fffdc6")
			box(5,-15-m,3,1,"fffdc6")
		"rods":
			for i in 2:
				line(-5+i*7,0,4+i*9,-26,"4e372f")
				line(-4+i*7,0,5+i*9,-26,"eeb969")
				line(5+i*9,-26,7+i*9+int(sin(age*2)), -10,"f7e9c4")
				box(6+i*9+int(sin(age*2)),-11,3,4,"ae4942")
		"braid":
			box(-4,-4,9,3,"b53639")
			box(-1,-5,3,5,"ffd887")
		"gloves":
			for x in [-6,1]:
				box(x,-8,6,8,"6b3941")
				box(x+1,-7,4,6,"e7ab4c")
				box(x-1,-6,3,3,"efc574")
		"ox":
			box(-9,-9,18,8,"82452a")
			box(-8,-10,16,7,"eb9a40")
			for x in [-8,6]:
				box(x,-14,3,5,"ffe6ad")
				box(x,-6,2,2,"533235")
				box(x*1.5,-9,5,4,"fff0b2")
			box(-4,-5,9,4,"ffcb8a")
			box(-2,-4,1,2,"603524")
			box(2,-4,1,2,"603524")
		"crate":
			box(-10,-12,20,12,"623937")
			for i in 3:box(-9,-11+i*4,18,3,"ba7342")
			box(-3,-10,7,7,"f9da94")
			box(0,-9,1,5,"c03532")
			box(-2,-7,5,1,"c03532")
