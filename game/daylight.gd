extends Node2D

# Coordinates in the same 16 px grid as furniture; draw below the moving actor.
var windows:Array[float]=[]
var age:=0.0
var night:=false
var dusty:=false

func _process(delta):
	age+=delta
	if Engine.get_process_frames()%4==0:queue_redraw()

func _draw():
	for x in windows:
		var light=Color("fae590") if not night else Color("92bce4")
		var strength=0.55 if dusty or night else 1.0
		for i in 36:
			var y=i*2
			light.a=(1.0-i/36.0)*0.18*strength
			draw_rect(Rect2(x-11+i*0.5,y,23,2),light)
		light.a=0.24*strength
		for j in [0,1]:
			for k in [0,1]:
				var pos=Vector2(x-5+11*j+3*k,22+k*14)
				draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(9,0),pos+Vector2(12,12),pos+Vector2(3,12)]),light)
		if not night:
			for k in 12:
				var t=fposmod(k*7.7+age*4,50)
				var p=Vector2(x-11+fposmod(k*3.451,22)+t*0.25+2*sin(age+k),t)
				light.a=sin(t*PI/50.0)*0.87
				draw_rect(Rect2(p.round(),Vector2.ONE),light)
