extends RefCounted

# A minute per second of exploration. The evening waits for a deliberate
# bedtime so that a player can't miss a scene by reading or getting lost.
const MORNING=450
const DUSK=1080
const LIMIT=1350
const HOURS=[450,540,720,930,1050,1110,1170,1290,1350]
const SKY=["ffdbb1","fff0d4","ffffff","fff6e3","ffbd86","d68b83","8785b9","585e96","505786"]
const ROOM=["ffe1be","fff0df","ffffff","fff8eb","ffd7ab","ffc99b","ecd2bf","d9c0bc","d2bbb8"]
var day=1
var minutes=480.0

func restore(flags):
	day=maxi(1,int(flags.get("day",1)))
	minutes=clampf(float(flags.get("minutes",480)),MORNING,LIMIT)

func advance(seconds:float)->bool:
	var old=int(minutes)
	minutes=minf(LIMIT,minutes+seconds)
	return old!=int(minutes)

func tomorrow():
	day+=1
	minutes=MORNING

# The return train arrives on Monday, April 6. Use a fixed UTC epoch;
# local time zones and the computer clock never alter story dates.
const EPOCH=1238976000
const WEEK=["日","一","二","三","四","五","六"]

func date_text(number:int):
	var date=Time.get_date_dict_from_unix_time(EPOCH+(number-1)*86400)
	return "%02d月%02d日 周%s"%[date.month,date.day,WEEK[date.weekday]]

func saturday_from(number:int)->int:
	return number+posmod(6-number,7)

func caption():
	return "%s  %02d:%02d  第%d天" % [date_text(day),int(minutes)/60,int(minutes)%60,day]

func tint(palette):
	for i in range(1,HOURS.size()):
		if minutes<=HOURS[i]:
			var weight=inverse_lerp(HOURS[i-1],HOURS[i],minutes)
			return Color(palette[i-1]).lerp(Color(palette[i]),weight)
	return Color(palette.back())

func apply_to(evening,indoors):
	var sunset=smoothstep(1030,1160,minutes)
	var evening_lights=smoothstep(1060,1150,minutes)
	evening.night=minutes>=DUSK
	evening.windows.set_shader_parameter("dusk",sunset)
	for lamp in evening.get_tree().get_nodes_in_group("streetlights"):
		lamp.enabled=evening_lights>0
		lamp.energy=0.78*evening_lights
	if indoors.room:
		evening.tint.color=tint(ROOM)
		indoors.sun.night=minutes>=1150
		indoors.sun.sunset=sunset
		indoors.sun.angle=remap(clampf(minutes,450,1110),450,1110,0.62,-0.65)
		for pane in indoors.panes:
			pane.modulate=tint(SKY)
		for lamp in indoors.lights:
			lamp.energy=0.13+sunset*0.67
	else:
		evening.tint.color=tint(SKY)
