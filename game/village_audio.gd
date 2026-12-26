extends Node

const RATE=22050
var theme=AudioStreamPlayer.new()
var call=AudioStreamPlayer.new()
var cooldown=1.3
var rng=RandomNumberGenerator.new()

func _ready():
	rng.randomize()
	add_child(theme)
	add_child(call)
	theme.stream=preload("res://audio/return.ogg")

func reunion():
	theme.volume_db=-34
	theme.play()
	create_tween().tween_property(theme,"volume_db",-7.0,1.8)

func _process(delta):
	var story=get_parent()
	var minutes=story.calendar.minutes
	if theme.playing and minutes>=1080:
		theme.volume_db-=delta*14
		if theme.volume_db < -50:theme.stop()
	if story.testing or story.inside.room or story.locked() or story.world.guide.visible:return
	cooldown-=delta
	if cooldown>0:return
	var night=minutes>=1110
	cooldown=rng.randf_range(2.8,5.5) if night else rng.randf_range(5.5,13)
	call.stream=chirp(night)
	call.volume_db=-31 if night else -29
	call.play()

# Short, windowed frequency sweeps. Slow bird calls give way to crickets.
func chirp(night:bool):
	var sound=AudioStreamWAV.new()
	sound.mix_rate=RATE
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	var duration=0.072 if night else 0.19
	var pulses=rng.randi_range(5,9) if night else rng.randi_range(2,4)
	var base=rng.randf_range(3560,3980) if night else rng.randf_range(1650,2400)
	var data=PackedByteArray()
	var length=int(duration*RATE)
	data.resize(2*length*pulses)
	for n in pulses:
		var phase=0.0
		for i in length:
			var t=float(i)/length
			var sweep=0.02*sin(PI*t) if night else 0.25*sin(PI*t*1.6+n*1.8)
			phase+=TAU*base*(1+sweep)/RATE
			var env=pow(maxf(0,sin(PI*minf(1,t*1.5))),2)
			data.encode_s16(2*(length*n+i),int(22000*sin(phase)*env))
	sound.data=data
	return sound
# Diegetic one-shots, generated once. A brief double click for the shutter
# and a damped low resonance for the wooden front door.
var samples={}
func sound_effect(kind):
	if not samples.has(kind):samples[kind]=build_sound(kind)
	var player=AudioStreamPlayer.new()
	add_child(player)
	player.stream=samples[kind]
	player.volume_db=-13 if kind=="camera" else -10
	player.finished.connect(player.queue_free)
	player.play()

func build_sound(kind):
	var sound=AudioStreamWAV.new()
	sound.mix_rate=RATE
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	var impacts=[0.0,0.086] if kind=="camera" else [0.0,0.23,0.53]
	var length=int((impacts.back()+0.26)*RATE)
	bytes.resize(2*length)
	var filtered=0.0
	for i in length:
		filtered=0.75*filtered+0.25*rng.randf_range(-1,1)
		var sample=0.0
		for hit in impacts:
			var t=float(i)/RATE-hit
			if t<0 or t>0.26:continue
			if kind=="camera":
				sample+=exp(-t*80)*(filtered+0.22*sin(TAU*1264*t))
			else:
				sample+=exp(-t*22)*(filtered*0.5+0.38*sin(TAU*167*t)+0.18*sin(TAU*265*t))
		bytes.encode_s16(2*i,int(clampf(sample,-1,1)*26000))
	sound.data=bytes
	return sound
