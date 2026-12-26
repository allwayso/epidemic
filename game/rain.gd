extends Node2D

# Screen-space rain stays behind text. The outdoor map keeps its labels legible.
var elapsed=0.0

func _process(delta):
	if visible:
		elapsed+=delta
		queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,640,360),Color("48588530"))
	for i in 144:
		var cycle=fmod(i*31.21+elapsed*(108+fmod(i*3.6,60)),380.0)
		var x=fposmod(i*217.31-cycle*0.26,656.0)
		var p=Vector2(x,cycle-10).round()
		draw_line(p,p+Vector2(-2,7),Color("d8f3ff6c"))
		if cycle>352:
			draw_line(p-Vector2(3,9),p+Vector2(2,-9),Color("bddeff83"))
