class_name VenueDecor
extends Node3D
## Modular, physically modeled venue architecture. No projected photographs.
var batches:Dictionary={}
var mats:Dictionary={}
var data:Dictionary
var index:int
var rng:=RandomNumberGenerator.new()
func mat(c:Color,rough:float=.65,metal:float=0.,glow:float=0.)->StandardMaterial3D:
	var k:=str(c)+str(rough)+str(metal)+str(glow)
	if mats.has(k):return mats[k]
	var m:=StandardMaterial3D.new()
	m.albedo_color=c;m.roughness=rough;m.metallic=metal
	if glow>0:
		m.emission_enabled=true;m.emission=c;m.emission_energy_multiplier=glow
	mats[k]=m
	return m
func shape(kind:String,m:Material,pos:Vector3,dim:Vector3,rotation:Vector3=Vector3.ZERO):
	var k:=kind+":"+str(m.get_instance_id())
	if not batches.has(k):batches[k]={"kind":kind,"material":m,"items":[]}
	var b:=Basis.from_euler(rotation).scaled_local(dim)
	batches[k].items.append(Transform3D(b,pos))
func box(c:Material,x:float,y:float,z:float,w:float,h:float,d:float,rot:float=0.):
	shape("box",c,Vector3(x,y,z),Vector3(w,h,d),Vector3(0,0,rot))
func tube(c:Material,x:float,y:float,z:float,r:float,h:float,rotation:Vector3=Vector3.ZERO):
	shape("cylinder",c,Vector3(x,y,z),Vector3(r*2,h,r*2),rotation)
func sphere(c:Material,x:float,y:float,z:float,w:float,h:float,d:float):
	shape("sphere",c,Vector3(x,y,z),Vector3(w,h,d))
func flush():
	for batch in batches.values():
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var mesh:PrimitiveMesh
		match batch.kind:
			"cylinder":
				var cyl:=CylinderMesh.new();cyl.top_radius=.5;cyl.bottom_radius=.5;cyl.height=1.;cyl.radial_segments=12;cyl.rings=1;mesh=cyl
			"sphere":
				var sp:=SphereMesh.new();sp.radius=.5;sp.height=1.;sp.radial_segments=12;sp.rings=6;mesh=sp
			_:
				var bx:=BoxMesh.new();bx.size=Vector3.ONE;mesh=bx
		mesh.material=batch.material;mm.mesh=mesh;mm.instance_count=batch.items.size()
		for i in range(batch.items.size()):mm.set_instance_transform(i,batch.items[i])
		var obj:=MultiMeshInstance3D.new();obj.multimesh=mm;add_child(obj)
	batches.clear()
func venue_sign(text:String,x:float,y:float,z:float,color:Color,scale_px:float=.006):
	var label:=Label3D.new();label.text=text;label.font_size=64;label.pixel_size=scale_px
	label.modulate=color;label.outline_size=7;label.outline_modulate=Color("#15151c");label.position=Vector3(x,y,z)
	add_child(label)
func shelf(x:float,y:float,width:float,base:Material,edge:Material,illum:Material):
	box(base,x,y,-5.5,width,.105,.94)
	box(edge,x,y,-5.01,width,.08,.06)
	box(illum,x,y-.075,-5.06,width,.035,.045)
func bottles(cx:float,y:float,width:float,kind:int=0):
	var colors:Array[Color]=[Color("#29634d"),Color("#9f5d2c"),Color("#ba9e50"),Color("#3a6473"),Color("#99494a"),Color("#bfd9c6")]
	var cap:=mat(Color("#c0a16a"),.25,.7)
	var label:=mat(Color("#e8d7ad"),.8)
	var steps:int=10
	for j in range(steps):
		var x:float=cx-width*.44+width*.88*float(j)/float(steps-1)
		var h:float=.28+rng.randf_range(0,.21)
		var r:float=.065+rng.randf_range(0,.025)
		var glass:=mat(colors[(j+kind)%colors.size()],.22,.24)
		if kind==2:
			# Soda bottles and chrome lids.
			glass=mat([Color("#a63b43"),Color("#619f8b"),Color("#cc922d")][j%3],.24,.2)
		tube(glass,x,y+h*.46,-5.32,r,h*.92)
		tube(glass,x,y+h+.035,-5.32,r*.46,.11)
		tube(cap,x,y+h+.102,-5.32,r*.49,.024)
		box(label,x,y+h*.45,-5.32+r,.105,.105,.012)
func arch(cx:float,y:float,r:float,metal:Material):
	for j in range(17):
		var a:float=PI*float(j)/17.0
		var b:float=PI*float(j+1)/17.0
		var mid:float=(a+b)*.5
		box(metal,cx+cos(mid)*r,y+sin(mid)*r,-5.68,.22,.13,.15,mid+PI*.5)
func barrel(x:float,y:float,z:float,r:float,h:float,wood:Material,iron:Material):
	tube(wood,x,y+h*.5,z,r,h)
	for p in [.15,.83]:tube(iron,x,y+h*p,z,r*1.04,.065)
	tube(iron,x,y+h,z,r*.94,.045)
func pendant(x:float,y:float,metal:Material,bulb:Material):
	tube(metal,x,y+.35,-4.9,.025,.65)
	tube(metal,x,y,-4.9,.30,.12)
	sphere(bulb,x,y-.09,-4.9,.30,.22,.30)
func build(i:int,v:Dictionary):
	index=i;data=v;rng.seed=5151+i*37
	var wood:=mat(v.wood,.62)
	var deep:=mat(v.wall.darkened(.42),.77)
	var wall:=mat(v.wall,.7)
	var brass:=mat(Color("#c4a069") if i not in [2,4,5,6] else Color("#9eadbe"),.24,.74)
	var gold:=mat(v.accent,.38,.15,.45)
	var lamp:=mat(v.light,.38,0.,1.1)
	var dark:=mat(Color("#151a20"),.58,.15)
	var pale:=mat(Color("#e6e2cb"),.65)
	# Recessed rear wall, physical counter, wainscot and ceiling structure.
	box(wall,0,3.1,-6.23,17.,6.2,.32)
	box(deep,0,.55,-5.93,17.,1.08,.52)
	box(wood,0,1.09,-5.59,17.,.14,1.42)
	box(brass,0,1.16,-4.90,17.,.055,.075)
	box(deep,0,5.7,-5.5,17.,.27,1.9)
	for x in range(-8,9):
		box(wood,float(x),.54,-5.64,.085,.91,.075)
	# Three broad, fully modeled bays with different architectural language.
	for cx in [-5.1,0.,5.1]:
		box(deep,cx,2.82,-5.98,4.82,3.48,.20)
		for x in [cx-2.42,cx+2.42]:
			box(wood,x,3.23,-5.61,.24,4.5,.56)
			box(brass,x,3.23,-5.30,.045,4.35,.055)
		match i:
			0: # Wild West: timber, plank joints, warehouse shelves, barrels, lamps.
				for j in range(10):box(wood,cx-2.2+j*.49,3.0,-5.85,.45,3.55,.09)
				for y in [1.65,2.47,3.29]:
					shelf(cx,y,4.50,wood,brass,lamp);bottles(cx,y+.08,4.25)
				arch(cx,3.66,1.26,brass)
				barrel(cx-1.78,1.18,-5.02,.26,.49,wood,dark)
				pendant(cx,4.22,brass,lamp)
			1: # Irish: green tiles, rounded gilded pub cabinets and casks.
				var tile:=mat(Color("#29674d"),.3,.12)
				for a in range(8):
					for b in range(5):box(tile,cx-2.0+a*.57,1.41+b*.36,-5.82,.53,.32,.07)
				for y in [1.85,2.72,3.48]:
					shelf(cx,y,4.22,wood,brass,lamp);bottles(cx,y+.08,4.1)
				arch(cx,3.55,1.77,brass)
				for k in [-1,1]:barrel(cx+k*1.70,1.18,-5.03,.23,.54,wood,brass)
				pendant(cx,4.42,brass,lamp)
			2: # Diner: porcelain red/chrome, soda shelves, checker backsplash.
				var red:=mat(Color("#bb293c"),.32,.15)
				var white:=mat(Color("#f1eee0"),.3)
				var teal:=mat(Color("#559f99"),.38,.1)
				for a in range(10):
					for b in range(6):box(white if (a+b)%2==0 else dark,cx-2.16+a*.48,1.38+b*.40,-5.81,.46,.38,.085)
				for y in [1.87,2.65,3.40]:
					shelf(cx,y,4.32,teal,brass,lamp);bottles(cx,y+.08,4.,2)
				box(red,cx,3.9,-5.63,4.2,.36,.32);box(brass,cx,4.09,-5.45,4.3,.05,.06)
				for x in [-1.75,1.75]:sphere(red,cx+x,1.32,-5.0,.34,.31,.34)
				pendant(cx,4.52,red,lamp)
			3: # Tiki: bamboo, woven reeds, foliage and lanterns.
				var reed:=mat(Color("#d5a65b"),.76)
				var leaf:=mat(Color("#35814b"),.7)
				for j in range(18):tube(reed,cx-2.2+j*.26,3.05,-5.78,.10,3.75)
				for y in [1.8,2.64,3.47]:
					shelf(cx,y,4.32,wood,reed,lamp);bottles(cx,y+.08,4.0,3)
				for j in range(5):
					var x:float=cx-2.1+j*1.03
					tube(reed,x,4.04,-5.2,.12,.75,Vector3(0,0,.36 if j%2==0 else -.36))
				for x in [-1.86,1.86]:
					tube(wood,cx+x,1.39,-5.05,.23,.42)
					for j in range(5):shape("sphere",leaf,Vector3(cx+x+cos(j*1.26)*.21,1.88,-5.02+sin(j*1.26)*.16),Vector3(.18,.75,.10),Vector3(.25,0,sin(j*1.26)*.7))
				pendant(cx,4.38,reed,lamp)
			4: # Biker: textured brickwork, garage steel, rugged shelves.
				var brick1:=mat(Color("#7a4840"),.9)
				var brick2:=mat(Color("#563d38"),.9)
				for a in range(9):
					for b in range(9):
						box(brick1 if (a+b)%3!=0 else brick2,cx-2.16+a*.48+(b%2)*.15,1.28+b*.38,-5.83,.44,.34,.12)
				for y in [1.75,2.60,3.42]:
					shelf(cx,y,4.25,dark,brass,gold);bottles(cx,y+.08,4.,4)
				for x in [-1.88,1.88]:
					tube(dark,cx+x,3.95,-5.5,.42,.16,Vector3(PI*.5,0,0))
					tube(brass,cx+x,3.95,-5.39,.23,.07,Vector3(PI*.5,0,0))
				pendant(cx,4.47,dark,lamp)
			5: # Neon: backlit alcoves, stepped chrome architecture and LED frames.
				var purple:=mat(Color("#6b30b4"),.42,.45,.15)
				for j in range(4):
					box(purple,cx-1.68+j*1.12,2.94,-5.82,.90,3.40,.23)
					box(gold,cx-2.16+j*1.12,2.94,-5.57,.05,3.4,.04)
				for y in [1.73,2.58,3.43]:
					shelf(cx,y,4.26,dark,brass,gold);bottles(cx,y+.08,4.0,5)
				for j in range(3):box(gold,cx,3.97+j*.14,-5.35,3.35-j*.44,.04,.05)
				pendant(cx,4.53,brass,gold)
			6: # Space: physical bulkheads, portholes and star-filled view.
				var silver:=mat(Color("#567791"),.41,.64)
				var star:=mat(Color("#accfff"),.3,0.,1.4)
				var window:=mat(Color("#071227"),.25)
				box(silver,cx,3.0,-5.81,4.34,3.52,.25)
				box(window,cx,3.64,-5.62,3.78,1.24,.10)
				for j in range(31):
					var r:float=rng.randf_range(.012,.037)
					sphere(star,cx+rng.randf_range(-1.79,1.79),rng.randf_range(3.12,4.17),-5.54,r,r,r)
				sphere(mat(Color("#527ab0"),.58),cx+.8,3.66,-5.48,.62,.62,.17)
				for y in [1.72,2.54]:
					shelf(cx,y,4.16,silver,brass,gold);bottles(cx,y+.08,4.,6)
				for x in [-1.97,1.97]:box(gold,cx+x,3.64,-5.42,.045,1.31,.07)
				pendant(cx,4.48,silver,gold)
			7: # Bavarian beer hall: pale plaster, crossed beams, blue-white banners and kegs.
				var blue:=mat(Color("#3974a9"),.65)
				box(pale,cx,3.0,-5.83,4.49,3.51,.1)
				for z in [-1,1]:box(wood,cx,3.0,-5.69,4.4,.17,.14,z*.49)
				for y in [1.78,2.65,3.48]:
					shelf(cx,y,4.25,wood,brass,lamp);bottles(cx,y+.08,4.,7)
				for j in range(10):box(blue if j%2==0 else pale,cx-2.03+j*.45,4.10,-5.5,.4,.4,.08,PI*.25)
				for x in [-1.78,1.78]:barrel(cx+x,1.18,-5.04,.30,.54,wood,brass)
				pendant(cx,4.52,brass,lamp)
	# Rear sign and authentic trim are 3D objects, not baked scenery.
	venue_sign(v.name.to_upper(),0.,4.88,-5.25,v.accent,.006)
	box(brass,0,4.61,-5.4,8.2,.035,.06)
	flush()
