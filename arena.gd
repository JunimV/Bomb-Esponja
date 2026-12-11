extends Node2D
const D=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const KEYS=[[KEY_A,KEY_D,KEY_W,KEY_S,KEY_SPACE,KEY_E],[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_SHIFT]]
const PAD=[JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A,JOY_BUTTON_X]
const NAMES=["Bob Esponja","Patrick"]
const C=[Color("ffdd36"),Color("ff8caa")]
const NAVY=Color("08274b")
const S=54
var players=[]
var walls={}
var boxes={}
var items={}
var bombs={}
var fire={}
var score=[0,0]
var state="ready"
var clock=150.0
var t=0.0
var pads=[-1,-1]
var flights={}
var notices=["",""]
var timers=[0.0,0.0]
var round_no=0
var audio={}
var font=FontVariation.new()

func _ready():
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=0.7
	for hz in [130,360,720,950]:
		var wav=AudioStreamWAV.new()
		wav.mix_rate=22050
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var data=PackedByteArray()
		var length=8000 if hz==130 else 3200
		data.resize(length*2)
		for i in length:
			var u=float(i)/length
			var v=sin(TAU*hz*i/22050.0*(1.0+u*(-0.45 if hz==130 else 0.4)))
			if hz==130: v+=randf_range(-0.6,0.6)
			data.encode_s16(i*2,int(v*7100*(1-u)*(1-u)))
		wav.data=data
		var out=AudioStreamPlayer.new()
		add_child(out)
		out.stream=wav
		audio[hz]=out
	reset()

func reset():
	round_no+=1
	state="ready"
	clock=150
	players.clear()
	walls.clear()
	boxes.clear()
	fire.clear()
	bombs.clear()
	flights.clear()
	timers=[0.0,0.0]
	items.clear()
	for pos in [Vector2i.ZERO,Vector2i(12,10)]:
		players.append({"pos":pos,"at":Vector2(pos),"dir":D[1] if pos.x==0 else D[0],"speed":4.6,"cap":1,"reach":2,"glove":false,"kick":false,"alive":true,"action":0.0,"held":[false,false]})
	for x in 13:
		for y in 11:
			var p=Vector2i(x,y)
			var q=Vector2i(12,10)-p
			if x%2 and y%2:
				walls[p]=true
			elif x+y>2 and x+y<20 and p!=Vector2i(6,5) and (p.x<6 or (x==6 and y<5)) and randf()<0.53:
				var prize=randi_range(0,4) if randf()<0.65 else -1
				boxes[p]=prize
				boxes[q]=prize
	for p in [Vector2i(2,0),Vector2i(10,10)]: items[p]=0
	for p in [Vector2i(0,2),Vector2i(12,8)]: items[p]=3
	for p in [Vector2i(2,2),Vector2i(10,8)]:
		boxes.erase(p)
		items[p]=4

func _input(e):
	var start=e.is_action_pressed("ui_accept") or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_F11:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		if e.keycode==KEY_R: reset()
		if e.keycode==KEY_ESCAPE: start=true
	if start:
		if state=="end":
			reset()
			state="play"
			for p in players: p.held=[true,true]
		elif state=="ready" or state=="pause":
			state="play"
			for p in players: p.held=[true,true]
		elif e is InputEventJoypadButton or (e is InputEventKey and e.keycode==KEY_ESCAPE):
			if e is InputEventJoypadButton and e.button_index!=JOY_BUTTON_START: return
			state="pause"

func sync_pads(devices):
	# Keep an occupied slot stable when the other person unplugs a pad.
	for i in 2:
		if pads[i]!=-1 and not devices.has(pads[i]):
			pads[i]=-1
			if state=="play": state="pause"
	for device in devices:
		if device not in pads and -1 in pads:
			pads[pads.find(-1)]=device

func pressed(i,k):
	if Input.is_key_pressed(KEYS[i][k]): return true
	if pads[i]==-1: return false
	var pad=pads[i]
	if Input.is_joy_button_pressed(pad,PAD[k]): return true
	if k>=4: return false
	return Input.get_joy_axis(pad,JOY_AXIS_LEFT_X if k<2 else JOY_AXIS_LEFT_Y)*(1 if k%2 else -1)>0.5

func clear_cell(q):
	return Rect2i(0,0,13,11).has_point(q) and not walls.has(q) and not boxes.has(q) and not bombs.has(q) and not flights.has(q) and players[0].pos!=q and players[1].pos!=q

func place(i):
	var p=players[i]
	var count=0
	for b in bombs.values():
		if b.owner==i: count+=1
	for f in flights.values():
		if f.bomb.owner==i: count+=1
	if count>=p.cap or bombs.has(p.pos) or flights.has(p.pos): return
	bombs[p.pos]={"owner":i,"ttl":2.25,"reach":p.reach,"dir":Vector2i.ZERO,"step":0.0}
	p.action=0.22
	audio[360].play()

func punch(p):
	if not p.glove: return
	var q=p.pos if bombs.has(p.pos) else p.pos+p.dir
	if not bombs.has(q): return
	for n in [3,2,1]:
		var dest=q+p.dir*n
		if clear_cell(dest):
			var b=bombs[q]
			var duration=0.16+0.07*n
			if b.ttl<=duration: continue
			b.dir=Vector2i.ZERO
			flights[dest]={"origin":q,"elapsed":0.0,"duration":duration,"bomb":b}
			bombs.erase(q)
			p.action=0.25
			audio[720].play()
			return

func advance_flights(dt):
	for dest in flights.keys():
		var f=flights[dest]
		f.elapsed+=dt
		if f.elapsed>=f.duration:
			bombs[dest]=f.bomb
			flights.erase(dest)
		else:
			f.bomb.ttl-=dt

func step_player(i,dt):
	timers[i]=maxf(0,timers[i]-dt)
	var p=players[i]
	p.action=max(0,p.action-dt)
	for k in 2:
		var down=pressed(i,k+4)
		if down and not p.held[k]:
			if k==0: place(i)
			else: punch(p)
		p.held[k]=down
	if p.at==Vector2(p.pos):
		for k in 4:
			if not pressed(i,k): continue
			p.dir=D[k]
			var q=p.pos+p.dir
			if bombs.has(q) and p.kick and clear_cell(q+p.dir):
				bombs[q].dir=p.dir
			if clear_cell(q):
				p.pos=q
				break
	p.at=p.at.move_toward(Vector2(p.pos),dt*p.speed)
	var cell=Vector2i(p.at.round())
	if items.has(cell) and not fire.has(cell):
		notices[i]=["Velocidade +","Bomba extra","Alcance +","Luva de karatê","Chute"][items[cell]]
		timers[i]=1.6
		match items[cell]:
			0: p.speed=min(8.0,p.speed+1.1)
			1: p.cap+=1
			2: p.reach+=1
			3: p.glove=true
			4: p.kick=true
		audio[950].play()
		items.erase(cell)

func explode(origin):
	var b=bombs[origin]
	bombs.erase(origin)
	audio[130].play()
	fire[origin]=0.43
	items.erase(origin)
	for d in D:
		for j in range(1,b.reach+1):
			var q=origin+d*j
			if walls.has(q) or not Rect2i(0,0,13,11).has_point(q): break
			fire[q]=0.43
			items.erase(q)
			if boxes.has(q):
				if boxes[q]>=0: items[q]=boxes[q]
				boxes.erase(q)
				break
			if bombs.has(q):
				explode(q)
				break

func _physics_process(dt):
	t+=dt
	sync_pads(Input.get_connected_joypads())
	queue_redraw()
	if state!="play": return
	clock=maxf(0,clock-dt)
	for q in fire.keys():
		fire[q]-=dt
		if fire[q]<=0: fire.erase(q)
	for i in 2: step_player(i,dt)
	advance_flights(dt)
	for q in bombs.keys():
		if not bombs.has(q): continue
		var b=bombs[q]
		b.ttl-=dt
		b.step-=dt
		if b.ttl<=0 or fire.has(q):
			explode(q)
		elif b.dir!=Vector2i.ZERO and b.step<=0:
			var dest=q+b.dir
			if clear_cell(dest):
				bombs.erase(q)
				bombs[dest]=b
				b.step=0.09
			else: b.dir=Vector2i.ZERO
	for p in players:
		if fire.has(Vector2i(p.at.round())): p.alive=false
	if clock<=0 or not players[0].alive or not players[1].alive:
		state="end"
		if players[0].alive!=players[1].alive: score[0 if players[0].alive else 1]+=1

func box(x,y,w,h,col,r=8,edge=NAVY,line=2):
	var style=StyleBoxFlat.new()
	style.bg_color=col
	style.set_corner_radius_all(r)
	style.set_border_width_all(line)
	style.border_color=edge
	draw_style_box(style,Rect2(x,y,w,h))

func label(x,y,s,size=18,col=Color.WHITE):
	var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(x-width/2,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func dot(x,y,r,col,stroke=0,edge=NAVY):
	if stroke: draw_circle(Vector2(x,y),r+stroke,edge,true,-1,true)
	draw_circle(Vector2(x,y),r,col,true,-1,true)

func line(x,y,a,b,c,w):
	draw_line(Vector2(x,y),Vector2(a,b),c,w,true)

func hero(i,where,scale_factor,walk=0.0,act=0.0,gaze=Vector2i.ZERO):
	var color=C[i]
	draw_set_transform(where,0,Vector2.ONE*scale_factor)
	var lift=sin(walk)*4
	for s in [-1,1]:
		var foot=19+s*lift
		line(8*s,8,9*s,foot,NAVY,6)
		line(8*s,8,9*s,foot,color if i else Color.WHITE,3)
		box(10*s-6,foot-1,12,6,NAVY,3,NAVY,0)
		var arm=5-s*lift-act*52
		line(13*s,0,21*s,arm,NAVY,7)
		line(13*s,0,21*s,arm,color,4)
		dot(21*s,arm,5 if act>0 else 3,Color("ff424e") if act>0 else color,1.5)
	if i==0:
		box(-18,-23,36,36,color,5)
		box(-17,4,34,11,Color("ad552a"),2)
		box(-17,4,34,5,Color.WHITE,1,NAVY,1)
		box(-2,5,4,7,Color.RED,1,NAVY,0)
		for v in [Vector2(-14,-18),Vector2(13,-15),Vector2(-14,-2),Vector2(14,-4)]:
			draw_circle(v,2,Color("d2a021"))
		for s in [-1,1]:
			for f in [-1,0,1]: line(6*s+f*3,-15,6*s+f*5,-20,NAVY,1.6)
	else:
		var verts=PackedVector2Array([Vector2(-17,8),Vector2(-15,-4),Vector2(-6,-25),Vector2(-1,-29),Vector2(5,-28),Vector2(5,-21),Vector2(15,-4),Vector2(17,8),Vector2(-17,8)])
		draw_colored_polygon(verts,color)
		draw_polyline(verts,NAVY,2,true)
		box(-17,5,34,11,Color("a5df49"),4)
		for a in [-11,1,12]: dot(a,10,3,Color("9251aa"))
		for s in [-1,1]: line(s*4,-17,s*9,-18,NAVY,2)
	for s in [-1,1]:
		var x=s*(6 if not i else 5)
		dot(x,-10,6 if not i else 5,Color.WHITE,1)
		dot(x+gaze.x,-10+gaze.y,3,Color("289fd5") if not i else NAVY)
		dot(x+gaze.x,-10+gaze.y,1.8,NAVY)
		dot(x+1+gaze.x,-11+gaze.y,0.7,Color.WHITE)
	draw_arc(Vector2(0,-6),8,0.42,2.72,14,NAVY,2,true)
	if not i:
		box(-4,0,8,4,Color.WHITE,1,NAVY,1)
		line(0,0,0,4,NAVY,1)
		dot(0,-5,2.2,color,0.9)
	draw_set_transform(Vector2.ZERO)

func bomb_icon(at,sz):
	draw_set_transform(at,0,Vector2.ONE*sz)
	line(4,-12,10,-22,Color("71381d"),4)
	dot(10,-22,4,Color.ORANGE)
	dot(10,-22,2,Color.WHITE)
	dot(0,1,15,Color("26375a"),2)
	dot(-5,-5,5,Color("6688bd"))
	dot(-6,-6,2,Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func prize(at,k):
	draw_set_transform(at,0)
	box(-19,-19,38,38,Color("07548b"),10,Color("fff49d"),3)
	match k:
		0:
			box(-13,-10,26,12,Color("ffac34"),6)
			box(-13,3,26,8,Color("ffc153"),4)
			box(-14,-2,28,8,Color("77301e"),4)
			line(-12,-2,12,-2,Color.GREEN_YELLOW,3)
			for x in [-5,1,6]: dot(x,-6,1,Color.WHITE)
		1: bomb_icon(at,0.65)
		2:
			for j in [-1,0,1]: dot(j*6,2-abs(j+1)*2,6,Color.ORANGE_RED)
			dot(0,4,6,Color.YELLOW)
		3:
			box(-8,3,16,10,Color("fc4846"),3)
			dot(1,-3,10,Color("ff5544"),1)
			dot(-8,1,5,Color("ff5544"),1)
			line(-2,-8,4,-8,Color.WHITE,2)
		4:
			box(-1,-12,12,22,Color.GOLD,3)
			box(-12,0,23,11,Color.GOLD,5)
			line(-10,9,10,9,Color.WHITE,3)
	draw_set_transform(Vector2.ZERO)

func mid(q):
	return Vector2(316,106)+Vector2(q)*S

func _draw():
	for i in 90:
		draw_rect(Rect2(0,i*8,1280,8),Color("0daed0").lerp(Color("073261"),i/90.0))
	for j in 70:
		var v=Vector2((j*143)%1280,740-fmod(j*107+t*(8+j%13),770))
		draw_arc(v,3+j%14,0,TAU,24,Color(0.6,1,1,0.26),1.5,true)
		draw_circle(v-Vector2(2,2),1.6,Color(1,1,1,0.45))
	for j in 9:
		var v=Vector2(80+145*j,710)
		for k in 6:
			var a=PI/3*k
			draw_arc(v+Vector2.from_angle(a)*30,24,0,TAU,24,Color("206498"),4,true)
	box(271,63,738,628,Color("8d4428"),19,NAVY,5)
	box(275,65,730,620,Color("ffbf50"),15,Color("ffe598"),3)
	box(285,75,710,602,Color("f3d99d"),9,Color("794325"),4)
	for x in 13:
		for y in 11:
			var q=Vector2i(x,y)
			draw_set_transform(mid(q))
			if (x+y)%2: draw_rect(Rect2(-27,-27,54,54),Color("ffebb2"))
			for k in 5: dot((k*11+x*13+y*7)%46-23,(k*k*7+x*11+y*9)%44-22,1+k%2*0.5,Color("dfc58c"))
			if walls.has(q):
				box(-25,-21,50,48,Color("345082"),9)
				box(-25,-27,50,43,Color("759bc3"),9)
				box(-21,-24,42,6,Color("a5cee2"),3,NAVY,0)
				var ink=Color("375884")
				draw_arc(Vector2(0,-11),4,0,TAU,18,ink,3,true)
				line(0,-8,0,8,ink,3)
				line(-8,-5,8,-5,ink,3)
				draw_arc(Vector2(0,-4),12,0.35,2.79,15,ink,3,true)
			elif boxes.has(q):
				box(-24,-21,48,47,Color("944220"),6,Color("652f20"))
				box(-24,-25,48,43,Color("dd782d"),6,Color("652f20"))
				for j in 3: box(-20,-21+j*12,40,12,Color("f7a74c"),2,Color("ad541f"),1)
				line(-17,11,17,-18,Color("a6511c"),9)
				line(-17,10,17,-19,Color("ffbf62"),6)
				for s in [-1,1]:
					for d in [-1,1]: dot(s*17,14*d-4,1.7,Color("75401c"))
	draw_set_transform(Vector2.ZERO)
	for q in items: prize(mid(q)+Vector2(0,2*sin(t*4)),items[q])
	for q in bombs:
		var b=bombs[q]
		var v=mid(q)
		if b.dir!=Vector2i.ZERO:
			v-=Vector2(b.dir)*S*clampf(b.step/0.09,0,1)
		bomb_icon(v,1.07+0.13*sin(20*b.ttl))
		draw_arc(v,22,-PI/2,-PI/2+TAU*b.ttl/2.25,40,Color.ORANGE_RED if b.ttl<0.7 else Color.WHITE,3,true)
	for q in fire:
		var v=mid(q)
		for d in D:
			if fire.has(q+d): draw_line(v,mid(q+d),Color.ORANGE_RED,31)
		for j in 8:
			var pt=v+Vector2.from_angle(0.785*j+t*4)*15
			draw_circle(pt,11,Color("ff691d"))
			draw_circle(pt,8,Color.GOLD)
		draw_circle(v,17,Color("fffacc"))
	for i in 2:
		var p=players[i]
		if p.alive:
			var v=mid(p.at)
			draw_set_transform(v+Vector2(0,20),0,Vector2(1,0.32))
			dot(0,0,21,Color("48290855"))
			hero(i,v,1.03,t*16 if p.at!=Vector2(p.pos) else 0.0,p.action,p.dir)
		var x=144 if i==0 else 1136
		box(x-112,105,224,411,NAVY,26,C[i],4)
		label(x,143,"JOGADOR "+str(i+1),16,C[i])
		dot(x,231,68,Color("105784"),3,Color("218abb"))
		hero(i,Vector2(x,234),2.12)
		label(x,337,NAMES[i],25)
		label(x,378,str(score[i])+(" vitória" if score[i]==1 else " vitórias"),20,C[i])
		label(x,414,"WASD  +  Espaço" if i==0 else "Setas  +  Enter",17)
		label(x,440,"E   •   arremesso" if i==0 else "Shift   •   arremesso",16)
		for k in 5:
			var active=[p.speed>4.6,p.cap>1,p.reach>2,p.glove,p.kick][k]
			var pos=Vector2(x-80+k*40,477)
			prize(pos,k)
			if not active: draw_circle(pos,20,Color("08274ba9"))
		label(x,557,"Controle conectado" if pads[i]!=-1 else "Teclado",16,Color("a9f5ff"))
		if timers[i]>0:
			box(x-104,579,208,44,NAVY,20,C[i],2)
			label(x,608,notices[i],18,C[i])
	for dest in flights:
		var f=flights[dest]
		var u=f.elapsed/f.duration
		var ground=mid(f.origin).lerp(mid(dest),u)
		var altitude=4*u*(1-u)
		draw_circle(ground,12-5*altitude,Color("16284466"))
		draw_arc(mid(dest),19,0,TAU,30,Color("ef5526"),3,true)
		bomb_icon(ground-Vector2(0,70*altitude),1+0.22*altitude)
	label(144,55,"BOMB",32,C[0])
	label(144,86,"ESPONJA",27)
	label(1136,64,"Fenda do Biquíni",22)
	box(444,7,392,50,NAVY,24,Color("65f5ed"))
	label(548,40,"RODADA  %02d"%round_no,19,Color("8dfff4"))
	label(738,43,"%d:%02d"%[int(ceil(clock))/60,int(ceil(clock))%60],30)
	label(640,713,"Esc  /  Start   Pausa       •       R   Nova rodada       •       F11   Tela cheia",15)
	if state!="play":
		var title="Duelo na Fenda"
		var hint="Enter ou Start para jogar"
		if state=="pause":
			title="Pausa"
			hint="Esc ou Start para voltar"
		if state=="end":
			title="Empate!"
			if players[0].alive!=players[1].alive: title=NAMES[0 if players[0].alive else 1]+" venceu!"
			hint="Enter ou Start para a próxima"
		box(402,295,476,162,NAVY,24,Color("69fff1"),4)
		label(640,350,title,35,C[0])
		label(640,387,hint,22)
		label(640,424,"Controle    •    A  bomba     X  arremesso",16,Color("90f4fa"))
