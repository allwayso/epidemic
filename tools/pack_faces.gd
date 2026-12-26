extends SceneTree

# Import the two source sheets at the actual display resolution. Rounded
# boundaries prevent sampling hair or clothing from the neighbouring cell.
const SIZE = 100

func _initialize():
	var atlas=Image.create(SIZE*4,SIZE*7,false,Image.FORMAT_RGB8)
	var index=0
	for sheet in ["spring","orchard"]:
		var source=Image.load_from_file(ProjectSettings.globalize_path("res://../art/portraits/"+sheet+".png"))
		var rows=4 if sheet=="spring" else 3
		var w=source.get_width()/4.0
		var h=source.get_height()/float(rows)
		for y in rows:
			for x in 4:
				var start=Vector2i(roundi(x*w)+1,roundi(y*h)+1)
				var end=Vector2i(roundi((x+1)*w)-1,roundi((y+1)*h)-1)
				var face=source.get_region(Rect2i(start,end-start))
				face.resize(SIZE,SIZE,Image.INTERPOLATE_LANCZOS)
				atlas.blit_rect(face,Rect2i(0,0,SIZE,SIZE),Vector2i(x,index)*SIZE)
			index+=1
	quit(atlas.save_png("res://cast/faces.png"))
