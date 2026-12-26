extends Node2D

# Coordinates in the same 16 px grid as furniture; draw below the moving actor.
var windows:Array[float]=[]
var sunset=0.0
var angle=0.5
var age:=0.0
var night:=false
var dusty:=false

func _process(delta):
	age+=delta
	if Engine.get_process_frames()%4==0:queue_redraw()

func _draw():
	for x in windows:
		var light=Color("ffe598").lerp(Color("ff9537"),sin(sunset*PI)).lerp(Color("92bce4"),sunset)
		var strength=(0.52 if dusty else 1.0)*lerpf(1.0,0.42,sunset)
		for i in 36:
			var y=i*2
			light.a=(1.0-i/36.0)*0.18*strength
			draw_rect(Rect2(x-11+i*angle,y,23,2),light)
		light.a=0.24*strength
		for j in [0,1]:
			for k in [0,1]:
				var pos=Vector2(x-11+11*j+(11+7*k)*angle,22+k*14)
				draw_colored_polygon(PackedVector2Array([pos,pos+Vector2(9,0),pos+Vector2(9+angle*6,12),pos+Vector2(angle*6,12)]),light)
		if not night:
			for k in 12:
				var t=fposmod(k*7.7+age*4,50)
				var p=Vector2(x-11+fposmod(k*3.451,22)+t*angle*0.5+2*sin(age+k),t)
				light.a=sin(t*PI/50.0)*0.87
				draw_rect(Rect2(p.round(),Vector2.ONE),light)
