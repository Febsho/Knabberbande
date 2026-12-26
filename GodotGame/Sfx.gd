extends Node
# Every sound effect except the crunch is synthesised at start-up, so no extra audio files are needed.
const RATE=22050
var bank={}
var flat=[]
var space=[]
var turn=0
var quiet=DisplayServer.get_name()=="headless"
var last={}

func _ready():
	bank["bite"]=load("res://1.mp3")
	tone("pop",.07,func(t):return sin(TAU*(420+2600*t)*t)*exp(-t*38))
	tone("click",.05,func(t):return sin(TAU*900*t)*exp(-t*90))
	tone("coin",.34,func(t):return (sin(TAU*(988 if t<.07 else 1319)*t)+.3*sin(TAU*(1976 if t<.07 else 2637)*t))*exp(-t*9)*.6)
	tone("squeak",.2,func(t):return sin(TAU*(1500*t+260*sin(t*26)/26.0*3.0))*sin(PI*t/.2)*.7)
	tone("jump",.16,func(t):return sin(TAU*(230*t+900*t*t))*(1-t/.16)*.6)
	tone("boing",.45,func(t):return sin(TAU*(190*t+28*sin(t*42)/6.0))*exp(-t*6)*.9)
	tone("punch",.2,func(t):return (sin(TAU*(150*t-190*t*t))*.9+randf_range(-.5,.5)*exp(-t*50))*exp(-t*14))
	tone("thud",.3,func(t):return (sin(TAU*(95*t-90*t*t))+randf_range(-.25,.25)*exp(-t*25))*exp(-t*11))
	tone("whoosh",.35,func(t):return randf_range(-1,1)*sin(PI*t/.35)*.35)
	tone("boom",1.1,func(t):return clampf((sin(TAU*(75*t-26*t*t))*1.5+randf_range(-1,1)*exp(-t*7))*exp(-t*3.6),-1,1))
	tone("bell",1.3,func(t):return (sin(TAU*660*t)+.6*sin(TAU*1328*t)+.35*sin(TAU*1990*t))*exp(-fmod(t,.43)*7)*.45)
	tone("meow",1.25,func(t):
		var glide=300*t+150*sin(PI*minf(1,t/1.25))*t
		return (sin(TAU*glide)+.55*sin(TAU*glide*2)*sin(t*5)+.35*sin(TAU*glide*3))*sin(PI*t/1.25)*.55)
	tone("sniff",.42,func(t):return randf_range(-1,1)*absf(sin(t*TAU*3.5))*(1-t/.42)*.4)
	tone("full",.24,func(t):return signf(sin(TAU*(180 if t<.12 else 130)*t))*.22*(1-t/.24))
	tone("buy",.4,func(t):return sin(TAU*[523,659,784,1047][mini(3,int(t/.08))]*t)*exp(-t*4)*.55)
	tone("fanfare",1.5,func(t):
		var f=[523,523,523,698,880,1047][mini(5,int(t/.14))]
		return (sin(TAU*f*t)+.5*sin(TAU*f*1.5*t)+.3*sin(TAU*f*2*t))*exp(-maxf(0,t-.7)*4)*.4)
	for i in 6:
		var a=AudioStreamPlayer.new()
		add_child(a)
		flat.append(a)
	for i in 14:
		var a=AudioStreamPlayer3D.new()
		a.unit_size=9
		a.max_distance=130
		add_child(a)
		space.append(a)

func tone(key,length,f):
	var n=int(RATE*length)
	var bytes=PackedByteArray()
	bytes.resize(n*2)
	for i in n:bytes.encode_s16(i*2,int(clampf(f.call(i/float(RATE)),-1,1)*24000*minf(1.0,(n-i)/160.0)))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=RATE
	w.data=bytes
	bank[key]=w

func play(key,where=null,pitch=1.0,volume=-6.0):
	if quiet:return
	var now=Time.get_ticks_msec()
	if now-last.get(key,-99)<35:return
	last[key]=now
	turn+=1
	var a=flat[turn%flat.size()] if where==null else space[turn%space.size()]
	a.stream=bank[key]
	a.pitch_scale=clampf(pitch,.2,4)
	a.volume_db=volume
	if where!=null:a.global_position=where
	a.play()

func hush():
	for a in flat+space:a.stop()
