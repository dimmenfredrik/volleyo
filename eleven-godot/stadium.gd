extends Node3D
const Pitch = preload("res://pitch.gd")
const W = Pitch.W
const L = Pitch.L
## North Quay • baked vertex colours, two draw calls, no external assets.
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const WHITE = Color("fffce4")
const INK = Color("172442")
const BLUE = Color("28416a")
const GOLD = Color("ffca41")
const RED = Color("f0414c")
const ICE = Color("92bdda")
var rng := RandomNumberGenerator.new()
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _ready():
	rng.seed = 90521
	_pitch()
	_goal(-1)
	_goal(1)
	_stand(Vector3(0,0,-L-3.4),X,Z,ceili((W+2.7)*2/4.2),6)
	_stand(Vector3(-W-2.7,0,0),-Z,X,roundi((L+3.4)*2/4.2),6)
	_stand(Vector3(W+2.7,0,0),Z,-X,roundi((L+3.4)*2/4.2),6)
	_fjord()
	_commit(false)
	_net(-1)
	_net(1)
	_commit(true)

func _commit(translucent):
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if translucent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0,mat)
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	add_child(instance)
	vertices = PackedVector3Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color):
	var i = vertices.size()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	colors.append(col)
	colors.append(col)
	colors.append(col)
	indices.append(i)
	indices.append(i+1)
	indices.append(i+2)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col: Color):
	var i = vertices.size()
	_tri(a,b,c,col)
	vertices.append(d)
	colors.append(col)
	indices.append(i)
	indices.append(i+2)
	indices.append(i+3)

func _rect(a: Vector3,u: Vector3,v: Vector3,col: Color):
	_quad(a,a+u,a+u+v,a+v,col)

func _box(center: Vector3,size: Vector3,col: Color):
	var a = center - size*.5
	var w = X*size.x
	var h = UP*size.y
	var d = Z*size.z
	_rect(a+h,w,d,col.lightened(.14))
	_rect(a,w,h,col.darkened(.13))
	_rect(a+d,w,h,col)
	_rect(a,d,h,col.darkened(.27))
	_rect(a+w,d,h,col.darkened(.15))

func _choose(options):
	return options[rng.randi_range(0,options.size()-1)]

func _line(x1,z1,x2,z2,w=.16,col=WHITE,y=.025):
	var a = Vector3(x1,y,z1)
	var b = Vector3(x2,y,z2)
	var off = UP.cross(b-a).normalized()*w
	_rect(a-off*.5,b-a,off,col)

func _arc(z,r,lo,hi,x=0.0,w=.16):
	var n = ceili((hi-lo)*r*2.4)+8
	for i in n:
		var u = Vector2.from_angle(lerpf(lo,hi,float(i)/n))
		var v = Vector2.from_angle(lerpf(lo,hi,float(i+1)/n))
		_line(x+r*u.x,z+r*u.y,x+r*v.x,z+r*v.y,w)

func _dot(z):
	for i in 18:
		var a = i*TAU/18
		var b = (i+1)*TAU/18
		var p = Vector3(0,.027,z)
		_tri(p,p+Vector3(cos(a),0,sin(a))*.26,p+Vector3(cos(b),0,sin(b))*.26,WHITE)

func _pitch():
	_rect(Vector3(-W-20,-.06,-L-16),X*(W+20)*2,Z*(L*2+58),Color("18705b"))
	_rect(Vector3(-W-2.75,-.04,-L-3.8),X*(W+2.75)*2,Z*(L*2+24),Color("228763"))
	for i in ceili((L*2+9)/4.5):
		var z = -L-4.5+i*4.5
		var col = Color("4fbd61") if i%2==0 else Color("5dc762")
		_rect(Vector3(-W-1,0,z),X*(W+1)*2,Z*4.5,col)
		# Flecks of grass, in loose pairs rather than a uniform noise texture.
		for j in roundi(150*Pitch.KX):
			var p = Vector3(rng.randf_range(-W-.98,W+.98),.009,z+rng.randf()*4.5)
			var c = col.lightened(.11) if j%3==0 else col.darkened(.056)
			_tri(p,p+X*.16,p+Z*.054+X*.03,c)
			if j%4==0:
				_tri(p,p-X*.06-Z*.14,p+X*.08,c)
				_tri(p+X*.06,p+X*.15-Z*.08,p+X*.14,c)
	_line(-W,0,W,0)
	_arc(0,5.4*Pitch.KX,0,TAU)
	_dot(0)
	for s in [-1,1]:
		_line(W*s,-L,W*s,L)
		_line(-W,L*s,W,L*s)
		_dot((L-7)*s)
		_arc((L-7)*s,4.3,-s*PI*.5-.79,-s*PI*.5+.79)
		for t in [-1,1]:
			var angle = atan2(-s,-t)
			_arc(L*s,1.1,angle-PI*.25,angle+PI*.25,W*t)
			var pole = Vector3((W+.16)*t,0,(L+.16)*s)
			_box(pole+UP*.87,Vector3(.075,1.74,.075),WHITE)
			_tri(pole+UP*1.77,pole+UP*1.18,pole+UP*1.43+X*.84*t,RED if s<0 else GOLD)
		for pair in [Vector2(11,10),Vector2(7,3.9)]:
			var z = (L-pair.y)*s
			_line(-pair.x,z,pair.x,z)
			for t in [-1,1]:
				_line(t*pair.x,z,t*pair.x,L*s)
		_line((W+1.5)*s,-L-3,(W+1.5)*s,L+4,.07,ICE)
		# Paving outside the playing surface.
		for j in ceili(L+3):
			_line((W+1.96)*s,-L-2+j*2,(W+1.96)*s,-L-.16+j*2,.65,Color("23735b"))
	_line(-W-1.4,-L-2.6,W+1.4,-L-2.6,.12,ICE)

func _goal(s):
	var z = L*s
	var color = WHITE if s<0 else ICE
	for t in [-1,1]:
		_box(Vector3(5*t,1.85,z),Vector3(.21,3.7,.21),color)
		_box(Vector3(5*t,.12,z),Vector3(.24,.24,.24),INK)
		_box(Vector3(5*t,.08,z+s),Vector3(.12,.16,2),ICE)
		_box(Vector3(5*t,1.7,z+2*s),Vector3(.1,3.4,.1),ICE)
		_rect(Vector3(5*t-.06,3.7,z),X*.12,Vector3(0,-.32,s*2),color)
	if s<0:
		_box(Vector3(0,3.72,z),Vector3(10.2,.22,.22),WHITE)
		_box(Vector3(0,3.39,z+2*s),Vector3(10,.12,.12),ICE)
		_rect(Vector3(-5,.019,z),X*10,-Z*2,Color("318651"))
		_line(-4.94,z-.2,-4.3,z-1.96,.2,Color("246e55"))
		_line(-4.3,z-1.96,5,z-1.96,.18,Color("246e55"))

func _net(s):
	var f = Z*s*L
	var depth = Z*s*2
	var c = Color(WHITE,.57 if s<0 else .19)
	for j in 23:
		var a = f+X*(j*.45-4.96)
		_rect(a+depth,X*.036,UP*3.4,c)
		_rect(a+UP*3.7,X*.036,depth-UP*.3,c)
	for j in 9:
		var a = f+UP*(j*.41)
		_rect(a+depth-X*5,X*10,UP*.036,c)
		for t in [-1,1]:
			_rect(a+X*t*5,depth,UP*.036,c)
	for j in 6:
		var a = f+depth*(j*.2)
		_rect(a+UP*(3.7-j*.06)-X*5,X*10,Z*.038,c)
		for t in [-1,1]:
			_rect(a+X*t*5,UP*(3.7-j*.06),Z*.038,c)
	if s>0:
		_rect(f-X*5+UP*3.7,X*10,UP*.16,Color(WHITE,.43))

const MARK = [
	"101011101000100011101010111",
	"101010101000100010001010101",
	"101010101000100011100100101",
	"101010101000100010000100101",
	"010011101110111011100100111",
]
func _sponsor(center: Vector3,side: Vector3,front: Vector3,accent: Color):
	var a = center-side*2.095+front*.013
	_rect(a,side*4.19,UP*1.04,INK)
	_rect(a+UP*1.04,side*4.19,UP*.09,accent)
	for j in 5:
		for i in MARK[j].length():
			if MARK[j][i]=="1":
				var p = center+side*((i-13.5)*.127+(4-j)*.028)+UP*(.2+(4-j)*.14)+front*.037
				_rect(p,side*.129,UP*.144+side*.028,WHITE if i<20 else accent)

func _stand(p:Vector3,side:Vector3,front:Vector3,count:int,rows:int):
	var length = count*4.2
	var a = p-side*length*.5
	var size = side.abs()*length
	_box(p+UP*.57-front*.12,size+UP*1.14+front.abs()*.24,INK)
	for j in count:
		var q = a+side*((j+.5)*4.2)
		if j%2==0:
			_sponsor(q,side,front,GOLD if j%4==0 else RED)
		else:
			var col = GOLD if j%4==1 else Color("55decd")
			_rect(q-side*2.09+front*.04,side*4.18,UP*1.13,col)
			for k in 5:
				var r=q+side*(k*.68-1.45)+UP*.21+front*.08
				_rect(r,side*.36,UP*.7+side*.26,INK)
	var outfits = [INK,BLUE,RED,GOLD,WHITE,Color("58c9e2"),Color("c22c46")]
	var faces = [Color("edaf70"),Color("f9ce98"),Color("9e543a"),Color("62312a")]
	for j in rows:
		var q = a-front*(1.9+j*1.04)+UP*(j*.78+.45)
		_rect(q,side*length,-front*1.04,BLUE)
		_rect(q,side*length,-UP*.8,INK)
		for i in count*6:
			if i%24==0 or i%24==1:
				_rect(q+side*i*.7+UP*.02,side*.68,-front*1.03,ICE)
				continue
			var r = q+side*(i*.7+.36+rng.randf_range(-.055,.055))-front*.45
			var shirt = _choose(outfits)
			var face = _choose(faces)
			var head = r+UP*rng.randf_range(.77,1.07)
			_box(r+UP*.39,Vector3(.53,.73,.43),shirt)
			_box(head,Vector3(.4,.42,.4),face)
			_box(head+UP*.2,Vector3(.46,.17,.46),_choose([INK,INK,RED,GOLD,BLUE]))
			if rng.randf()<.35:
				for t in [-1,1]:
					_box(head+side*t*.314,Vector3(.13,.48,.13),shirt)
					_box(head+side*t*.314+UP*.28,Vector3(.14,.17,.14),face)
	for i in count:
		if i%3==1:
			var anchor = a+side*(i+.28)*4.2-front*(1.9+rows*1.04)+UP*(rows*.78)
			_box(anchor+UP*1.8,Vector3(.09,3.6,.09),INK)
			var f = anchor+UP*2.15
			_rect(f,side*2.13,UP*1.44,RED)
			for k in [0,1]:
				var w = .36 if k==0 else .19
				var offset = f+front*(k+1)*.025
				var col = WHITE if k==0 else INK
				_rect(offset+side*(.67-w*.5),side*w,UP*1.44,col)
				_rect(offset+UP*(.72-w*.5),side*2.13,UP*w,col)

func _fjord():
	_rect(Vector3(-150,-5,-200),X*300,Z*234,Color("54bed6"))
	for i in 110:
		_rect(Vector3(rng.randf_range(-78,78),-4.95,rng.randf_range(-L-61,-L-16)),X*rng.randf_range(1,9),Z*.22,ICE)
	for j in 2:
		for i in 14:
			var a = Vector3(i*18-119,-5,-105+j*39+rng.randf_range(-5,5))
			var h = rng.randf_range(11,32)*(1.0-j*.37)
			var col = Color("6294c1") if j==0 else Color("357493")
			var top = a+UP*h
			var left = a-X*24-Z*4
			var right = a+X*24-Z*4
			var ridge = a+X*7+Z*5
			_tri(left,ridge,top,col)
			_tri(top,ridge,right,col.darkened(.22))
			_tri(top,top.lerp(left,.29)+Z*.12,top.lerp(ridge,.22)+Z*.12,WHITE)
			_tri(top,top.lerp(ridge,.22)+Z*.12,top.lerp(right,.31)+Z*.12,ICE)
	for t in [-1,1]:
		for i in ceili(26*Pitch.KY):
			var q=Vector3(rng.randf_range(W+10,W+19)*t,0,L+3-i*2.8)
			for layer in 3:
				var a = q+UP*layer*1.55
				var top = a+UP*4.4
				_tri(a-X*1.9,top,a+X*1.9,Color("286760"))
				_tri(a-Z*1.9,top,a+Z*1.9,Color("17455b"))
