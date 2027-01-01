class_name ModernVenueDressing
extends VenueDecor
## Static, instanced physical props. No gameplay entities, hit targets or
## extra NPCs: the four service lanes remain the only active play area.
const BAY_WIDTH:float=3.6
const BAY_COUNT:int=11
const WING_HALF_WIDTH:float=1.35
var wood_finish:Material
var frame_finish:Material
var metal_finish:Material
var dark_finish:Material
var seat_finish:Material
var accent_finish:Material
var light_finish:Material
var shelf_front:float=-6.37
var prop_count:int=0

func finishes(i:int,v:Dictionary):
	index=i;data=v;rng.seed=8199+i*103
	var walnut:=ShaderMaterial.new()
	walnut.shader=preload("res://scripts/walnut.gdshader")
	walnut.set_shader_parameter("base_color",v.wood.darkened(.13))
	wood_finish=walnut if i in [0,1,3,7] else mat(v.wood,.36,.30)
	frame_finish=mat(v.wood.darkened(.32),.53,.16)
	metal_finish=mat(Color("#c2a16b") if i in [0,1,3,7] else Color("#9cadb9"),.28,.67)
	dark_finish=mat(v.wall.darkened(.55),.76,.04)
	var upholstery:Array[Color]=[Color("#633d2e"),Color("#365f4a"),Color("#a3293f"),Color("#70664d"),Color("#494043"),Color("#4d285c"),Color("#3a5a70"),Color("#52789a")]
	seat_finish=mat(upholstery[i],.65,.05)
	accent_finish=mat(v.accent.darkened(.35),.46,.16,.24 if i in [5,6] else .05)
	light_finish=mat(v.light,.38,.03,.65)

func finish_batches():
	prop_count=0
	for batch in batches.values():prop_count+=batch.items.size()
	flush()

func bottles_at(cx:float,y:float,z:float,kind:int):
	# Individual bodies, necks, caps and paper labels; glass is shaded
	# opaque for clean silhouettes on Mobile/WebGL without alpha sorting.
	var colors:Array[Color]=[Color("#446e4c"),Color("#99602f"),Color("#bb975d"),Color("#376a7a"),Color("#7b4145")]
	if kind==2:colors=[Color("#a04345"),Color("#728b48"),Color("#9c6847"),Color("#638a89"),Color("#d1b770")]
	if kind==5 or kind==6:colors=[Color("#74528e"),Color("#4e747f"),Color("#8a659a"),Color("#3a7795"),Color("#4d626f")]
	var label:=mat(Color("#dfd2ad"),.85)
	for j in range(8):
		var x:float=cx-1.26+j*.36+rng.randf_range(-.035,.035)
		var h:float=rng.randf_range(.22,.39);var r:float=rng.randf_range(.065,.105)
		var glass:=mat(colors[(j+kind)%colors.size()],.23,.23)
		if j%3==1:
			box(glass,x,y+h*.45,z,r*1.65,h*.90,r*1.6)
		else:
			tube(glass,x,y+h*.45,z,r,h*.90)
		sphere(glass,x,y+h*.90,z,r*1.7,.085,r*1.7)
		tube(glass,x,y+h+.035,z,r*.46,.11)
		tube(metal_finish,x,y+h+.10,z,r*.49,.035)
		box(label,x,y+h*.43,z+r*.91,r*1.12,.085,.013)
	# A compact row of glasses at the side of each bay.
	var crystal:=mat(Color("#9aaeb2"),.18,.48)
	for j in range(3):
		var x:float=cx-1.27+j*.23
		tube(crystal,x,y+.065,z+.25,.065,.13)
		tube(metal_finish,x,y+.137,z+.25,.067,.016)

func build_backbar(i:int,v:Dictionary):
	name="RecessedBackbar"
	finishes(i,v)
	var back:=mat(v.wall.darkened(.22),.62,.08)
	var tile:=mat(v.wall.lightened(.15),.38,.1)
	var count_half:int=floori(float(BAY_COUNT)/2.)
	for n in range(-count_half,count_half+1):
		var cx:float=n*BAY_WIDTH
		# Actual base cabinets project .67 from the photo plane. The
		# photo remains visible in recessed upper niches.
		box(dark_finish,cx,.48,-6.82,3.50,.96,.56)
		box(wood_finish,cx,.98,-6.70,3.56,.14,.82)
		box(metal_finish,cx,1.03,-6.274,3.55,.045,.07)
		box(frame_finish,cx,.09,-6.51,3.55,.15,.13)
		for k in [-1,1]:
			var x:float=cx+k*.79
			box(frame_finish,x,.52,-6.48,1.50,.70,.10)
			box(wood_finish,x,.52,-6.413,1.35,.55,.055)
			box(metal_finish,x,.63,-6.35,.28,.035,.065)
		# Two deep shelves, structural pilasters, and warm LED strips.
		for x in [cx-1.72,cx+1.72]:
			box(frame_finish,x,1.99,-6.84,.15,2.05,.46)
			box(metal_finish,x,1.99,-6.595,.04,2.02,.047)
		for y in [1.42,2.08,2.74]:
			if i==6 and y>2.7:continue
			box(wood_finish,cx,y,-6.78,3.28,.105,.73)
			box(metal_finish,cx,y,-6.39,3.28,.065,.055)
			box(light_finish if i not in [5,6] else accent_finish,cx,y-.07,-6.44,3.14,.026,.035)
			bottles_at(cx,y+.055,-6.73,i)
		box(frame_finish,cx,3.19,-6.83,3.53,.20,.42)
		box(metal_finish,cx,3.06,-6.59,3.52,.045,.06)
		match i:
			0,1,7:
				# Gilded timber/arched metal frame with a recessed photo.
				for k in range(13):
					var a:float=PI*(float(k)+.5)/13.
					box(metal_finish,cx+1.47*cos(a),2.57+.45*sin(a),-6.56,.39,.045,.065,-.30*cos(a))
				if i==7:
					for k in range(6):
						box(tile if k%2==0 else mat(Color("#dfd7c7"),.8),cx-1.0+k*.4,3.30,-6.62,.25,.24,.08,PI*.25)
			2:
				box(seat_finish,cx,3.04,-6.57,3.22,.16,.10)
				for k in range(7):box(tile,cx-1.32+k*.44,1.14,-6.64,.40,.10,.065)
			3:
				for k in range(6):tube(frame_finish,cx-1.42+k*.57,3.12,-6.54,.065,.48,Vector3(0,0,.35 if k%2==0 else -.35))
			4:
				for k in [-1,1]:
					tube(dark_finish,cx+k*1.38,2.96,-6.56,.22,.12,Vector3(PI*.5,0,0))
					tube(metal_finish,cx+k*1.38,2.96,-6.46,.11,.04,Vector3(PI*.5,0,0))
			5:
				for k in [-1,1]:box(accent_finish,cx+k*1.56,2.1,-6.53,.055,1.55,.055)
				box(accent_finish,cx,3.12,-6.55,3.14,.055,.06)
			6:
				# A framed upper observation window, rather than a flat
				# painted frame. Existing venue art remains behind it.
				box(dark_finish,cx,2.83,-6.93,3.22,.43,.08)
				for k in [-1,1]:box(accent_finish,cx+k*1.55,2.83,-6.59,.035,.46,.055)
				box(metal_finish,cx,3.06,-6.60,3.16,.08,.10)
	# Add a projecting kick rail beneath the cabinetry.
	box(metal_finish,0,.17,-6.21,BAY_WIDTH*BAY_COUNT,.05,.06)
	finish_batches()

func footstool(x:float,z:float):
	tube(seat_finish,x,.69,z,.27,.15)
	tube(metal_finish,x,.59,z,.24,.045)
	if index in [2,5,6]:
		tube(metal_finish,x,.30,z,.045,.62)
		tube(frame_finish,x,.055,z,.23,.09)
	else:
		for dx in [-.14,.14]:
			for dz in [-.14,.14]:box(frame_finish,x+dx,.32,z+dz,.055,.64,.055)
		for dz in [-.14,.14]:box(metal_finish,x,.25,z+dz,.34,.035,.035)

func side_table(x:float,z:float):
	tube(wood_finish,x,.91,z,.49,.11)
	tube(metal_finish,x,.85,z,.48,.045)
	tube(frame_finish,x,.45,z,.075,.85)
	tube(frame_finish,x,.055,z,.31,.10)
	# Low decor only, deliberately not the bright service-glass colors.
	tube(metal_finish,x+.15,1.00,z-.10,.09,.10)
	tube(dark_finish,x-.13,1.02,z+.15,.09,.15)

func booth(x:float,z:float,facing:float):
	box(frame_finish,x,.24,z,1.64,.48,.61)
	box(seat_finish,x,.56,z,1.66,.18,.68)
	box(seat_finish,x,.82,z+facing*.30,1.65,.54,.15)
	box(metal_finish,x,.13,z-facing*.31,1.6,.07,.035)
	for k in [-1,1]:box(frame_finish,x+k*.81,.39,z,.065,.70,.65)

func potted_palm(x:float,z:float):
	tube(wood_finish,x,.22,z,.22,.44)
	tube(metal_finish,x,.43,z,.24,.05)
	tube(frame_finish,x,.80,z,.055,.78,Vector3(0,0,.10))
	var leaf:=mat(Color("#3e7353"),.68)
	for k in range(7):
		var a:float=k*TAU/7.
		shape("sphere",leaf,Vector3(x+cos(a)*.24,1.22,z+sin(a)*.24),Vector3(.16,.70,.10),Vector3(sin(a)*.82,0,-cos(a)*.82))

func build_wing(i:int,v:Dictionary,side:int):
	name="SideLounge"
	finishes(i,v)
	# Furniture clusters sit outside x +/- 1.35 from wing centre and
	# below character height; no props in active lane or service aisle.
	var rug:=mat(v.floor.darkened(.17),.92)
	box(rug,0,.008,0,2.54,.024,8.35)
	for x in [-1.25,1.25]:box(accent_finish,x,.024,0,.035,.024,8.35)
	match i:
		0:
			for z in [-2.65,.1,2.8]:
				side_table(0,z);footstool(-.83,z);footstool(.83,z+.20)
			for z in [-4.0,4.0]:barrel(0,0,z,.37,.88,wood_finish,metal_finish)
		1:
			for z in [-2.5,2.5]:
				booth(0,z-.94,-1);side_table(0,z);booth(0,z+.94,1)
			potted_palm(.65,0)
		2:
			for z in [-2.45,2.45]:
				booth(0,z-.93,-1);side_table(0,z);booth(0,z+.93,1)
			tube(accent_finish,0,.7,0,.35,.12);tube(metal_finish,0,.36,0,.21,.72)
		3:
			for z in [-2.5,.0,2.5]:
				side_table(0,z);footstool(-.82,z);footstool(.82,z)
			potted_palm(0,-4.0);potted_palm(0,4.0)
		4:
			for z in [-2.6,.2,2.9]:
				barrel(0,0,z,.43,.86,frame_finish,metal_finish);footstool(-.82,z);footstool(.82,z+.2)
		5,6:
			for z in [-2.5,2.5]:
				booth(0,z-.93,-1);side_table(0,z);booth(0,z+.93,1)
				box(accent_finish,0,.11,z-1.23,1.53,.045,.04)
				box(accent_finish,0,.11,z+1.23,1.53,.045,.04)
			tube(frame_finish,0,.34,0,.39,.68);tube(accent_finish,0,.69,0,.35,.055)
		7:
			for z in [-2.0,2.0]:
				box(wood_finish,0,.91,z,.80,.13,2.12)
				for k in [-1,1]:
					box(frame_finish,0,.43,z+k*.7,.65,.75,.13)
					box(wood_finish,k*.83,.52,z,.35,.10,2.0)
					for dz in [-.65,.65]:box(frame_finish,k*.83,.24,z+dz,.19,.48,.14)
			for z in [-4.,4.]:barrel(0,0,z,.39,.84,wood_finish,metal_finish)
	finish_batches()
