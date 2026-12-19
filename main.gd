extends Node3D
const K="100d20"
const BL="241c39"
const W="fff8fa"
const S="ffe7dd"
const P="ff197b"
const T="48ffe8"
const Y="ffdb43"

var mats={}
var meshes={}
var body
var rig
var head
var hair
var legs=[]
var arms=[]
var cam
var shadow

var objects=[]
var ui
var music
var state="menu"
var dist=0.0
var coins=0
var record=0
var target=0
var phase=0.0
var clock=0.0
var jump=0.0
var duck=0.0
var wave=0
var next=0.0
var muted=false
var why=""
var rng=RandomNumberGenerator.new()
func group(parent,pos=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n
func mat(col):
	if mats.has(col):return mats[col]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(col)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=.83
	if col in [T,P,Y,W,"fb9ed4","ffd499","a667fe","80398e","514377"]:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mats[col]=m
	return m
func put(parent,mesh,pos,col):
	var a=MeshInstance3D.new()
	parent.add_child(a)
	a.mesh=mesh
	a.position=pos
	a.material_override=mat(col)
	return a
func box(parent,pos,size,col):
	if not meshes.has("box"):meshes.box=BoxMesh.new()
	var a=put(parent,meshes.box,pos,col)
	a.scale=size
	return a
func ball(parent,pos,size,col):
	if not meshes.has("ball"):
		var m=SphereMesh.new()
		m.radial_segments=24
		m.rings=14
		meshes.ball=m
	var a=put(parent,meshes.ball,pos,col)
	a.scale=size*2
	return a
func star(parent,pos,r,col):
	var n=group(parent,pos)
	for i in 4:
		var a=box(n,Vector3.ZERO,Vector3(r*.23,r*1.8,r*.12),col)
		a.rotation.z=i*PI/4
		if i%2:a.scale.y*=.57
	return n
var sk:Skeleton3D
var joints={}
var bind_basis={}
var secondary=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var soft_speed=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var eyes=[]
var delight=0.0
var portrait=false
var styles=[]
var shopping=false
var tab=0
var row=0
var wallet=0
var levels=[0,0,0,0]
var save_path="user://shop.cfg"
var save_error=false
const LOOKS=["NOIR","SAKURA","VOLT","SOLAR","NEBULOSA"]
const PRICE=[0,25,55,90,145]
const PALETTE=[[P,T],[P,"fff2ed"],[T,P],["ff5026",P],["ab56ff",T]]
const TRACKS=["NEON PULSE","MOLTEN CORE","CLOUD NINE"]
var songs=[]
func soundtrack():
	for song_file in ["NeonPulse","MoltenCore","CloudNine"]:
		var player=AudioStreamPlayer.new()
		add_child(player)
		var clip=AudioStreamWAV.load_from_file("res://"+song_file+".wav")
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=roundi(clip.get_length()*clip.mix_rate)
		player.stream=clip
		player.volume_linear=0.
		songs.append(player)
	switch_song()
func switch_song():
	music=songs[realm]
	if not music.playing:music.play()
var garments={}
var equipped=[0,0,0,0]
var unlocked=[1,1,1,1]
const PIECES=[
 ["Bob Noir","Moños Sakura","Coleta Volt","Coletas Solar","Melena Nebulosa"],
 ["Sudadera Noir","Bomber Sakura","Biker Volt","Gabán Solar","Capucha Nebulosa"],
 ["Cargo Noir","Shorts Sakura","Mallas Volt","Campana Solar","Baggy Nebulosa"],
 ["Urban Noir","Plataforma Sakura","Alas Volt","Maxi Solar","Botas Nebulosa"]]
const CATS=["Trajes","Pelo","Chaquetas","Pantalón","Calzado","Mejoras"]
func apply_look(parts):
	flow_parts=parts.duplicate()
	for key in garments:garments[key].visible=parts[int(key[4])]==int(key[5])
	for style in styles:style.set_shader_parameter("parts",Vector4i(parts[0],parts[1],parts[2],parts[3]))
func refresh():
	var parts=equipped.duplicate()
	if tab==0:parts.fill(row)
	elif tab<5:parts[tab-1]=row
	apply_look(parts)
func unlocked_piece(cat,i):
	return (unlocked[cat] & (1<<i))!=0
func worn_set():
	return equipped[0] if equipped.count(equipped[0])==4 else -1
func load_shop():
	var cfg=ConfigFile.new()
	if cfg.load(save_path)!=OK:return
	wallet=maxi(0,int(cfg.get_value("shop","coins",0)))
	for i in 4:levels[i]=clampi(int(cfg.get_value("upgrades",str(i),0)),0,2)
	var legacy=clampi(int(cfg.get_value("shop","equipped",0)),0,4)
	for cat in 4:
		unlocked[cat]=1|int(cfg.get_value("items",str(cat),0))
		for i in range(1,5):
			if cfg.get_value("skins",LOOKS[i],false):unlocked[cat]|=1<<i
		var part=clampi(int(cfg.get_value("wear",str(cat),legacy)),0,4)
		equipped[cat]=part if unlocked_piece(cat,part) else 0
	for i in 3:
		last_open[i]=clampi(int(cfg.get_value("routes","start"+str(i),-1)),-1,2)
		last_bonus[i]=clampi(int(cfg.get_value("routes","bonus"+str(i),-1)),-1,3)
func save_shop():
	var cfg=ConfigFile.new()
	cfg.set_value("shop","coins",wallet)
	for i in 3:
		cfg.set_value("routes","start"+str(i),last_open[i])
		cfg.set_value("routes","bonus"+str(i),last_bonus[i])
	for i in 4:
		cfg.set_value("items",str(i),unlocked[i])
		cfg.set_value("wear",str(i),equipped[i])
		cfg.set_value("upgrades",str(i),levels[i])
	save_error=cfg.save(save_path+".tmp")!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path+".tmp"),ProjectSettings.globalize_path(save_path))!=OK
func cost(i):
	if tab==5:return [30,65,0][levels[i]]
	var price=0
	for cat in 4:
		if (tab==0 or tab==cat+1) and not unlocked_piece(cat,i):
			price+=floori(PRICE[i]/4.)+int(cat<PRICE[i]%4)
	return price
func current():
	if tab==0:return worn_set()
	if tab==5:return -1
	return equipped[tab-1]
func buy():
	var value=cost(row)
	if wallet<value or (tab==5 and value==0) or row==current():return
	wallet-=value
	if tab==5:levels[row]+=1
	else:
		for cat in 4:
			if tab==0 or tab==cat+1:
				unlocked[cat]|=1<<row
				equipped[cat]=row
		refresh()
	save_shop()
	play_fx("bonus")
func shop_select(page,i=-1):
	tab=posmod(page,6)
	row=maxi(0,current()) if i==-1 else posmod(i,4 if tab==5 else 5)
	refresh()
func shop_input(key,e,click):
	if click:
		var p=e.position
		if Rect2(24,103,564,54).has_point(p):shop_select(int((p.x-24)/94))
		elif Rect2(36,175,540,72*(4 if tab==5 else 5)).has_point(p):shop_select(tab,int((p.y-175)/72))
		elif Rect2(36,555,540,68).has_point(p):buy()
		elif Rect2(36,636,200,70).has_point(p):key=KEY_ESCAPE
		elif p.x>620:key=KEY_V
	if key in [KEY_ESCAPE,KEY_T]:
		shopping=false
		apply_look(equipped)
		spin=0
	elif key==KEY_V:spin+=PI/2
	elif not click:
		if key in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:shop_select(tab+(-1 if key==KEY_LEFT else 1))
		if key in [KEY_UP,KEY_DOWN]:shop_select(tab,posmod(row+(1 if key==KEY_DOWN else -1),4 if tab==5 else 5))
		if key in [KEY_ENTER,KEY_SPACE]:buy()
func shop_hud():
	rect(0,0,619,720,P)
	rect(0,0,612,720,K)
	label("TIENDA",36,74,52)
	icon_coin(432,55,18)
	label(str(wallet),462,66,29,Y)
	for j in 6:
		rect(24+94*j,103,92,54,T if tab==j else BL)
		ui.draw_string(font,Vector2(24+j*94,136),CATS[j],HORIZONTAL_ALIGNMENT_CENTER,92,15,Color(K if tab==j else W))
	for i in (4 if tab==5 else 5):
		var y=175+i*72
		var hue=GEMS[i] if tab==5 else PALETTE[i][0]
		rect(36,y,540,64,"49365b" if i==row else BL)
		if row==i:rect(36,y,7,64,hue)
		var price=cost(i)
		if tab!=5:
			for j in 2:
				var x=65+18*j
				icon_poly([x,y+48,x+11,y+16,x+27,y+16,x+16,y+48],PALETTE[i][j])
			label(LOOKS[i] if tab==0 else PIECES[tab-1][i],134,y+41,23)
			if price==0:label("EN USO" if i==current() else "TUYO",454,y+40,19,T)
		else:
			icon(i,Vector2(88,y+32),23)
			label(POWERS[i],134,y+40,21)
			label(str(levels[i]+1)+" / 3",342,y+40,20,GEMS[i])
			if price==0:label("MÁX.",477,y+40,19,T)
		if price>0:
			icon_coin(482,y+32,13)
			label(str(price),508,y+40,20,Y)
	if tab==5:
		var lv=levels[row]
		label(["Resiste impactos","Atrae monedas","Duplica el valor de cada moneda","Turbo e invulnerabilidad en tierra"][row],42,488,20)
		var stats=["1 golpe","2 golpes","3 golpes"] if row==0 else (["5 s","6 s","7 s"] if row==3 else ["10 s","14 s","18 s"])
		label(stats[lv]+("   →   "+stats[lv+1] if lv<2 else "   •   Máximo"),42,530,28,GEMS[row])
	var action="MEJORAR" if tab==5 else ("EQUIPAR" if cost(row)==0 else "COMPRAR Y EQUIPAR")
	if tab==5 and levels[row]==2:action="NIVEL MÁXIMO"
	if row==current():action="EN USO"
	if wallet<cost(row):action="FALTAN "+str(cost(row)-wallet)+" MONEDAS"
	rect(36,555,540,68,T if wallet>=cost(row) else "ffc4e3")
	ui.draw_string(font,Vector2(36,599),action,HORIZONTAL_ALIGNMENT_CENTER,540,25,Color(K))
	label("ESC   Volver",38,676,19,T)
	label("← →   Pestaña     ↑ ↓   Elegir     Intro",204,676,17)
	rect(1090,646,161,50,K)
	label("V   Girar",1118,680,22)
	if save_error:label("Error de guardado",38,709,17,Y)
var bike
var turbo=0.
var damage=0.
var border
var wheels=[]
var exhaust=[]
func build_bike():
	bike=group(self)
	bike.visible=false
	for z in [-.88,.9]:
		var wheel=group(bike,Vector3(0,.405,z))
		wheels.append(wheel)
		for j in 4:
			var disc=CylinderMesh.new()
			disc.top_radius=[.41,.335,.283,.13][j]
			disc.bottom_radius=disc.top_radius
			disc.height=[.32,.34,.36,.38][j]
			put(wheel,disc,Vector3.ZERO,[K,T,BL,P][j]).rotation.z=PI/2
		for i in 6:
			var spoke=group(wheel)
			spoke.rotation.x=i*PI/3
			box(spoke,Vector3(0,.201,0),Vector3(.371,.177,.04),W)
		for side in [-1,1]:
			box(bike,Vector3(side*.22,.59,z*.75),Vector3(.09,.11,.73),BL).rotation.x=.74*sign(z)
	ball(bike,Vector3(0,.628,0),Vector3(.295,.29,.8),K)
	ball(bike,Vector3(0,.91,-.44),Vector3(.331,.32,.458),P)
	box(bike,Vector3(0,.815,.26),Vector3(.43,.13,.86),BL).rotation.x=-.19
	box(bike,Vector3(0,1.22,-.62),Vector3(1.,.07,.08),T)
	box(bike,Vector3(0,1.08,-.78),Vector3(.54,.42,.28),K).rotation.x=.48
	box(bike,Vector3(0,1.16,-.95),Vector3(.48,.122,.08),W)
	for s in [-1,1]:
		var rail=group(bike,Vector3(.274*s,.82,.39))
		rail.rotation.x=-.245
		rail.rotation.y=.118*s
		box(rail,Vector3.ZERO,Vector3(.156,.26,1.08),P)
		box(rail,Vector3(.08*s,.01,0),Vector3(.028,.065,.88),T)
		box(rail,Vector3(0,0,.554),Vector3(.14,.08,.04),W)
		box(bike,Vector3(.39*s,.482,.49),Vector3(.18,.22,.76),BL).rotation.x=-.18
		ball(bike,Vector3(.39*s,.55,.88),Vector3(.106,.102,.056),T)
		exhaust.append(ball(bike,Vector3(.39*s,.55,1.39),Vector3(.082,.069,.6),T))
		box(bike,Vector3(.32*s,.89,-.59),Vector3(.16,.29,.78),P).rotation.x=-.35
		box(bike,Vector3(.407*s,.89,-.59),Vector3(.025,.105,.62),W).rotation.x=-.35
	border=ColorRect.new()
	border.size=Vector2(1280,720)
	border.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fx=ShaderMaterial.new()
	fx.shader=load("res://impact.gdshader")
	border.material=fx
	add_child(border)
	border.visible=false
func riding():
	border.visible=damage>0 and state=="run"
	if border.visible:border.material.set_shader_parameter("strength",damage/.48)
	bike.visible=turbo>0 and state!="menu"
	if not bike.visible:return
	bike.position=rig.position
	bike.rotation.z=lean*.65
	for wheel in wheels:wheel.rotation.x=-dist/.41
	for jet in exhaust:jet.scale.z=1.28+.37*sin(65*clock)
	body.position=Vector3(0,.951+.012*sin(phase),.045)
	body.rotation=Vector3(.49,0,lean*.65)
	head.rotation=Vector3(-.41,0,0)
	hair.rotation.x=.59
	for j in 2:
		var s=j*2-1
		legs[j][0].rotation=Vector3(-1.69,0,.41*s)
		legs[j][1].rotation.x=1.97
		feet[j].rotation.x=-.51
		arms[j][0].rotation=Vector3(-1.18,0,.34*s)
		arms[j][1].rotation=Vector3(-.78,0,0)
	cam.fov=65.
	cam.position=Vector3(rig.position.x*.43+1.12,2.52,5.15)
	cam.rotation=Vector3(-.194,.126,lean*.13)
	shadow.scale=Vector3(1.17,.028,1.62)
func streaks():
	for i in 64:
		var angle=i*2.39996
		var ray=Vector2(cos(angle)*715,sin(angle)*458)
		var t=fposmod(clock*2.65+i*.731,1.)
		var p=Vector2(640,342)+ray*(.58+.52*t)
		var color=Color([T,P,W][i%3])
		color.a=.7*sin(t*PI)
		ui.draw_line(p,p+ray*(.065+.15*t),color,1.15+2*t,true)
var demo=false
var timer=0.
var trails=[]
var jump_side=1.

const SLIDE_DURATION=1.02
func new_slide():
	if duck>.0:return
	duck=SLIDE_DURATION
	play_fx("slide")
	if jump>0:fall_speed=12
	jump=0.
func marks():
	for j in 18:
		var mark=box(self,Vector3.ZERO,Vector3(.015,.018,.25),T if j%3 else P)
		mark.visible=false
		trails.append(mark)
func skid(amount):
	for j in trails.size():
		var a=trails[j]
		a.visible=amount>.26 and rig.position.y<.2
		if not a.visible:continue
		var u=fposmod(clock*3.4+j*.385,1.)
		var side=1 if j%2 else -1
		var offset=Vector3(side*(.21+u*(.21+.19*sin(j*8.))),.038+sin(PI*u)*.125*abs(sin(j*6.7)),.045+u*1.93)
		a.position=rig.position+Basis(Vector3.UP,rig.rotation.y-PI)*offset
		a.scale=Vector3(.019,.018,.25+.33*sin(j*2.7)*.5)*amount*(1-u*.83)
		a.rotation=Vector3(-.14*cos(PI*u),rig.rotation.y-PI+.137*side,0)

func load_model():
	rig=group(self)
	var gltf=GLTFDocument.new()
	var data=GLTFState.new()
	var result=gltf.append_from_file("res://NovaNoir.glb",data)
	assert(result==OK)
	var nova=gltf.generate_scene(data)
	rig.add_child(nova)
	sk=nova.find_children("*","Skeleton3D",true,false)[0]
	for b in sk.get_bone_count():
		joints[sk.get_bone_name(b)]=b
		bind_basis[b]=sk.get_bone_global_rest(b).basis.orthonormalized()
	for item in nova.find_children("*","MeshInstance3D",true,false):
		item.extra_cull_margin=2.0
		if item.name.begins_with("Wear"):garments[str(item.name).left(6)]=item
		for surface in item.mesh.get_surface_count():
			var skin=item.mesh.surface_get_material(surface).duplicate()
			if item.name.begins_with("Wear") and not item.name.begins_with("Wear20"):
				var thread=ShaderMaterial.new()
				thread.shader=load("res://threads.gdshader")
				var edition=int(str(item.name)[5])
				thread.set_shader_parameter("edition",edition)
				thread.set_shader_parameter("piece",int(str(item.name)[4]))
				thread.set_shader_parameter("trim",Color(PALETTE[edition][1 if edition in [1,3,4] else 0]))
				thread.set_shader_parameter("fabric",skin.albedo_color)
				if int(str(item.name)[4])==2:flow_mats.append([item,thread])
				item.set_surface_override_material(surface,thread)
			elif skin.albedo_texture:
				var style=ShaderMaterial.new()
				style.shader=load("res://noir.gdshader")
				style.set_shader_parameter("skin",skin.albedo_texture)
				style.set_shader_parameter("cargo",item.name.begins_with("Wear20"))
				styles.append(style)
				flow_mats.append([item,style])
				item.set_surface_override_material(surface,style)
			else:
				skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				skin.cull_mode=BaseMaterial3D.CULL_DISABLED
				item.set_surface_override_material(surface,skin)
func girl():
	load_model()
	apply_look(equipped)
	body=group(self,Vector3(0,1.05,0))
	head=group(body)
	hair=group(head)
	for i in [-1,1]:
		var thigh=group(body,Vector3(.154*i,-.063,0))
		var calf=group(thigh)
		legs.append([thigh,calf])
		feet.append(group(calf))
		var arm=group(body)
		arms.append([arm,group(arm)])
		eyes.append(group(head))
	shadow=ball(self,Vector3(0,.016,0),Vector3(.45,.014,.31),K)
func turn_bone(key,delta):
	if not joints.has(key):return
	var b=joints[key]
	var basis=bind_basis[b]
	var local=sk.get_bone_rest(b).basis.orthonormalized()
	sk.set_bone_pose_rotation(b,(local*basis.transposed()*delta*basis).get_rotation_quaternion())
func shift_bone(key,offset):
	if not joints.has(key):return
	var b=joints[key]
	sk.set_bone_pose_position(b,sk.get_bone_rest(b).origin+bind_basis[sk.get_bone_parent(b)].transposed()*offset)
func animate_skin():
	var idle=state=="menu" and not preview
	var twist=.065*sin(phase) if not idle else 0.0
	shift_bone("Hips",body.position-Vector3.UP*1.013)
	turn_bone("Hips",body.basis*Basis(Vector3.UP,-twist))
	turn_bone("Spine",Basis(Vector3.UP,twist*.5))
	turn_bone("Chest",Basis(Vector3.UP,twist*.5))
	turn_bone("Neck",Basis.IDENTITY.slerp(head.basis,.3))
	turn_bone("Head",Basis.IDENTITY.slerp(head.basis,.7))
	turn_bone("Hair",Basis.IDENTITY.slerp(hair.basis,.48))
	for j in 2:
		var s="_R" if j==0 else "_L"
		var side=j*2-1
		turn_bone("Thigh"+s,Basis(Vector3.UP,twist)*legs[j][0].basis*Basis(Vector3.BACK,-.127*side))
		turn_bone("Calf"+s,legs[j][1].basis)
		turn_bone("Foot"+s,feet[j].basis)
		var rot=Basis(Vector3.BACK,-.625*side)
		turn_bone("Arm"+s,arms[j][0].basis*rot)
		turn_bone("Elbow"+s,rot.inverse()*arms[j][1].basis*rot)
		turn_bone("Hand"+s,Basis(Vector3.RIGHT,-.09))
		turn_bone("Cuff"+s,Basis(Vector3.RIGHT,springs[2].y*.43)*Basis(Vector3.BACK,springs[2].x*.24))
		for k in ["Locks","Fringe"]:
			turn_bone(k+s,Basis(Vector3.BACK,hair_lag.x*.56+bend.base.z*.32+.043*sin(clock*4+side))*Basis(Vector3.RIGHT,hair_lag.y*.53+bend.base.x*.23))

func street():
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("f897ce")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe5fa")
	env.ambient_light_energy=.64
	env.fog_enabled=true
	env.fog_light_color=Color("e481d0")
	env.fog_density=.009
	env.fog_sky_affect=0
	cam=Camera3D.new()
	add_child(cam)
	cam.environment=env
	cam.current=true
	cam.near=.04
	var light=DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees=Vector3(-39,-28,0)
	light.light_energy=.94
	texture3d(box(roots[0],Vector3(0,-.116,0),Vector3(10,.2,260),K),0,K)
	for i in [-1,1]:
		box(roots[0],Vector3(i*1.17,0,0),Vector3(.038,.012,230),"a667fe")
		box(roots[0],Vector3(i*3.6,0,0),Vector3(.14,.02,230),P)
		box(roots[0],Vector3(i*4.2,.19,0),Vector3(.8,.4,230),BL)
		box(roots[0],Vector3(i*3.793,.315,0),Vector3(.038,.05,230),T)
	for k in 15:
		var n=group(roots[0])
		sections[0].append(n)
		box(n,Vector3.ZERO,Vector3(7.1,.008,.024),"514377")
		for i in [-1,1]:
			box(n,Vector3(i*1.17,.01,0),Vector3(.069,.018,2),W)
			for j in 4:box(n,Vector3(i*3.6,.019,j*2-3),Vector3(.16,.02,1),K)
			var high=randf_range(6,19)
			var col=[P,T,"a667fe"][posmod(k+i,3)]
			texture3d(box(n,Vector3(i*8,high/2,0),Vector3(5.8,high,7.88),K),2,col)
			box(n,Vector3(i*5.07,high/2,3.8),Vector3(.11,high,.12),col)
			for j in int(high/1.3):
				box(n,Vector3(i*5.08,j*1.3+.82,.1),Vector3(.09,.087,6.6),"514377" if j%3 else col)
			box(n,Vector3(i*4.8,3.52,1.8),Vector3(.48,4.4,2.4),K)
			box(n,Vector3(i*4.8,3.52,3.04),Vector3(.54,4.35,.04),col)
			for j in 3:
				star(n,Vector3(i*4.8,2.44+j*1.08,3.08),.21,K)
			if k%3==0:
				box(n,Vector3(i*4.2,3,0),Vector3(.19,6,.19),BL)
				box(n,Vector3(i*4.2,3,.11),Vector3(.076,6,.05),P)
		if k%3==0:
			box(n,Vector3(0,6,0),Vector3(9,.45,.6),K)
			box(n,Vector3(0,5.92,.31),Vector3(8.9,.12,.02),T)
			for j in range(-4,5):box(n,Vector3(j,6.21,.313),Vector3(.49,.2,.04),W)
	var sun=ball(roots[0],Vector3(0,10,-109),Vector3(12,12,1),"ffd499")
const NAMES=["DISTRITO 07","FORJA SOLAR","MAR DE NUBES"]
const COLORS=[P,"ff8126","26cfff"]
const POWERS=["ESCUDO","IMÁN","MONEDAS ×2","MOTO TURBO"]
const GEMS=["47ffda","d190ff",Y,"ff7033"]
var realm=0
var roots=[]
var sections=[[],[],[]]
var paints={}
var gate_at=0.
var origin=0.
var flash=0.
var arrival=0.
var portal_row=false
var flight_v=0.
var float_time=0.
var flap=0.
var shield=0
var immune=0.
var magnet=0.
var double_time=0.
var halo=[]
var toast=""
var toast_time=0.
var wings=[]
var stage_time=0.
func texture3d(o,kind,color):
	var key=str(kind)+color
	if not paints.has(key):
		var sh=ShaderMaterial.new()
		sh.shader=load("res://surface.gdshader")
		sh.set_shader_parameter("kind",kind)
		sh.set_shader_parameter("tint",Color(color))
		paints[key]=sh
	o.material_override=paints[key]
	return o
func glow(color):
	var m=mat(color)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	return color
func sign3d(parent,text_value,pos,size,color):
	var t=Label3D.new()
	parent.add_child(t)
	t.position=pos
	t.font=font
	t.text=text_value
	t.font_size=64
	t.pixel_size=size/64.
	t.outline_size=13
	t.modulate=Color(color)
	t.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	return t
func worlds():
	for i in 3:roots.append(group(self))
	street()
	var fire=roots[1]
	texture3d(box(fire,Vector3(0,-.116,0),Vector3(26,.2,260),K),1,K)
	for i in [-1,1]:
		for x in [1.17,3.55]:
			box(fire,Vector3(x*i,.002,0),Vector3(.06,.018,220),glow("ff8126"))
	for i in 12:
		var bead=ball(self,Vector3.ZERO,Vector3(.048,.048,.048),T)
		bead.visible=false
		halo.append(bead)
	var sky=roots[2]
	var backdrop=box(sky,Vector3(-26,5,-4),Vector3(.13,46,81),W)
	texture3d(backdrop,6,W)
	var rng2=RandomNumberGenerator.new()
	rng2.seed=3219
	for k in 15:
		var n=group(fire)
		sections[1].append(n)
		for i in [-1,1]:
			for j in 3:
				var tall=rng2.randf_range(3.,16.)
				var rock=box(n,Vector3(i*(6.9+j*2.7),tall*.34,j*2.4-2),Vector3(3.75,tall,4.2),K)
				texture3d(rock,4,K)
				rock.rotation.z=-i*rng2.randf_range(.04,.33)
				rock.rotation.y=rng2.randf_range(-.45,.45)
			box(n,Vector3(3.72*i,.18,0),Vector3(.21,.36,7.99),BL)
			for j in 4:
				box(n,Vector3(i*3.72,.38,j*2.-3),Vector3(.2,.07,1.32),Y)
				var crystal=box(n,Vector3(i*rng2.randf_range(4.1,5.1),rng2.randf_range(.1,2.),j*2-3),Vector3(.27,rng2.randf_range(.72,2.),.29),glow("ff6322"))
				crystal.rotation.z=-i*.32
				crystal.rotation.y=.78
			for j in 5:
				star(n,Vector3(i*rng2.randf_range(3.9,5.4),rng2.randf_range(.7,7.),rng2.randf_range(-4.,4.)),.068,Y)
		if k%3==0:
			for i in [-1,1]:
				box(n,Vector3(4.2*i,3,0),Vector3(.63,6,.58),K)
				box(n,Vector3(4.2*i,3,.32),Vector3(.22,6,.07),Y)
			box(n,Vector3(0,6.1,0),Vector3(9,.41,.62),K)
			texture3d(box(n,Vector3(0,6.11,.34),Vector3(8.7,.32,.044),K),5,COLORS[1])
		var cloud=group(sky)
		sections[2].append(cloud)
		var height=rng2.randf_range(1.,11.)
		var depth=rng2.randf_range(-19.,-8.)
		for j in 5:
			ball(cloud,Vector3(depth,height+.31*sin(j),j*1.25),Vector3(1.,rng2.randf_range(.53,1.35),1.85),glow("d4eaff"))
		for j in 4:
			ball(cloud,Vector3(-2,-.54,j*2),Vector3(4.,rng2.randf_range(.61,1.45),2.1),glow("a4ddff"))
		if k%2==0:
			var isle=group(cloud,Vector3(-6,2.1+(k%4)*2.8,0))
			ball(isle,Vector3.ZERO,Vector3(1.,.55,1.75),"4769ac")
			ball(isle,Vector3(0,.35,0),Vector3(1.,.23,1.73),glow("75e9d8"))
			for j in 3:
				var tree=Vector3(0,.58,j*.76-.8)
				box(isle,tree,Vector3(.15,1.42,.15),BL)
				ball(isle,tree+Vector3.UP*(.83+.31*sin(j*3.6)),Vector3(.53,.71,.64),glow("ff9cce"))
	for i in [-1,1]:
		var wing=group(self)
		wings.append(wing)
		for j in 4:
			var feather=box(wing,Vector3(i*.03*j,.28-.112*j,.48-.05*j),Vector3(.105,.114,1.52-.206*j),W if j%2==0 else T)
			feather.rotation.x=-.48+.134*j
			feather.rotation.y=i*.33
		wing.visible=false
	show_world(0)
func show_world(idx):
	realm=idx
	for i in 3:roots[i].visible=i==realm
	cam.environment.background_color=Color(["f897ce","ff7637","a2ddff"][idx])
	cam.environment.fog_light_color=Color(["b675c8","ff6322","8bccff"][idx])
	cam.environment.fog_density=[.006,.012,.001][idx]
func layout(d):
	if state!="menu":d+=scenery_offset
	for k in 15:
		var part=sections[realm][k]
		part.position.z=fposmod((d if realm!=2 else d*.36)-k*8+104,120)-104
		if realm==2:part.position.z=fposmod(d*.36-k*8+60,120)-60
	for key in paints:
		if key[0] in ["0","1"]:paints[key].set_shader_parameter("travel",d)
func portal(l,z,dest):
	var n=group(self,Vector3(l*2.34,0,-z))
	var color=glow(COLORS[dest])
	objects.append({"n":n,"k":10,"l":l,"to":dest})
	var disk=box(n,Vector3(0,1.66,0),Vector3(2.28,3.51,.045),color)
	texture3d(disk,3,color)
	for i in 28:
		var a=TAU*i/28
		var seg=box(n,Vector3(1.079*cos(a),1.7+1.664*sin(a),.068),Vector3(.109,.39,.175),W if i%7==0 else color)
		seg.rotation.z=atan2(1.079*sin(a),1.664*cos(a))
	sign3d(n,["CITY","LAVA","VUELO"][dest],Vector3(0,3.86,0),.48,color)
	sign3d(n,["07","▲","✦"][dest],Vector3(0,1.71,.19),.8,W)
func pickup(l,z,p,h=1.):
	var n=group(self,Vector3(l*2.34,h,-z))
	objects.append({"n":n,"k":7,"l":l,"power":p,"y":h})
	for j in 6:
		var a=j*TAU/6.
		var v=Vector3(.0,sin(a)*.59,cos(a)*.59) if realm==2 else Vector3(cos(a)*.59,sin(a)*.59,0)
		ball(n,v,Vector3.ONE*.044,glow(GEMS[p]))
func blade(l,z,k):
	var n=group(self,Vector3(l*2.34,0,-z))
	var center=group(n,Vector3(0,.37 if k==1 else 2.21,0))
	objects.append({"n":n,"k":k,"l":l,"rotor":center})
	var r=.565 if k==1 else .89
	for j in 10:
		var a=TAU*j/10
		box(center,Vector3(cos(a)*r*.81,sin(a)*r*.81,0),Vector3(r*.49,r*.38,.16),glow("ff7824")).rotation.z=a+.62
	ball(center,Vector3.ZERO,Vector3(r*.88,r*.88,.185),K)
	ball(center,Vector3.ZERO,Vector3(.175,.175,.21),Y)
	if k==2:box(n,Vector3(0,4.31,0),Vector3(.125,3.,.12),BL)
	sign3d(n,"↑" if k==1 else "↓",Vector3(0,1.29 if k==1 else 2.21,.28),.57,W)
func sky_gate(z,h):
	var n=group(self,Vector3(0,0,-z))
	objects.append({"n":n,"l":0,"k":9,"y":h})
	for side in [-1,1]:
		var edge=h+side*2.18
		var pillar=box(n,Vector3(0,edge+side*5.,0),Vector3(1.84,10.,1.16),BL)
		texture3d(pillar,7,"5756ba")
		box(n,Vector3(0,edge,0),Vector3(2.14,.28,1.61),K)
		box(n,Vector3(0,edge+.07*side,0),Vector3(2.2,.102,1.66),T)
		for j in [-1,0,1]:
			box(n,Vector3(1.,edge+.52*side,j*.32),Vector3(.15,.43,.144),Y).rotation.x=.54


func make_obj(l,z,k):
	var n=group(self,Vector3(l*2.34,0,-z))
	objects.append({"n":n,"k":k,"l":l})
	match k:
		0:
			n.position.y=.99
			ball(n,Vector3.ZERO,Vector3(.287,.287,.089),Y)
			ball(n,Vector3(0,0,.048),Vector3(.221,.221,.067),K)
			star(n,Vector3(0,0,.117),.18,Y)
		1:
			box(n,Vector3(0,.456,0),Vector3(1.95,.912,.49),K)
			texture3d(box(n,Vector3(0,.49,.25),Vector3(1.87,.74,.03),P),5,P)
			for i in [-1,1]:box(n,Vector3(i*.27,.49,.28),Vector3(.74,.138,.049),W).rotation.z=-i*.61
		2:
			for i in [-1,1]:box(n,Vector3(i*1.02,1.69,0),Vector3(.12,3.38,.29),T)
			box(n,Vector3(0,2.34,0),Vector3(2.07,2.02,.47),K)
			texture3d(box(n,Vector3(0,2.34,.25),Vector3(1.9,1.86,.04),T),5,T)
			for i in [-1,1]:
				for j in 2:box(n,Vector3(i*.28,2.01+j*.61,.29),Vector3(.75,.16,.04),K).rotation.z=i*.65
		3:
			texture3d(box(n,Vector3(0,1.83,0),Vector3(2.03,3.66,1.54),BL),5,"443868")
			for i in [-1,1]:
				box(n,Vector3(i*.93,1.83,.78),Vector3(.086,3.6,.04),P)
				box(n,Vector3(0,1.84,.79),Vector3(.15,2,.07),P).rotation.z=i*.69
		4:
			box(n,Vector3(0,.78,0),Vector3(1.91,.86,3.26),K)
			box(n,Vector3(0,.91,.08),Vector3(1.99,.43,3.28),P)
			box(n,Vector3(0,1.37,-.27),Vector3(1.67,.67,1.97),BL)
			box(n,Vector3(0,1.44,.733),Vector3(1.58,.44,.03),K)
			box(n,Vector3(0,1.71,-.27),Vector3(1.73,.08,2),P)
			box(n,Vector3(0,.77,1.73),Vector3(.8,.17,.036),BL)
			for j in 3:box(n,Vector3(0,.716+j*.053,1.758),Vector3(.75,.018,.036),K)
			for i in [-1,1]:box(n,Vector3(1.02*i,1.25,.78),Vector3(.29,.135,.19),P)
			box(n,Vector3(0,.49,1.67),Vector3(1.78,.086,.036),T)
			for i in [-1,1]:
				box(n,Vector3(i*.61,.96,1.734),Vector3(.6,.192,.052),W)
				for j in [-1,1]:ball(n,Vector3(i*.89,.41,j*1.028),Vector3(.17,.395,.395),K)
func start():
	demo=false
	preview=false
	spin=0
	previous=Vector3.ZERO
	lean=0
	landing=0
	fall_speed=0
	for o in objects:o.n.queue_free()
	objects.clear()
	state="run"
	dist=0
	wave=0
	coins=0
	next=34
	target=0
	duck=0
	jump=0
	phase=0
	rig.position=Vector3.ZERO
	rig.rotation.y=PI
	why=""
	shield=0
	magnet=0
	double_time=0
	immune=0
	flash=0
	arrival=0
	toast_time=0
	begin_stage(0)
var last_open=[-1,-1,-1]
var last_bonus=[-1,-1,-1]
var prize_order=[]
var last_kind=-1
var high_gate=5.
var next_prize=0
var motif=0
var scenery_offset=0.
func varied(limit,prev):
	var n=rng.randi_range(0,limit-1)
	if n==prev:n=(n+rng.randi_range(1,limit-1))%limit
	return n
func setup_variation():
	scenery_offset=float(rng.randi_range(0,14))*8.
	var first=varied(3 if realm==2 else 4,last_bonus[realm])
	last_bonus[realm]=first
	prize_order=[first]
	var others=[0,1,2]
	others.erase(first)
	while others:prize_order.append(others.pop_at(rng.randi_range(0,others.size()-1)))
	next_prize=rng.randi_range(1,2) if realm==2 else 0
	last_kind=-1
	motif=varied(3,last_open[realm])
	last_open[realm]=motif
	high_gate=5.
func spawn_wave():
	var z=next-dist
	if realm==2:
		var step=rng.randf_range(.66,1.87)
		var side=1 if rng.randf()<.5 else -1
		if wave==0:high_gate=4.25+.75*motif
		else:
			if high_gate+step*side>7.1 or high_gate+step*side<3.1:side=-side
			high_gate=clampf(high_gate+step*side,3.1,7.1)
		sky_gate(z,high_gate)
		for j in rng.randi_range(3,5):
			make_obj(0,z-j*1.35,0)
			objects.back().n.position.y=high_gate
			objects.back().n.rotation.y=PI/2
		if wave==next_prize and next<gate_at-(36. if realm==2 else 72.):
			pickup(0,z+2.7,prize_order.pop_front() if prize_order else rng.randi_range(0,2),high_gate)
			next_prize+=rng.randi_range(5,7)
		next+=rng.randf_range(11.9,14.4)
	else:
		var k=motif+1 if wave==0 else 1+varied(4 if realm==0 else 3,last_kind-1)
		last_kind=k
		var safe=rng.randi_range(-1,1)
		var lanes=[-1,0,1]
		lanes.erase(safe)
		if rng.randf()<.5:lanes.reverse()
		if k<3 and rng.randf()<(0.45 if realm==0 else .63):
			lanes.append(safe)
		elif rng.randf()<.43:lanes.pop_back()
		# Moving cars appear alone to keep adjacent lanes clear.
		if k==4:lanes.resize(1)
		for lane in lanes:
			if realm==1 and k<3:blade(lane,z,k)
			else:make_obj(lane,z,k)
		var trail=safe if k>=3 or rng.randf()<.65 else lanes[0]
		for j in rng.randi_range(4,6):
			make_obj(trail,z-12.5+j*2.15,0)
		if wave==next_prize and next<gate_at-(36. if realm==2 else 72.):
			pickup(rng.randi_range(-1,1),z+rng.randf_range(6.7,9.3),prize_order.pop_front() if prize_order else rng.randi_range(0,2))
			next_prize+=rng.randi_range(4,5)
		var spacing=rng.randf_range(24.,32.)
		if k==4:spacing+=3.
		next+=maxf(spacing,minf(23.,13.+next*.013)*1.32)
	wave+=1
func begin_stage(id):
	reset_flow()
	turbo=0.
	damage=0.
	for o in objects:o.n.queue_free()
	objects.clear()
	show_world(id)
	setup_variation()
	save_shop()
	switch_song()
	origin=dist
	stage_time=0.
	portal_row=false
	gate_at=dist+[rng.randf_range(355.,420.),rng.randf_range(370.,435.),rng.randf_range(190.,230.)][id]
	wave=0
	next=dist+(rng.randf_range(16.,18.) if id==2 else rng.randf_range(29.,36.))
	flight_v=0.
	float_time=1.02 if id==2 else 0.
	flap=0.
	target=0
	lean=0.
	jump=0.
	duck=0.
	landing=0.
	fall_speed=0.
	rig.position=Vector3(0,3.9 if id==2 else 0,0)
	why=""
	if id!=2:
		var trail=rng.randi_range(-1,1)
		for j in 4:make_obj(trail,4+j*2,0)
	if dist>0:
		flash=.41
		arrival=1.65
		play_fx("portal")
func message(t):
	toast=t
	toast_time=1.25
func get_power(p):
	if p==0:shield=1+levels[0]
	if p==1:magnet=10.+4*levels[1]
	if p==2:double_time=10.+4*levels[2]
	if p==3 and realm!=2:
		turbo=5.+levels[3]
		jump=0
		duck=0
		fall_speed=0
		rig.position.y=0
		play_fx("motor")
	message(POWERS[p])
	play_fx("bonus")
func hit(reason):
	if turbo>0 or immune>0:return
	if shield:
		shield-=1
		damage=.48
		immune=1.46
		message("ESCUDO USADO")
		play_fx("block")
		return
	state="over"
	play_fx("hit")
	why=reason
	record=maxi(record,int(dist)+10*coins)
	var f=FileAccess.open("user://record",FileAccess.WRITE)
	if f:f.store_32(record)
func beat_wings():
	flight_v=6.9
	float_time=0
	flap=.32
	play_fx("wing")
func tick(dt):
	var speed=7.55 if realm==2 else minf(23.,13.+dist*.013)
	damage=maxf(0.,damage-dt)
	if turbo>0:
		turbo=maxf(0.,turbo-dt)
		speed=lerpf(speed,37.,smoothstep(0.,.68,turbo))
		if turbo==0:immune=maxf(immune,.89)
	dist+=speed*dt
	stage_time+=dt
	phase+=dt*(10.3+speed*.21)
	toast_time=maxf(0,toast_time-dt)
	flash=maxf(0,flash-dt)
	arrival=maxf(0,arrival-dt)
	immune=maxf(0,immune-dt)
	magnet=maxf(0,magnet-dt)
	double_time=maxf(0,double_time-dt)
	if realm==2:
		float_time=maxf(0,float_time-dt)
		flap=maxf(0,flap-dt)
		if float_time<=0:
			flight_v=maxf(-9.,flight_v-17.5*dt)
			rig.position.y+=dt*flight_v
		if rig.position.y<-.31 or rig.position.y>8.38:
			hit("Mantén el vuelo entre las nubes")
			rig.position.y=clampf(rig.position.y,.34,7.89)
			flight_v=5.7 if rig.position.y<1. else -2.
			if state=="over":return
	else:
		rig.position.x=move_toward(rig.position.x,target*2.34,dt*15.3)
		lean=lerpf(lean,(target*2.34-rig.position.x)*.119,1-exp(-16*dt))
		landing=maxf(0,landing-dt)
		var was_air=jump>0
		duck=maxf(0,duck-dt)
		jump=maxf(0,jump-dt)
		if was_air and jump==0:landing=.21
		var u=jump/.88
		if fall_speed>0:
			rig.position.y=maxf(0,rig.position.y-dt*fall_speed)
			if rig.position.y<=0:
				fall_speed=0
				landing=.21
		else:rig.position.y=6.76*u*(1-u)
	while next-dist<68 and next<gate_at-19:spawn_wave()
	var left=gate_at-dist
	if not portal_row and left<55.:
		portal_row=true
		if realm==2:
			portal(0,left,0)
			var gate=objects.back().n
			gate.rotation.y=PI/2
			gate.scale=Vector3(1.7,3.,1.)
		else:
			for l in [-1,0,1]:portal(l,left,[1,2,0][l+1])
	if left<=0:
		begin_stage(0 if realm==2 else [1,2,0][clampi(roundi(rig.position.x/2.34),-1,1)+1])
		return
	why=""
	var nearest=36.0
	for o in objects.duplicate():
		var n=o.n
		var k=o.k
		n.position.z+=dt*(speed+(7 if k==4 and n.position.z> -28 else 0))
		var z=-n.position.z
		if k==10:continue
		if o.has("rotor"):o.rotor.rotation.z+=dt*4.8
		if k==7:
			n.position.y=o.y+sin(clock*4)*.105
			if realm==2:n.rotation.x=clock*2.
			else:n.rotation.z=clock*2.
		var lateral=absf(rig.position.x-n.position.x)
		if k==0:
			n.rotation.y=(PI/2 if realm==2 else 0.)+sin(clock*5+z*.15)*.64
			if magnet>0 and z<6. and z>0.:
				n.position.x=lerpf(n.position.x,rig.position.x,1.-exp(-dt*17.))
				n.position.y=lerpf(n.position.y,rig.position.y+1.,1.-exp(-dt*17.))
		if turbo>0 and k in [1,2,3,4] and lateral<1.17 and z<1.48 and z> -1.:
			n.queue_free()
			objects.erase(o)
			play_fx("break")
			continue
		if turbo<=0 and k in [1,2,3,4] and z>0 and z<nearest and (k==4 or lateral<1.1):
			nearest=z
			why=["","↑    SALTA","↓    DESLÍZATE","←    ESQUIVA    →","!   COCHE   •   "+["IZQUIERDA","CENTRO","DERECHA"][o.l+1]][k]
		if k==9 and absf(z)<.59 and absf(rig.position.y+1.1-o.y)>1.56:
			hit("Vuela por el hueco entre las torres")
			if state=="over":return
		elif k in [0,7] and absf(z)<.97:
			if (k==0 and magnet>0) or (lateral<1.17 and (realm!=2 or absf(rig.position.y+1.1-n.position.y)<1.25)):
				if k==0:
					var pay=2 if double_time>0 else 1
					coins+=pay
					wallet+=pay
					save_shop()
					delight=1.0
					play_fx("coin")
				else:get_power(o.power)
				n.queue_free()
				objects.erase(o)
		elif k in [1,2,3,4] and lateral<1.14 and absf(z)<(1.88 if k==4 else .68):
			if k>=3 or (k==1 and rig.position.y<.76) or (k==2 and duck<=0):
				hit(["","Salta por encima","Deslízate por debajo","Cambia de carril ante la X","Esquiva los coches de frente"][k])
				if state=="over":return
				n.queue_free()
				objects.erase(o)
		elif z < -9:
			n.queue_free()
			objects.erase(o)
	if realm==2:
		if stage_time<4.:why="ESPACIO  /  CLIC    •    ALETEAR"
		elif left<15.:why="REGRESO AL DISTRITO"
	elif left<maxf(24.,speed*1.35):
		why="←   "+NAMES[[1,2,0][target+1]]+"   →"


var feet=[]
var lean=0.0
var landing=0.0
var hair_lag=Vector3.ZERO
var fall_speed=0.0
func pose():
	var idle=state=="menu" and not preview
	var stride=sin(phase)
	var tilt=lean if not idle else 0.0
	var progress=clampf(1.-jump/.88,0.,1.)
	var air=smoothstep(0.,.19,progress)*(1.-smoothstep(.74,1.,progress))
	var tuck=sin(PI*progress)
	var passing=smoothstep(.33,.96,progress)
	var flight_pitch=.12+.14*cos(PI*progress)
	var enter=smoothstep(0.,.175,SLIDE_DURATION-duck)
	var slide=smoothstep(.0,.204,duck)*enter
	
	var rush=(1.-smoothstep(.0,8.,dist)) if state=="run" else 0.
	var greet=sin(PI*clampf((fposmod(clock,8.)-.3)/1.9,0.,1.)) if idle else 0.
	var bank=clampf(lean*5.2,-1.,1.) if not idle else 0.
	var launch=jump_side*(1.-1.53*passing)
	var slide_y=.244
	var impact=sin(PI*landing/.21)*.094
	var breath=sin(clock*2.35)
	var bounce=lerpf(.042*(1-cos(2*phase)),.026*tuck,air)
	body.position.y=lerpf(1.02+.005*breath if idle else .998+bounce-impact-.065*rush,slide_y,slide)
	body.position.x=.017*breath if idle else .027*cos(phase)
	body.rotation=Vector3(.008*breath if idle else .153+.034*cos(2*phase)+impact,.062*sin(clock*1.35) if idle else stride*.134,tilt+.026*cos(phase) if not idle else -.022)
	body.rotation=body.rotation.lerp(Vector3(flight_pitch,jump_side*(.15-.31*passing),tilt+.046*jump_side*sin(TAU*progress)),air)
	body.rotation=body.rotation.lerp(Vector3(-.875,.439,-.051),slide)
	body.rotation.x+=(rush*.208+absf(bank)*.06)*(1.-slide)
	body.rotation.y+=.21*bank*(1.-slide)
	body.position.z=.087*slide
	head.rotation=Vector3(-.109+.024*sin(phase*2)-.45*slide if not idle else -.014+.023*breath,.221+.047*sin(clock*1.2) if idle else -body.rotation.y*.82,-.056+.028*sin(clock*1.65) if idle else -.51*tilt)
	head.rotation=head.rotation.lerp(Vector3(.763,-.19,.024),slide)
	head.rotation.z+=.105*greet
	head.rotation.y-=.123*bank
	var blink=minf(absf(fposmod(clock,4.35)-2.34),absf(fposmod(clock,7.23)-5.34))
	for eye in eyes:eye.scale.y=.073+.927*smoothstep(.009,.099,blink)
	hair.rotation.x=.025*sin(clock*2) if idle else .22+.045*sin(2*phase-.6)+.29*air-.33*slide
	hair.rotation.z=.034*sin(clock*3) if idle else stride*.08
	for j in 2:
		var i=j*2-1
		var a=arms[j]
		var l=legs[j]
		var angle=phase+j*PI
		var cycle=fposmod(angle+.98,TAU)/TAU
		var swing=clampf((cycle-.31)/.69,0,1)
		var lift=sin(PI*swing)
		var z=.324-.649*cycle/.31 if cycle<.31 else -.325*cos(TAU*swing*.5)-.206*sin(TAU*swing)
		var y=.101+lift*lift*(.358+.164*cos(PI*swing))
		if idle:
			z=i*.082
			y=.101
		z=lerpf(z,.882 if j==0 else .474,slide)
		y=lerpf(y,.122 if j==0 else .133,slide)+.057*sin(slide*PI)
		var hip=body.transform*l[0].position
		var ankle_y=maxf(.062,hip.y-y)
		var length=clampf(sqrt(ankle_y*ankle_y+z*z),.13,.895)
		var knee=acos(clampf((length*length-.478*.478-.418*.418)/(2*.478*.418),-1,1))
		var thigh=-atan2(z,ankle_y)-atan2(.418*sin(knee),.478+.418*cos(knee))-body.rotation.x
		var kick=sin(PI*swing)*(.84+.56*cos(PI*swing)) if not idle else 0.0
		# Swing through the apex, then extend the leading foot for touchdown.
		var lead=i*jump_side
		var split=lead*(.81-1.22*passing)
		var airborne_thigh=-.26-.47*tuck+split-.16*cos(PI*progress)
		var airborne_knee=.41+.88*tuck+lead*(.24-.49*passing)
		var ankle=.17-.36*tuck+.17*lead*cos(PI*progress)
		l[0].rotation=Vector3(lerpf(thigh,airborne_thigh,air),.12*i*slide,i*lerpf(.072 if idle else -.041,.095,slide)+i*.115*air)
		l[1].rotation.x=lerpf(knee,airborne_knee,air)
		feet[j].rotation.x=lerpf(lerpf(kick-thigh-knee-body.rotation.x,ankle,air),.61 if j==0 else .36,slide)
		var drive=sin(angle-.18)
		a[0].rotation=Vector3(.06+.021*breath if idle else lerpf(.44-.84*drive,.66,slide),0,i*(.206+.021*breath if idle else .193+.28*air+.045*drive))
		a[1].rotation.x=-.19 if idle else lerpf(-1.264+.178*sin(angle-.54),-.46,slide)
		var lift_arm=air*(.18+.48*tuck)
		a[1].rotation.x=lerpf(a[1].rotation.x,-1.03+.31*passing+.17*lead*cos(PI*progress),air)
		a[0].rotation.x=lerpf(a[0].rotation.x,.26-i*launch*.79-.21*tuck,air)
		a[0].rotation.z+=i*(lift_arm*.39+maxf(0,bank*i)*.56)
		if j==0 and idle:
			a[0].rotation.z-=1.29*greet
			a[1].rotation.z=-1.42*greet+sin(clock*14.)*.276*greet
			a[1].rotation.x-=.4*greet
		else:a[1].rotation.z=0.
		a[0].rotation=a[0].rotation.lerp(Vector3(1.645,0,-.35) if j==0 else Vector3(-.32,0,.49),slide)
		a[1].rotation=a[1].rotation.lerp(Vector3(-.213,0,0) if j==0 else Vector3(-.53,0,0),slide)
	shadow.position.x=rig.position.x
	shadow.scale.x=.9-.17*rig.position.y+.22*slide
	shadow.scale.z=.62+slide*.71

	if state=="menu":
		rig.rotation.y=-.24+spin
		cam.fov=32
		cam.position=Vector3(-.584,1.742,2.86)
		cam.rotation=Vector3(-.057,0,0)
		if portrait and not preview:
			cam.position=Vector3(-.337,1.981,1.645)
			cam.rotation.x=-.034
		if preview:
			cam.position=Vector3(-1.11,1.075,5.55)
			cam.rotation.x=-.044
			if demo:
				rig.rotation.y=1.22
				cam.position=Vector3(-1.07,1.12,5.43)
	else:
		cam.fov=58+slide*3.
		cam.position=Vector3(rig.position.x*.37-.65*slide,4.12-.93*slide,6.42-.72*slide)
		cam.rotation=Vector3(-.319+.037*slide,-.09*slide,.025*bank+.021*slide)
	if shopping:
		cam.position=Vector3(-1.06,1.14,4.41)
		cam.rotation.x=0
	skid(slide)
	for k in halo.size():
		var bead=halo[k]
		bead.visible=state!="menu" and (shield or immune>0)
		var a=clock*2.7+TAU*k/12.
		bead.position=rig.position+Vector3(.78*cos(a),.77+.225*sin(2*a)-slide*.37,.78*sin(a))
		bead.scale=Vector3.ONE*(.079 if immune<=0 else .13)
	shadow.visible=realm!=2
	for wing in wings:wing.visible=realm==2
	if realm==2:
		cam.position=Vector3(11.45,5.1,-4.55)
		cam.rotation=Vector3(0,PI/2,0)
		cam.fov=53.
		body.position=Vector3(0,1.09,0)
		body.rotation=Vector3(.65-flight_v*.032,0,0)
		head.rotation=Vector3(-.44,0,0)
		hair.rotation.x=.65
		for j in 2:
			var side=j*2-1
			arms[j][0].rotation=Vector3(-.29,0,side*(1.09+flap*1.45))
			arms[j][1].rotation=Vector3(-.39,0,0)
			legs[j][0].rotation.x=.19+side*.33
			legs[j][1].rotation.x=.58+side*.21
			wings[j].position=rig.position+Vector3(.18*side,1.38,.13)
			wings[j].rotation.y=.68*side
			wings[j].rotation.x=-.38+flap*3.1+.19*side+.14*sin(clock*5)

var font=SystemFont.new()
func rect(x,y,w,h,col):
	ui.draw_rect(Rect2(x,y,w,h),Color(col))
func label(t,x,y,size,col=W):
	ui.draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(col))
func title(t,x,y,size,col):
	ui.draw_set_transform(Vector2(x,y),-.062,Vector2.ONE)
	ui.draw_string_outline(font,Vector2(7,8),t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,19,Color(K))
	ui.draw_string_outline(font,Vector2.ZERO,t,HORIZONTAL_ALIGNMENT_LEFT,-1,size,15,Color(K))
	label(t,0,0,size,col)
	ui.draw_set_transform(Vector2.ZERO)
func icon_poly(coords,color):
	var pts=PackedVector2Array()
	for i in range(0,coords.size(),2):pts.append(Vector2(coords[i],coords[i+1]))
	ui.draw_colored_polygon(pts,Color(color))
func icon_coin(x,y,r):
	var center=Vector2(x,y)
	ui.draw_circle(center,r+1.6,Color(K),true,-1,true)
	ui.draw_circle(center,r,Color("ff9422"),true,-1,true)
	ui.draw_circle(center+Vector2(0,-1),r-1.6,Color("ffeb63"),true,-1,true)
	ui.draw_circle(center+Vector2(0,-1),r*.66,Color("e67a14"),true,-1,true)
	icon_poly([x,y-8,x+2,y-3,x+6,y-1,x+2,y+1,x,y+6,x-2,y+1,x-6,y-1,x-2,y-3],W)
func icon(p,center,r,remain=1.):
	ui.draw_set_transform(center,0,Vector2.ONE*r/24.)
	var hue=Color(GEMS[p])
	ui.draw_circle(Vector2.ZERO,25.5,Color(K),true,-1,true)
	ui.draw_circle(Vector2.ZERO,23.5,Color("251c40"),true,-1,true)
	ui.draw_arc(Vector2.ZERO,22.7,0,TAU,64,Color("54426a"),2.8,true)
	ui.draw_arc(Vector2.ZERO,22.7,-PI/2,-PI/2+TAU*remain,64,hue,2.9,true)
	if p==0:
		icon_poly([-14,-10,0,-16,14,-10,13,2,9,10,0,17,-9,10,-13,2],W)
		icon_poly([-12,-9,0,-14,12,-9,11,2,7,9,0,14,-7,9,-11,2],T)
		icon_poly([0,-14,12,-9,11,2,7,9,0,14],"00a9b5")
		ui.draw_polyline(PackedVector2Array([Vector2(-7,-1),Vector2(-2,4),Vector2(7,-6)]),Color(K),3.7,true)
	elif p==1:
		ui.draw_arc(Vector2(0,2),9,0,PI,40,Color(GEMS[1]),8,true)
		for side in [-1,1]:
			ui.draw_rect(Rect2(9*side-4,-6,8,9),hue)
			ui.draw_rect(Rect2(9*side-4,-14,8,6),Color(W))
		icon_poly([2,-15,-4,-5,0,-5,-2,2,5,-8,1,-8],Y)
	elif p==3:
		for x in [-10,10]:ui.draw_arc(Vector2(x,6),5,0,TAU,24,Color(W),3.,true)
		icon_poly([-16,-5,-7,-5,-1,-9,6,-9,11,0,1,5,-4,5],GEMS[3])
		ui.draw_line(Vector2(4,-13),Vector2(11,6),Color(W),2.6,true)
		ui.draw_line(Vector2(5,-12),Vector2(-1,-12),Color(W),2.6,true)
	else:
		icon_coin(-5,-4,11.4)
		icon_coin(6,5,11.4)
	ui.draw_set_transform(Vector2.ZERO)
func power_hud():
	if state=="run":
		for o in objects:
			if o.k!=7:continue
			var pos=o.n.position
			if cam.is_position_behind(pos) or pos.z>1.:continue
			var where=cam.unproject_position(pos)
			var radius=clampf(359./cam.position.distance_to(pos),11.,46.)
			if realm==2:radius=31.
			if realm!=2 and pos.z> -6.:where.y-=smoothstep(-6.,0.,pos.z)*88.
			icon(o.power,where,radius)
	var x=57.
	for p in 4:
		var remain=[1. if shield else 0.,magnet/(10.+4*levels[1]),double_time/(10.+4*levels[2]),turbo/(5.+levels[3])][p]
		if remain<=0:continue
		var point=Vector2(x,157)
		icon(p,point,24.,remain)
		if p==0:
			for j in shield:rect(x-6*shield+j*12+1,188,10,5,GEMS[p])
		else:
			rect(x-21,188,42,5,K)
			rect(x-20,189,40*remain,3,GEMS[p])
		x+=67.
	if toast_time>0 and state=="run":
		var point=Vector2(640,189) if turbo>0 else Vector2(640,515)
		var pulse=1.-toast_time/1.25
		if pulse<.68:
			var kind=POWERS.find(toast)
			var used=kind<0
			if used:kind=0
			var color=Color(P if used else GEMS[kind])
			color.a=1.-pulse/.69
			ui.draw_arc(point,25.+pulse*61.,0,TAU,64,color,3.,true)
			icon(kind,point,23.+6.*sin(pulse*PI/.68))
			if used:ui.draw_line(point-Vector2(19,19),point+Vector2(19,19),Color(P),5,true)


func hud():
	if shopping:
		shop_hud()
		return
	if state=="menu":
		ui.draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(713,0),Vector2(548,720),Vector2(0,720)]),Color("ffdbef"))
		for j in 17:
			for i in 16:
				if (i+j)%2==0 and i*44<652-j*10:rect(i*44,j*44,44,44,"ffc4e3")
		rect(67,78,328,42,K)
		label("D I S T R I T O    0 7    /    3 D",80,107,19)
		title("INK",60,298,186,W)
		title("RUSH",64,442,144,P)
		rect(73,513,411,83,K)
		rect(65,506,220,80,T)
		label("CORRER",85,558,36,K)
		rect(292,506,183,80,P)
		label("T  TIENDA",311,555,26)
		label("V  Modelo     C  Zoom     D  Deslizar",69,483,18,K)
		icon_coin(435,99,17)
		label(str(wallet),462,108,25,K)
		rect(735,633,425,57,K)
		ui.draw_string(font,Vector2(735,671),"NOVA NOIR" if worn_set()<=0 else "NOVA NOIR   /   "+LOOKS[worn_set()],HORIZONTAL_ALIGNMENT_CENTER,425,24,Color(T))
		label("PORTALES",67,629,17,K)
		for i in 3:
			rect(185+i*103,607,99,30,COLORS[[1,2,0][i]])
			label(["LAVA","VUELO","CITY"][i],198+i*103,629,17,K)
		label("← →  Carril     ↑  Salto     ↓  Deslizar",67,672,20,K)
	else:
		if turbo>0 and state=="run":streaks()
		rect(32,27,257,90,K)
		rect(32,27,7,90,P)
		label("%06d" % (int(dist)+coins*10),52,77,43)
		label(str(int(dist))+" m",55,104,19,T)
		label("× "+str(coins),185,104,20,Y)
		rect(417,24,446,55,K)
		ui.draw_string(font,Vector2(417,57),NAMES[realm],HORIZONTAL_ALIGNMENT_CENTER,446,22,Color(COLORS[realm]))
		rect(427,68,426,5,BL)
		rect(427,68,426*clampf((dist-origin)/maxf(1,gate_at-origin),0,1),5,COLORS[realm])
		power_hud()
		if state=="run" and flash>0:
			rect(0,0,1280,720,COLORS[realm]+("%02x"%int(215*flash/.41)))
		if state=="run" and arrival>0:
			rect(412,549,456,62,K)
			ui.draw_string(font,Vector2(412,591),["CARRERA","SALTAR Y DESLIZAR","PULSA PARA VOLAR"][realm],HORIZONTAL_ALIGNMENT_CENTER,456,24,Color(COLORS[realm]))
		if state=="run" and why!="":
			rect(424,93,432,45,K)
			ui.draw_string(font,Vector2(424,125),why,HORIZONTAL_ALIGNMENT_CENTER,432,24,Color(Y if "COCHE" in why else W))
		if state in ["pause","over"]:
			rect(0,0,1280,720,"100d2099")
			rect(348,189,606,372,P)
			rect(338,179,606,372,K)
			title("PAUSA" if state=="pause" else "¡CHOQUE!",392,299,76,W)
			label(why if state=="over" else NAMES[realm],386,350,24,T)
			label("RÉCORD   "+str(record),386,395,24)
			icon_coin(739,386,14)
			label(str(wallet),762,395,23,Y)
			if state=="over":label("T   TIENDA",766,527,19,T)
			rect(386,422,503,64,T)
			label("INTRO    /    "+("CONTINUAR" if state=="pause" else "REINTENTAR"),429,465,28,K)
			label("ESC    Volver a la portada",389,527,19)
	rect(960,26,300,42,K)
	label("M   "+("SIN AUDIO" if muted else TRACKS[realm])+"    /    "+("P" if state!="menu" else "F11"),975,55,17,T)
func _input(e):
	var click=e is InputEventMouseButton and e.pressed and e.button_index==1
	if e is InputEventScreenTouch and e.pressed and realm==2 and state=="run":
		beat_wings()
		return
	if not click and not (e is InputEventKey and e.pressed and not e.echo):return
	var key=KEY_ENTER if click else e.keycode
	if click and not shopping and e.position.x>960 and e.position.y<76:key=KEY_M
	if shopping and key not in [KEY_M,KEY_F11]:
		shop_input(key,e,click)
		return
	if click and ((state=="menu" and Rect2(292,506,183,80).has_point(e.position)) or (state=="over" and Rect2(746,489,160,52).has_point(e.position))):key=KEY_T
	if state in ["menu","over"] and key==KEY_T:
		if state=="over":go_home()
		shopping=true
		demo=false
		preview=false
		portrait=false
		spin=0
		duck=0
		shop_select(0 if worn_set()>=0 else 1)
		return
	if state=="menu" and key in [KEY_D,KEY_DOWN]:
		demo=not demo
		preview=demo
		spin=0
		timer=.25
		duck=0.
		return
	if state=="menu" and key in [KEY_C,KEY_V]:
		demo=false
		duck=0
	if key==KEY_C and state=="menu":
		preview=false
		spin=0
		portrait=not portrait
	elif key==KEY_V and state=="menu":
		preview=not preview
		spin=0
	elif key==KEY_M:
		muted=not muted
		AudioServer.set_bus_mute(0,muted)
	elif key==KEY_F11:
		get_window().mode=Window.MODE_WINDOWED if get_window().mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif key==KEY_ESCAPE and state in ["over","pause"]:
		go_home()
	elif key in [KEY_ENTER,KEY_SPACE] and state!="run":
		if state=="pause":state="run"
		else:start()
	elif key in [KEY_ESCAPE,KEY_P] and state in ["run","pause"]:
		state="run" if state=="pause" else "pause"
	elif state=="run":
		if realm==2:
			if key in [KEY_SPACE,KEY_UP,KEY_W,KEY_ENTER]:beat_wings()
			return
		if key in [KEY_A,KEY_LEFT]:target=maxi(-1,target-1)
		if key in [KEY_D,KEY_RIGHT]:target=mini(1,target+1)
		if turbo>0:return
		if key in [KEY_SPACE,KEY_UP,KEY_W,KEY_ENTER] and jump<=0 and fall_speed<=0:
			jump_side*=-1.
			jump=.88
			landing=0.
			fall_speed=0
			play_fx("jump")
			duck=0
		if key in [KEY_S,KEY_DOWN]:
			new_slide()
func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="run":state="pause"
func go_home():
	reset_flow()
	turbo=0.
	damage=0.
	state="menu"
	show_world(0)
	switch_song()
	for o in objects:o.n.queue_free()
	objects.clear()
	rig.position=Vector3.ZERO
	jump=0
	duck=0
	landing=0
	lean=0
func _ready():
	rng.randomize()
	load_shop()
	font.font_names=["Arial Black","Arial"]
	font.font_weight=900
	if FileAccess.file_exists("user://record"):record=FileAccess.open("user://record",FileAccess.READ).get_32()
	worlds()
	build_fx()
	girl()
	marks()
	ui=Control.new()
	add_child(ui)
	ui.draw.connect(hud)
	build_bike()
	soundtrack()
func _process(dt):
	for player in songs:
		if player.playing:
			player.volume_linear=move_toward(player.volume_linear,.445 if player==music else 0.,dt*.73)
			if player!=music and player.volume_linear<.001:player.stop()
	clock+=dt
	if state=="run":delight=maxf(0,delight-dt*1.9)
	if preview:
		phase+=dt*12.6
		spin+=dt*.78
		if demo:
			timer-=dt
			duck=maxf(0.,duck-dt)
			if timer<=0:
				duck=SLIDE_DURATION
				timer=2.14
	if state=="run":tick(minf(dt,.05))
	layout(0 if state=="menu" else dist)
	pose()
	riding()
	inertia(minf(.05,dt))
	ui.queue_redraw()




var sounds={}
func build_fx():
	for data in [["motor",81,361,1.08],["break",134,39,.2],["portal",160,1370,.66],["bonus",530,1480,.29],["block",790,97,.31],["wing",273,630,.09],["coin",780,1380,.15],["hit",155,36,.42],["jump",340,770,.21],["slide",152,42,.83]]:
		var wav=AudioStreamWAV.new()
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=22050
		var bytes=PackedByteArray()
		var length=int(data[3]*wav.mix_rate)
		bytes.resize(length*2)
		var a=0.0
		for i in length:
			var u=float(i)/length
			a+=TAU*lerpf(data[1],data[2],u)/wav.mix_rate
			var sample=sin(a)*.8+.2*sin(a*2)
			if data[0]=="motor":sample=sin(a)*.58+sin(a*.5)*.24+sin(a*1.03)*.18
			if data[0] in ["hit","break"]:sample+=randf_range(-.4,.4)
			if data[0]=="slide":sample=sample*.35+randf_range(-.51,.51)
			bytes.encode_s16(i*2,int(sample*9000*(1-u)*(1-u)*minf(1,u*22)))
		wav.data=bytes
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.stream=wav
		sounds[data[0]]=player
func play_fx(id):
	sounds[id].play()

var springs=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var velocities=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]

var previous=Vector3.ZERO
var preview=false
var spin=0.0
# Damped angular springs in the character's local frame. x = pitch, z = sway.
var bend={}
var rate={}
var flow_time=0.
var flow_parts=[0,0,0,0]
var flow_mats=[]
var flow_prev=Vector3.ZERO
var flow_ready=false
func reset_flow():
	bend.clear()
	rate.clear()
	flow_ready=false
func follow_joint(key,goal,hz,damping,dt):
	var pos=bend.get(key,Vector3.ZERO)
	var vel=rate.get(key,Vector3.ZERO)
	var count=ceili(dt*144.)
	var step=dt/count
	for i in count:
		vel+=((goal-pos)*hz*hz-2.*damping*hz*vel)*step
		pos+=vel*step
	bend[key]=pos
	rate[key]=vel
	return pos
func secondary_motion(dt):
	var idle=state=="menu" and not preview
	var ride=turbo>0
	var fly=realm==2
	var slide=smoothstep(0.,.20,duck)*smoothstep(0.,.175,SLIDE_DURATION-duck)
	var travel=clampf(1.-jump/.88,0.,1.)
	var airborne=smoothstep(0.,.17,travel)*(1.-smoothstep(.77,1.,travel))
	var arc=airborne*sin(PI*travel)
	var stride=0. if idle or ride or fly else (1.-slide)*(1.-.84*airborne)
	var wind=0. if idle else (1. if ride else (.71 if fly else clampf((13.+dist*.013)/36.,.36,.64)))
	var motion=Vector3(rig.position.x,rig.position.y+body.position.y,body.rotation.x)
	var velocity=Vector3.ZERO if not flow_ready else ((motion-flow_prev)/dt).clamp(Vector3(-12,-7,-6),Vector3(12,7,6))
	flow_ready=true
	flow_prev=motion
	flow_time+=dt
	var t=flow_time
	var lane=clampf(-velocity.x*.027+lean*.28,-.35,.35)
	var lift=-velocity.y*.031+.19*arc-.09*sin(PI*landing/.21)
	lane+=.112*jump_side*airborne*sin(TAU*travel)
	var flutter=wind*(.036*sin(t*19.)+.017*sin(t*33.))
	var pull=wind*.60+slide*.22+lift+flutter
	var mass=follow_joint("base",Vector3(pull,0,lane),14.,.66,dt)
	var under=flow_parts[1]==4
	var clearance=.15 if under else .055
	var slide_guard=slide*.79
	var sway=.027*sin(2.4*t)+.07*stride*sin(phase-.54)
	hair.rotation.x=clampf(mass.x*.79+slide_guard,-.08,1.1)
	hair.rotation.z+=mass.z*.62+sway
	for j in 2:
		var s="_R" if j==0 else "_L"
		var side=j*2-1
		var lag=sin(t*3.1+side)*.021+side*stride*.08*cos(phase)+.083*side*arc
		var rear=maxf(0.,legs[j][0].rotation.x+.07)+.24*arc
		var swing=clampf(legs[j][0].rotation.x,-1.,1.)
		var tail=follow_joint("Tail"+s,Vector3(.06+wind*.58+lift*.66+slide*.76+rear*.60+flutter,0,lane*.43+lag),16.,.66,dt)
		tail.x=clampf(tail.x,.05+rear*.55,1.26)
		var clear_ground=smoothstep(.22,1.,slide)
		tail.x=lerpf(tail.x,2.01,clear_ground)
		if ride:tail.x=maxf(.78,tail.x)
		var tip=follow_joint("Edge"+s,Vector3(.4*minf(1.,tail.x)+flutter+.09*swing,0,tail.z*.45),11.,.56,dt)
		tip.x=lerpf(tip.x,.13,clear_ground)
		turn_bone("Tail"+s,Basis.from_euler(tail))
		turn_bone("Edge"+s,Basis.from_euler(tip))
		var fabric=follow_joint("Hem"+s,Vector3(pull*.19+.036*stride*sin(phase*2+side),lag*.6,lane*.16+lag*.45),21.,.69,dt)
		turn_bone("Hem"+s,Basis.from_euler(fabric))
		var cuff=follow_joint("Trim"+s,Vector3(.04*wind-.056*arms[j][0].rotation.x+flutter*.38,0,lane*.13),19.,.74,dt)
		turn_bone("Trim"+s,Basis.from_euler(cuff))
	var hood=follow_joint("Hood",Vector3(-.14*pull-.09*slide,0,lane*.23),18.,.65,dt)
	turn_bone("Hood",Basis.from_euler(hood))
	# Chain targets lag progressively. The collar and back set a lower pitch bound.
	var chains=[[],["R","L"],["Mid"],["R","L"],["BackR","BackL"]][flow_parts[0]]
	for branch in chains:
		var side=-1 if branch.ends_with("R") else (1 if branch.ends_with("L") else 0)
		var split=side*(.038*sin(t*4.3)+.038*wind)
		var root_angle=clearance+slide_guard+maxf(.045,pull*.61+.09*arc+velocity.z*.025)
		var goal=Vector3(root_angle,.035*side*wind,lane*.68+sway+split)
		for index in 3:
			var key="Flow"+branch+str(index)
			var angle=follow_joint(key,goal,17.-index*3.,.61,dt)
			angle.x=clampf(angle.x,clearance+slide_guard if index==0 else -.048,1.22 if index==0 else .43)
			angle.z=clampf(angle.z,-.26,.26)
			turn_bone(key,Basis.from_euler(angle))
			goal=angle*.43+Vector3(.053*wind+flutter+.04*stride*sin(2*phase-index),0,split*.4)
	for material in flow_mats:
		if material[0].visible:material[1].set_shader_parameter("motion",Vector3(t,wind,mass.x))
func inertia(dt):
	if state in ["pause","over"] or dt<=0:return
	var idle=state=="menu" and not preview
	var motion=Vector3(0 if idle else (target*2.34-rig.position.x)*4.8, .03*sin(clock*2) if idle else 1.18*sin(phase*2),0)
	if jump>0:motion.y=7.68*(2*jump/.88-1)
	if landing>0:motion.y=-1.38*cos(PI*landing/.21)
	if duck>0:motion.y=-2.2 if duck>.66 else 0.0
	motion.z=0 if idle else .63*cos(phase)
	var impulse=(motion-previous).limit_length(11)
	previous=motion
	var steps=ceili(dt*120)
	var h=dt/steps
	for i in 3:
		var k=[390.0,515.0,115.0][i]
		var drag=[21.0,23.0,11.0][i]
		velocities[i]+=Vector3(impulse.x,-impulse.y,impulse.z)*[.086,.066,.32][i]
		for j in steps:
			velocities[i]-=(springs[i]*k+velocities[i]*drag)*h
			springs[i]=(springs[i]+velocities[i]*h).limit_length([.035,.026,.26][i])
	for j in 4:
		var side=1 if j%2 else -1
		var strength=.058 if j<2 else .044
		var target_velocity=Vector3(impulse.x,-impulse.y,impulse.z-side*impulse.x*.27)
		soft_speed[j]+=target_velocity*strength
		var k=264.0 if j<2 else 336.0
		for step in steps:
			var goal=Vector3(0,sin(clock*2.35)*.002,0) if idle else Vector3(0,.004*side*cos(phase),.003*sin(phase*2))
			soft_speed[j]-=((secondary[j]-goal)*k+soft_speed[j]*(17.5 if j<2 else 20.0))*h
			secondary[j]=(secondary[j]+soft_speed[j]*h).limit_length(.027 if j<2 else .021)
	hair_lag=hair_lag.lerp(springs[2],1-exp(-17*dt))
	hair.rotation.z+=hair_lag.x
	hair.rotation.x+=hair_lag.y*.78
	secondary_motion(dt)
	body.rotation.z+=springs[1].x*.72
	animate_skin()
func _exit_tree():
	for fx in sounds.values():fx.stop()
	for player in songs:player.stop()
