@tool
extends Node2D

# Each entry gives the first column of a terrace, its north edge and its south lip.
# Ground, cliff faces and movement blockers all use this profile.
const PROFILE = [
	[67,14,18], [68,12,19], [69,12,20], [71,10,21], [74,10,22],
	[77,9,22], [81,8,22], [83,8,22], [91,9,22], [93,9,21],
	[96,11,21], [98,13,20], [99,14,18]
]
const END = 100
const STAIRS = 85
const ATLAS = preload("res://art/spring.png")

static func bounds(x:int) -> Vector2i:
	var span=Vector2i.ZERO
	for part in PROFILE:
		if x<part[0]: break
		span=Vector2i(part[1],part[2])
	return span if x<END else Vector2i.ZERO

func _draw():
	# A terraced, continuous outline, with a darker foot on the lower meadow.
	var rng=RandomNumberGenerator.new()
	rng.seed=153
	for x in range(PROFILE[0][0],END):
		var span=bounds(x)
		var top=span.x*16
		var lip=span.y*16
		var left=bounds(x-1)
		var right=bounds(x+1)
		var stair=x in [STAIRS,STAIRS+1]
		draw_rect(Rect2(x*16,top,16,lip-top),Color("ffec8830"))
		if not stair:
			draw_rect(Rect2(x*16,lip+31,16,5),Color("24402967"))
		for row in 2:
			var index=534+x-STAIRS if stair else 528+x%3
			index+=row*16
			draw_texture_rect_region(ATLAS,Rect2(x*16,lip+row*16,16,16),Rect2(index%16*16,index/16*16,16,16))
		# Far edge is foreshortened; the near edge exposes the full rock face.
		for i in 16:
			var px=x*16+i
			var dy=rng.randi_range(0,1)
			draw_rect(Rect2(px,top-4,1,5),Color("34583c"))
			draw_rect(Rect2(px,top-3,1,3),Color("795638"))
			draw_rect(Rect2(px,top-1,1,3+dy),Color("549445"))
			draw_rect(Rect2(px,top+1+dy,1,1),Color("c8db71"))
		for side in [-1,1]:
			var other=left if side<0 else right
			var px=x*16 if side<0 else x*16+15
			if other==Vector2i.ZERO:
				side_edge(px,side,top-4,lip+32,rng)
			else:
				if other.x>span.x:
					side_edge(px,side,top-4,other.x*16,rng)
				if other.y<span.y:
					side_edge(px,side,other.y*16,lip+3,rng)
					# The two exposed faces meet in a shaded rock corner.
					draw_rect(Rect2(px-1,lip+3,2,29),Color("4c281873"))
					draw_rect(Rect2(px-1,other.y*16+31,2,lip-other.y*16+1),Color("472717"))

func side_edge(x:int, side:int, start:int, end:int, rng:RandomNumberGenerator):
	var width=6
	for y in range(start,end):
		if y%5==0: width=rng.randi_range(5,8)
		var depth=width if y<end-3 else 5
		# Dark foot, broken stone, grass overhang and sunlit grass tips.
		draw_rect(Rect2(x+(0 if side>0 else -depth),y,depth+1,1),Color("523621"))
		draw_rect(Rect2(x+(1 if side>0 else 1-depth),y,depth-1,1),Color("8f582f" if y%8>1 else "69391f"))
		if y%8 in [3,4,5]:
			draw_rect(Rect2(x+side*3,y,2,1),Color("bc8046"))
		draw_rect(Rect2(x-1,y,3,1),Color("396c37"))
		draw_rect(Rect2(x-side*2,y,1,1),Color("c5da70"))
		if rng.randf()<0.4: draw_rect(Rect2(x-side*3,y,1,1),Color("8ac44a"))
