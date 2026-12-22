extends Node3D
## The ground in three looks: 0 brawl, 1 oddball, 2 rowdy. Each look is built the first
## time it is shown: one shader for the grass, one mesh for everything solid, one
## MultiMesh for all drawn cards (fans, flags, trees), one mesh each for boards and nets.
const Pitch = preload("res://pitch.gd")
const Atlas = preload("res://stadium/atlas.gd")
const Extra = preload("res://stadium/worlds_atlas.gd") # the drawings of the other grounds
const EXTRA = preload("res://stadium/worlds.png")
const Worlds = preload("res://stadium/worlds.gd")
const Venues = preload("res://run/venues.gd")
const W = Pitch.W
const L = Pitch.L
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
const SIDE = W+2.7 # face of the side boards
const END = L+3.4 # face of the boards behind the far goal
const NEAR = L+14.0 # how far the sides run past the near goal
const FANS = ["cyclops","crow","goat","fish","mushroom","rabbit","slug","turnip","croc","shag"]
const SEE = Vector3(0,-.767,-.642) # the match camera never turns, so cards can be sorted once
const SHEETS = [preload("res://stadium/brawl.png"),preload("res://stadium/oddball.png"),preload("res://stadium/rowdy.png")]
const PAINT = [
	{"ink":"0d0f1c","grass_a":"1f7d46","grass_b":"2a9150","apron":"3a4159","outer":"1b2032","chalk":"fffbe8","sky_a":"0d0f1c","sky_b":"0d0f1c","sky_c":"0d0f1c"},
	{"ink":"15122b","grass_a":"2f7f58","grass_b":"3a8d60","apron":"9a7c54","outer":"226846","chalk":"f4efdc","sky_a":"232a86","sky_b":"2f3aa6","sky_c":"4a5fd0"},
	{"ink":"3a1d4d","grass_a":"3fae62","grass_b":"54bd6c","apron":"ffd9c2","outer":"6fcf7c","chalk":"ffffff","sky_a":"8fdcff","sky_b":"49b4f5","sky_c":"ffffff"}]
var look := -1
var venue := &"" # the ground of this match, see run/venues.gd; the others are built like look 1
var place # what is shown now: the look at home, or the venue. The keys of sets, boards and corners.
var sets := {}
var grounds := [] # ground material of each built look
var quay := false # the final is played on a concrete quay
var fans := [] # card material of each built look, by look
var target := 0.0
var level := 0.0
var rng := RandomNumberGenerator.new()
var ink := Color.BLACK
var line := .09
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var cards := []
var puffs := {}

func _ready():
	get_viewport().msaa_3d = Viewport.MSAA_4X
	if look < 0:
		set_look(1)

func set_look(to: int):
	to = clampi(to,0,2)
	if to == look:
		return
	look = to
	_show()

## Moves the match to another ground (&"" is home).
func set_venue(kind: StringName):
	if kind != venue:
		venue = kind
		_show()

func _show():
	var to = look if venue == &"" or look != 1 else venue
	if place != null:
		sets[place].hide()
	place = to
	if not sets.has(to):
		_build()
		weather = &"-" # new materials: set the weather again
	sets[to].show()

func _away() -> bool:
	return place is StringName

func _paint() -> Dictionary:
	return Worlds.TABLE[venue].paint if _away() else PAINT[look]

func set_quay(on: bool):
	quay = on
	for mat in grounds:
		mat.set_shader_parameter("quay",1.0 if on else 0.0)

## How loud the crowd is, 0 to 1. It stays there until the next call.
## The living stadium follows the weather: gusts, cloud shadows, sweeping light and the crowd
## wave, all in the shaders (stadium/card.gdshader, stadium/ground.gdshader).
const SKIES := {
	&"": {"gusts": .35, "clouds": .5, "shine": 1.0, "wave": 1.0},
	&"wind": {"gusts": 1.0, "clouds": .7, "shine": .7, "wave": 1.0},
	&"rain": {"gusts": .5, "clouds": 1.0, "shine": .25, "wave": .0},
	&"snow": {"gusts": .3, "clouds": .8, "shine": .4, "wave": 1.0},
	&"heat": {"gusts": .05, "clouds": 0.0, "shine": 1.3, "wave": .0},
}
var weather := &"-"

func set_weather(kind: StringName):
	if kind == weather:
		return
	weather = kind
	var sky: Dictionary = SKIES.get(kind, SKIES[&""])
	for mat in fans + grounds:
		for key in sky:
			mat.set_shader_parameter(key, sky[key])

func cheer(amount: float):
	target = clampf(amount,0,1)

func _process(dt):
	_tumble(dt)
	if is_equal_approx(level,target):
		return
	level = move_toward(level,target,dt*(4.0 if target > level else 1.1))
	for mat in fans:
		mat.set_shader_parameter("cheer",level)

func _build():
	rng.seed = 90521+look+(10*Worlds.FLOOR.find(venue) if _away() else 0)
	ink = Color(_paint().ink)
	line = [.1,.085,.09][look]
	var root := Node3D.new()
	add_child(root)
	sets[place] = root
	corners[place] = []
	boards[place] = {}
	_ground(root)
	if _away():
		_world(root)
	else:
		[_brawl,_oddball,_rowdy][look].call(root)
	_goals()
	_commit(root,_material("solid",{"shade":Color("10132e") if look==0 else Color("1c1a52") if look==1 else Color("7a3f9a"),"depth":[.5,.34,.3][look],"gloss":.75 if look==2 else 0.0}))
	_boards(root)
	_nets(root)
	_cards(root)

# --- building blocks ---

func _material(file: String,values := {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://stadium/%s.gdshader" % file)
	for key in values:
		mat.set_shader_parameter(key,values[key])
	return mat

func _ground(root):
	var values := {"look":look,"pitch":Vector2(W,L),"kx":Pitch.KX}
	var paint := _paint()
	for key in paint:
		values[key] = Color(paint[key])
	if _away():
		var world: Dictionary = Worlds.TABLE[venue]
		var spots := []
		for s in Venues.find(venue).get("spots",[]):
			spots.append(Vector4(s[0].x,s[0].y,s[1].x,s[1].y))
		values.merge({"world":Worlds.FLOOR.find(venue),"stars":world.stars,"air":world.air,"lamps":0.0})
		if not spots.is_empty():
			values["spots"] = spots
	for p in [Vector3(-130,0,-130),Vector3(130,0,-130),Vector3(130,0,110),Vector3(-130,0,-130),Vector3(130,0,110),Vector3(-130,0,110)]:
		_vertex(p,UP,Color.WHITE)
	var mat := _material("ground",values)
	mat.set_shader_parameter("quay",1.0 if quay else 0.0)
	grounds.append(mat)
	_commit(root,mat)

func _commit(root,mat: Material,order := 0):
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mat.render_priority = order
	mesh.surface_set_material(0,mat)
	var instance := MeshInstance3D.new()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.mesh = mesh
	root.add_child(instance)
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	colors = PackedColorArray()
	uvs = PackedVector2Array()

func _vertex(p: Vector3,n: Vector3,col: Color,uv := Vector2.ZERO):
	vertices.append(p)
	normals.append(n)
	colors.append(col)
	uvs.append(uv)

func _face(pts: Array,n: Vector3,col: Color):
	# Fan of triangles, turned so the front looks along n.
	var flip: bool = (pts[1]-pts[0]).cross(pts[2]-pts[0]).dot(n) > 0
	for i in range(1,pts.size()-1):
		_vertex(pts[0],n,col)
		_vertex(pts[i+1 if flip else i],n,col)
		_vertex(pts[i if flip else i+1],n,col)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,col := Color.WHITE,r := Rect2(0,0,1,1)):
	var t := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
	var p := [a,b,c,d]
	for i in [0,1,2,0,2,3]:
		_vertex(p[i],UP,col,t[i])

## A convex outline in the plane u, v pushed along w, with an ink hull around it.
func _prism(o: Vector3,u: Vector3,v: Vector3,w: Vector3,outline: Array,col: Color,rim := -1.0):
	if rim < 0:
		rim = line
	var mid := Vector2.ZERO
	for p in outline:
		mid += p/outline.size()
	for hull in ([false,true] if rim > 0 else [false]):
		var pts := []
		var grown := []
		var m := outline.size()
		for i in m:
			var p: Vector2 = outline[i]
			if hull:
				var a: Vector2 = (p-outline[i-1]).orthogonal().normalized()
				var b: Vector2 = (outline[(i+1)%m]-p).orthogonal().normalized()
				if a.dot(p-mid) < 0:
					a = -a
				if b.dot(p-mid) < 0:
					b = -b
				p += (a+b)/maxf(.5,1+a.dot(b))*rim
			grown.append(p)
		var e: Vector3 = w.normalized()*rim if hull else Vector3.ZERO
		for p in grown:
			pts.append(o+u*p.x+v*p.y-e)
		var far := pts.map(func(p): return p+w+e*2)
		var turn := -1.0 if hull else 1.0
		var tone := Color(ink,0) if hull else col
		for i in m:
			var j := (i+1)%m
			var n: Vector2 = (grown[j]-grown[i]).orthogonal().normalized()
			if n.dot(grown[i]-mid) < 0:
				n = -n
			_face([pts[i],pts[j],far[j],far[i]],(u*n.x+v*n.y)*turn,tone)
		_face(pts,-w.normalized()*turn,tone)
		_face(far,w.normalized()*turn,tone)

func _pole(from: Vector3,to: Vector3,r: float,col: Color,rim := -1.0):
	var w := to-from
	var u := w.cross(X if absf(w.normalized().x) < .8 else UP).normalized()
	var v := w.cross(u).normalized()
	_prism(from,u,v,w,range(8).map(func(i): return Vector2.from_angle(i*TAU/8)*r),col,rim)

## A soft cushion with rounded edges, size from the centre to each face.
func _puff(at: Vector3,size: Vector3,col: Color):
	if not puffs.has(size):
		var pts := []
		var out := []
		var pow_ := func(x,e): return signf(x)*pow(absf(x),e)
		for j in 11:
			var b := lerpf(-PI/2,PI/2,j/10.0)
			for i in 16:
				var a := (i+.5)*TAU/16
				var f := Vector3(pow_.call(cos(b),.4)*pow_.call(cos(a),.4),pow_.call(sin(b),.4),pow_.call(cos(b),.4)*pow_.call(sin(a),.4))
				pts.append(f*size)
				out.append((Vector3(pow_.call(cos(b),1.6)*pow_.call(cos(a),1.6),pow_.call(sin(b),1.6),pow_.call(cos(b),1.6)*pow_.call(sin(a),1.6))/size).normalized())
		var a1 := PackedVector3Array()
		var n1 := PackedVector3Array()
		var a2 := PackedVector3Array()
		for j in 10:
			for i in 16:
				var q := [j*16+i,j*16+(i+1)%16,(j+1)*16+(i+1)%16,(j+1)*16+i]
				for k in [0,1,2,0,2,3]:
					a1.append(pts[q[k]])
					n1.append(out[q[k]])
				for k in [0,2,1,0,3,2]:
					a2.append(pts[q[k]]+out[q[k]]*line)
		puffs[size] = [a1,n1,a2]
	var move := Transform3D(Basis.IDENTITY,at)
	var blank := PackedVector2Array()
	blank.resize(puffs[size][0].size())
	for hull in 2:
		vertices.append_array(move*(puffs[size][2] if hull else puffs[size][0]))
		normals.append_array(puffs[size][1])
		var tone := PackedColorArray()
		tone.resize(blank.size())
		tone.fill(Color(ink,0) if hull else col)
		colors.append_array(tone)
		uvs.append_array(blank)

## Kinds: 0 still, 1 fan, 2 flag, 3 sways, 4 drifts.
func _card(name_: String,at: Vector3,height: float,kind := 0,flip := false,light := 1.0):
	var extra := Extra.RECT.has(name_)
	var r: Rect2 = Extra.RECT[name_] if extra else Atlas.RECT[look][name_]
	var wide := r.size.x/r.size.y*height*(.5 if kind==1 else 1.0)
	if kind == 2:
		at += X*wide*(-.39 if flip else .39) # the pole is at the edge of the drawing
	cards.append([at.dot(SEE),Transform3D(Basis.from_scale(Vector3(wide,height,1)),at),Color(r.position.x/2048,r.position.y/2048,r.size.x/2048,r.size.y/2048),Color(rng.randf(),kind+(10 if extra else 0),1 if flip else 0,light)])

func _cards(root):
	cards.sort_custom(func(a,b): return a[0] > b[0])
	for p in [Vector3(-.5,1,0),Vector3(.5,1,0),Vector3(.5,0,0),Vector3(-.5,1,0),Vector3(.5,0,0),Vector3(-.5,0,0)]:
		_vertex(p,Z,Color.WHITE,Vector2(p.x+.5,1-p.y))
	var mat := _material("card",{"atlas":SHEETS[look],"look":look,"cheer":level})
	if _away():
		mat.set_shader_parameter("extra",EXTRA)
		mat.set_shader_parameter("haze",Color(Worlds.TABLE[venue].haze))
		mat.set_shader_parameter("hazy",true)
	fans.append(mat)
	_commit(root,mat)
	var plain: MeshInstance3D = root.get_child(-1)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = plain.mesh
	many.instance_count = cards.size()
	for i in cards.size():
		many.set_instance_transform(i,cards[i][1])
		many.set_instance_color(i,cards[i][2])
		many.set_instance_custom_data(i,cards[i][3])
		if cards[i].size() > 4:
			corners[place].append({"many":many,"i":i,"home":cards[i][1],"data":cards[i][3],"spot":cards[i][4],"at":cards[i][1].origin,"v":Vector3.ZERO,"turn":0.0,"spin":0.0,"loose":false})
	many.custom_aabb = AABB(Vector3(-130,-20,-130),Vector3(260,60,260))
	plain.free()
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(instance)
	cards = []

## The three walls: middle of the board line, reading direction, away from the pitch, length.
func _walls() -> Array:
	var z := (NEAR-END)*.5
	return [[Vector3(0,0,-END),X,-Z,SIDE*2],[Vector3(-SIDE,0,z),-Z,-X,NEAR+END],[Vector3(SIDE,0,z),Z,X,NEAR+END]]

## A fan for this spot: yellow on the left, red on the right, a few strays.
func _fan(at: Vector3,height: float,light := 1.0):
	var team := 0 if at.x < 0 else 1
	if rng.randf() < .07:
		team = 1-team
	_card(FANS[rng.randi()%10]+str(team),at,height,1,at.x > 0,light)

const LEAN = .62 # boards tip back so the camera can read them
func _boards(root):
	var n := rng.randi()%8
	var walls := []
	for wall in _walls():
		var count := roundi(wall[3]/6.3)
		var step: float = wall[3]/count
		var front: Vector3 = -wall[2]
		for i in count:
			var a: Vector3 = wall[0]+wall[1]*(i*step-wall[3]*.5)
			var gap := .0
			var tip := 0.0
			var drop := 0.0
			if look == 1:
				gap = rng.randf_range(.3,.9)
				tip = rng.randf_range(-.16,.16)
				drop = rng.randf_range(-.08,.1)
			elif look == 2:
				gap = .22
			var r: Rect2 = Extra.RECT[venue+str(n%4)] if _away() else Atlas.RECT[look]["board%d" % (n%8)]
			var sheet := Vector2(2048,2048 if _away() else 1792)
			r = Rect2((r.position+Vector2(1,1))/sheet,(r.size-Vector2(2,2))/sheet)
			n += 3
			var at := func(s,t,up_): return a+wall[1]*s+UP*(.1+drop+t*1.3+up_)-front*(t*LEAN)+(front*.5+UP*.3).normalized()*.03
			walls.append([a+wall[1]*step*.5,wall[1],front])
			_quad(at.call(gap,1,tip),at.call(step-gap,1,-tip),at.call(step-gap,0,-tip),at.call(gap,0,tip),Color.WHITE,r)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = EXTRA if _away() else SHEETS[look]
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var whole := vertices.duplicate()
	var uv := uvs.duplicate()
	_commit(root,mat)
	var harm := []
	harm.resize(walls.size())
	harm.fill(0)
	boards[place] = {"walls":walls,"whole":whole,"now":whole.duplicate(),"uv":uv,"mat":mat,"node":root.get_child(-1),"harm":harm}

# --- things that break ---

const CRACK := 24.0 # m/s, a ball this fast knocks a board askew
const BREAK := 36.0 # m/s, ...and this fast breaks it at once
const TOP := 2.4 # m, higher balls fly over the boards
const NUDGE := 1.7 # m, this close to a corner flag knocks it over
var boards := {} # by look: every advertising board, and what is left of it
var corners := {} # by look: the four corner flags
var bits := [] # halves of broken boards: [node, speed, spin, on the ground]

## The ball hit the edge of the pitch. "crack" or "break" when a board took it, "" when not.
func ram(at: Vector2,speed: Vector2,height: float) -> String:
	if speed.length() < CRACK or height > TOP:
		return ""
	var b: Dictionary = boards[place]
	var from := Vector3(at.x,0,at.y)
	var best := -1
	var near := 5.0
	for i in b.walls.size():
		var gap: float = b.walls[i][0].distance_to(from)
		if gap < near:
			near = gap
			best = i
	if best < 0 or b.harm[best] > 1:
		return ""
	var gone: bool = speed.length() >= BREAK or b.harm[best] == 1
	b.harm[best] = 2 if gone else 1
	var i0 := best*6
	if gone:
		_halves(b,best)
		for k in 6:
			b.now[i0+k] = b.whole[i0]
	else: # it hangs by one corner
		var pin: Vector3 = b.whole[i0]
		var lean := Basis(b.walls[best][2],.2 if best%2 else -.2)
		if best%2 == 0:
			pin = b.whole[i0+1]
		for k in 6:
			b.now[i0+k] = pin+lean*(b.whole[i0+k]-pin)
	_redo(b)
	return "break" if gone else "crack"

func _redo(b: Dictionary):
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b.now
	arrays[Mesh.ARRAY_TEX_UV] = b.uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,b.mat)
	b.node.mesh = mesh

## Two pieces with a slanted break between them.
func _halves(b: Dictionary,which: int):
	var i0 := which*6
	var c := [b.now[i0],b.now[i0+1],b.now[i0+2],b.now[i0+5]] # top left, top right, low right, low left
	var t := [b.uv[i0],b.uv[i0+1],b.uv[i0+2],b.uv[i0+5]]
	var up_at := randf_range(.35,.6)
	var low_at := clampf(up_at+(.18 if randf() < .5 else -.18),.25,.75)
	for side in 2:
		var p := [c[0],c[0].lerp(c[1],up_at),c[3].lerp(c[2],low_at),c[3]] if side == 0 else [c[0].lerp(c[1],up_at),c[1],c[2],c[3].lerp(c[2],low_at)]
		var u := [t[0],t[0].lerp(t[1],up_at),t[3].lerp(t[2],low_at),t[3]] if side == 0 else [t[0].lerp(t[1],up_at),t[1],t[2],t[3].lerp(t[2],low_at)]
		var mid: Vector3 = (p[0]+p[1]+p[2]+p[3])/4
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		var pts := PackedVector3Array()
		var uv := PackedVector2Array()
		for k in [0,1,2,0,2,3]:
			pts.append(p[k]-mid)
			uv.append(u[k])
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,b.mat)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = mid
		sets[place].add_child(node)
		var along: Vector3 = b.walls[which][1]*(-1 if side == 0 else 1)
		bits.append([node,b.walls[which][2]*randf_range(1.2,2.0)+along*randf_range(1.5,3.5)+UP*randf_range(8,12),Vector3(randf_range(-7,7),randf_range(-3,3),randf_range(-7,7)),false])

## Something came past a corner flag at this speed (m/s). True when the flag went flying.
func knock_flag(at: Vector2,speed: Vector2) -> bool:
	for c in corners[place]:
		if not c.loose and c.spot.distance_to(at) < NUDGE:
			c.loose = true
			var out := Vector2(signf(c.spot.x),signf(c.spot.y))*.6+speed.normalized()*.4
			var hard := clampf(speed.length()/30,.35,1.2)
			c.v = Vector3(out.x,6+7*hard,out.y)
			c.spin = -signf(c.spot.x)*(5+7*hard)
			return true
	return false

func _tumble(dt: float):
	for bit in bits:
		if bit[3]:
			continue
		var node: MeshInstance3D = bit[0]
		bit[1].y -= 26*dt
		node.position += bit[1]*dt
		node.rotation += bit[2]*dt
		if bit[1].y < 0 and node.position.y < .12:
			bit[3] = true # it lies flat, tipped a little towards the camera
			node.position.y = .12
			node.basis = Basis(UP,randf_range(-.5,.5))*Basis(X,-1.2)
	for c in corners.get(place,[]):
		if not c.loose or c.v == Vector3.ZERO:
			continue
		c.v.y -= 26*dt
		c.at += c.v*dt
		c.turn += c.spin*dt
		if c.v.y < 0 and c.at.y <= 0:
			c.at.y = 0
			c.v = Vector3.ZERO
			c.turn = 1.45*signf(c.spin)
		var data: Color = c.data
		c.many.set_instance_transform(c.i,Transform3D(c.home.basis,c.at))
		c.many.set_instance_custom_data(c.i,Color(data.r,5,data.b,c.turn))

## Everything whole again, for a new match.
func mend():
	for bit in bits:
		bit[0].queue_free()
	bits.clear()
	for l in boards:
		var b: Dictionary = boards[l]
		if b.harm.any(func(h): return h > 0):
			b.harm.fill(0)
			b.now = b.whole.duplicate()
			_redo(b)
		for c in corners[l]:
			if c.loose:
				c.merge({"loose":false,"at":c.home.origin,"v":Vector3.ZERO,"turn":0.0},true)
				c.many.set_instance_transform(c.i,c.home)
				c.many.set_instance_custom_data(c.i,c.data)

func _board_body(wall,col: Color,top: Color):
	var a: Vector3 = wall[0]-wall[1]*wall[3]*.5
	_prism(a,wall[2],UP,wall[1]*wall[3],[Vector2(0,0),Vector2(0,.1),Vector2(LEAN,1.4),Vector2(LEAN+.3,1.4),Vector2(LEAN+.3,0)],col)
	_prism(a,wall[2],UP,wall[1]*wall[3],[Vector2(LEAN-.06,1.4),Vector2(LEAN+.36,1.4),Vector2(LEAN+.36,1.56),Vector2(LEAN-.06,1.56)],top)

func _goals():
	var post: Color = [Color("fffbe8"),Color("f4efdc"),Color("ffffff")][look]
	var back: Color = [Color("8792b3"),Color("a8794c"),Color("ff9cc2")][look]
	for s in [-1,1]:
		var z: float = L*s
		for t in [-1,1]:
			var bend: float = .12*t if look==1 and s<0 else 0.0
			_pole(Vector3(5.1*t,0,z),Vector3(5.1*t+bend,3.82,z),.14,post)
			_pole(Vector3(5.1*t,.06,z+.1*s),Vector3(5.1*t,.06,z+2*s),.07,back,.06)
			_pole(Vector3(5.1*t,0,z+2*s),Vector3(5.1*t,3.4,z+2*s),.07,back,.06)
			_pole(Vector3(5.1*t,3.78,z),Vector3(5.1*t,3.4,z+2*s),.07,back,.06)
			_card("flag%d" % (0 if s>0 else 1),Vector3((W+.16)*t,0,(L+.16)*s),2.3,2,t<0)
			cards[-1].append(Vector2(W*t,L*s)) # a corner flag: it can be knocked over
		_pole(Vector3(-5.24,3.84,z),Vector3(5.24,3.84+(.1 if look==1 and s<0 else 0.0),z),.14,post)
		_pole(Vector3(-5.1,3.4,z+2*s),Vector3(5.1,3.4,z+2*s),.06,back,.06)
		_pole(Vector3(-5.1,.06,z+2*s),Vector3(5.1,.06,z+2*s),.06,back,.06)

func _nets(root):
	for s in [-1,1]:
		var f: Vector3 = Z*s*L
		var d: Vector3 = Z*s*2
		var c := Color(1,1,1,1.0 if s<0 else .7)
		var top := UP*3.78
		var low := UP*3.4
		var h := X*5.05
		_quad(f+d+low-h,f+d+low+h,f+d+h,f+d-h,c,Rect2(0,0,10.1,3.4))
		_quad(f+top-h,f+top+h,f+d+low+h,f+d+low-h,c,Rect2(0,0,10.1,2.04))
		for t in [-1,1]:
			_quad(f+top+h*t,f+d+low+h*t,f+d+h*t,f+h*t,c,Rect2(0,0,2,3.6))
	_commit(root,_material("net",{"ink":ink,"diamond":look==2,"cord":Color("f6f2ea") if _away() else Color(PAINT[look].chalk)}),1)

# --- the three grounds ---

func _brawl(root):
	_floodlights(root) # first, while the buffers are empty
	var slate := Color("56607f")
	var rows := 13
	var deep := 1.75
	var rise := .64
	for wall in _walls():
		_board_body(wall,Color("2a3048"),Color("d93441") if wall[2].x>=0 else Color("f2b21a"))
		var a: Vector3
		for j in rows:
			var y: float = .55+j*rise
			var fade: float = 1.0-j*.055
			var r0: float = j*deep
			if wall[2].z < 0: # meet the side stands on the diagonal
				a = wall[0]-X*(SIDE+1.9+r0)-Z*1.9
				wall[3] = 2*(SIDE+1.9+r0)
			else:
				wall[3] = NEAR+END+1.9+r0
				a = Vector3(wall[0].x,0,NEAR if wall[0].x < 0 else -END-1.9-r0)+wall[2]*1.9
			_prism(a+wall[2]*r0,wall[2],UP,wall[1]*wall[3],[Vector2(0,0),Vector2(0,y),Vector2(deep,y),Vector2(deep,0)],slate.darkened(.12*(j%2)+(1-fade)*.75))
			var lip: Vector3 = a+wall[2]*r0+UP*(y+.01)
			_face([lip,lip+wall[1]*wall[3],lip+wall[1]*wall[3]+wall[2]*.2,lip+wall[2]*.2],UP,Color("9aa5c6").darkened((1-fade)*.8))
			var count: int = floori(wall[3]/1.72)
			for i in count:
				var along: float = (i+.5)*wall[3]/count
				var spot: Vector3 = a+wall[2]*(r0+deep*.55)+wall[1]*along+UP*y
				var world: float = spot.x if wall[2].z < 0 else spot.z
				if absf(fposmod(world+7.5,15.0)-7.5) < 1.2 and not (wall[2].x != 0 and spot.z < -END+2):
					continue
				if wall[2].z < 0 and absf(spot.x) > SIDE+1.2+r0:
					continue
				if wall[2].x != 0 and spot.z < -END-.6-r0:
					continue
				if rng.randf() < .09:
					_card("seat",spot,1.7,0,false,fade)
					continue
				_fan(spot+wall[1]*rng.randf_range(-.18,.18),rng.randf_range(2.75,3.1),clampf(fade+rng.randf_range(-.06,.04),0,1))
				if rng.randf() < .016 and j > 1 and absf(fposmod(spot.z+16.5,19.0)-9.5) > 5:
					_card("flag%d" % (0 if spot.x<0 else 1),spot+wall[2]*.3,5.2,2,rng.randf()<.5,fade)
			# Steps in the aisles.
			for k in range(-4,5):
				var c := k*15.0
				var p: Vector3 = (X*c+Z*a.z if wall[2].z<0 else X*a.x+Z*c)+wall[2]*r0
				if (wall[2].z<0 and absf(c) > SIDE+r0) or (wall[2].z==0 and (c < -END+2 or c > NEAR-2)):
					continue
				var w: Vector3 = wall[1]*1.5
				_prism(p-w*.5+UP*(y+.01),wall[2],UP,w,[Vector2(.05,0),Vector2(.05,.3),Vector2(.85,.3),Vector2(.85,0)],Color("f2c230").darkened((1-fade)*.8),.05)
				_prism(p-w*.5+UP*(y+.01),wall[2],UP,w,[Vector2(.9,0),Vector2(.9,.12),Vector2(1.7,.12),Vector2(1.7,0)],Color("8a94b4").darkened((1-fade)*.8),.05)
	_card("speaker",Vector3(-SIDE+1.0,0,-END+1.2),2.6)
	_card("speaker",Vector3(SIDE-1.0,0,-END+1.2),2.6,0,true)
	for spec in [["drum",-9.5,-END-1.0,1.9],["balls",9.5,L+4.6,1.6],["speaker",-16,L+5.2,2.6],["speaker",17,L+5.2,2.6],["drum",-11,L+4.8,1.9]]:
		_card(spec[0],Vector3(spec[1],.2,spec[2]),spec[3])

func _floodlights(root):
	for s in [-1,1]:
		for k in range(-2,3):
			var z := k*19.0-7.0
			var lamp := Vector3((SIDE+8.6)*s,0,z)
			_card("lamp",lamp+UP*3,6.4,0)
			var from := lamp+UP*8.2
			var to := Vector3(9.5*s,0,z+1.5)
			var across := (to-from).cross(SEE).normalized()
			var a := across*1.35
			var b := across*3.9
			# Half widths go along in the colour, so the shader can keep the edges straight.
			var n := 6
			for i in n:
				var t0 := i/float(n)
				var t1 := (i+1)/float(n)
				var w0 := lerpf(1.35,3.9,t0)/10
				var w1 := lerpf(1.35,3.9,t1)/10
				var p0 := from.lerp(to,t0)
				var p1 := from.lerp(to,t1)
				var quad := [[p0-a.lerp(b,t0),-w0,t0,w0],[p0+a.lerp(b,t0),w0,t0,w0],[p1+a.lerp(b,t1),w1,t1,w1],[p1-a.lerp(b,t1),-w1,t1,w1]]
				for q in [0,1,2,0,2,3]:
					_vertex(quad[q][0],UP,Color(quad[q][3],0,0),Vector2(quad[q][1],quad[q][2]))
	_commit(root,_material("beam",{"power":.5}),2)

func _oddball(_root):
	var wood := [Color("c79a63"),Color("a8794c"),Color("d8b27a"),Color("b98a5e"),Color("9c8f86")]
	for wall in _walls():
		# Hand-cut pickets behind the painted boards, no two alike.
		var s: float = -wall[3]*.5
		while s < wall[3]*.5:
			var w := rng.randf_range(.5,.85)
			var h := rng.randf_range(1.5,2.35)
			var tip := rng.randf_range(-.16,.16)
			_prism(wall[0]+wall[1]*s+wall[2]*(LEAN+.12),(wall[1]+UP*tip).normalized(),UP,wall[2]*.14,[Vector2(0,0),Vector2(0,h-.3),Vector2(w*rng.randf_range(.3,.7),h),Vector2(w,h-rng.randf_range(.2,.45)),Vector2(w,0)],wood[rng.randi()%5],.07)
			s += w+rng.randf_range(.12,.3)
		for k in roundi(wall[3]/6.3)+1:
			var p: Vector3 = wall[0]+wall[1]*(k*wall[3]/roundi(wall[3]/6.3)-wall[3]*.5)
			_pole(p+wall[2]*.2,p+wall[2]*(LEAN+rng.randf_range(0,.2))+UP*rng.randf_range(1.7,2.1),.12,wood[rng.randi()%5],.07)
	# Round hills on the horizon, houses on them, and a thin crowd that came anyway.
	for spec in [[-23,-48.2,5.4],[2,-49.6,6.6],[26,-48,5.0]]:
		_card("hill",Vector3(spec[0],-.4,spec[1]),spec[2])
	for spec in [[0,-27,-48.6,8.5],[2,-11.5,-50.2,9.5],[3,14,-50,8.2],[1,33,-46,8.2],[1,-38.2,-30,7.6],[3,-38.6,4,8],[0,-38,24,8],[2,38.6,-22,9],[0,38.8,12,8],[3,38,31,8]]:
		_card("house%d" % spec[0],Vector3(spec[1],0,spec[2]),spec[3],0,spec[1]>0)
	for spec in [[1,-36.5,-39,7],[0,-38.5,-18,7],[2,-39,-8,7.5],[1,-39.5,14,7],[2,-37,35,7],[0,37,-35,7],[2,39.5,-11,7.5],[1,39.5,0,7],[0,39,22,7],[2,36,40,7],[0,21,-47.5,6.5],[2,-19.5,-47.5,7]]:
		_card("tree%d" % spec[0],Vector3(spec[1],0,spec[2]),spec[3],3)
	var taken := []
	for spec in [[0,-33.5,-12,3],[2,33.6,-4,3.2],[1,-33,17,4],[0,34,20,3],[1,32.5,-30,4],[0,8,-44.5,2.8],[0,-14,L+5,2.8],[2,15,L+5.4,3.2]]:
		_card("odd%d" % spec[0],Vector3(spec[1],0,spec[2]),spec[3],0,spec[1]>0)
		taken.append(Vector3(spec[1],0,spec[2]))
	_card("moon",Vector3(-37.5,.5,-47.5),5.2)
	for s in [-1,1]:
		for k in range(-1,3):
			_card("lantern",Vector3((SIDE+1.5)*s,0,k*18-3),5.4,0,s>0)
	_crowd(taken)
	_card("balls",Vector3(8.5,0,L+4.2),1.6)
	for i in 70:
		var s := 1 if i%2 else -1
		_card("odd3",Vector3(s*rng.randf_range(SIDE+1.5,SIDE+13),0,rng.randf_range(-END,NEAR-5)),rng.randf_range(.9,1.6))
	for i in 5:
		_card("flag%d" % (i%2),Vector3([-17,17,-SIDE-6,SIDE+6,0][i],0,[-END-4,-END-4,-3,-16,-END-5.5][i]),5.5,2,i%3==1)

## The thin crowd that came anyway, not in front of the things in taken.
func _crowd(taken: Array,light := 1.0):
	for wall in _walls():
		for j in 4:
			var s: float = -wall[3]*.5+rng.randf()*2
			while s < wall[3]*.5-1:
				var spot: Vector3 = wall[0]+wall[1]*s+wall[2]*(2.3+j*1.9+rng.randf_range(-.4,.4))
				if rng.randf() < [.8,.5,.3,.16][j] and taken.all(func(p): return p.distance_to(spot) > 3):
					_fan(spot,rng.randf_range(2.7,3.3),light)
				s += rng.randf_range(2.0,3.6)

# --- the grounds of run/venues.gd ---

func _world(root):
	var world: Dictionary = Worlds.TABLE[venue]
	call("_fence_"+venue,root)
	var taken := []
	for t in world.things:
		var small: bool = t[3] < 6
		_card(t[0],Vector3(t[1],0 if small else -.4,t[2]),t[3],t[4] if t.size() > 4 else 0,t[1] > 0 and t[0] != "billboard",.94 if small else (.72 if t[2] < -46 else .82))
		if small:
			taken.append(Vector3(t[1],0,t[2]))
	_crowd(taken,.86)
	_card("balls",Vector3(8.5,0,L+4.2),1.6)
	if world.scatter != "":
		for i in 60:
			_card(world.scatter,Vector3((1 if i%2 else -1)*rng.randf_range(SIDE+2.5,SIDE+13),0,rng.randf_range(-END,NEAR-5)),rng.randf_range(.8,1.7),0,i%4 > 1)

## Calls make(where, along, away from the pitch) down every wall, every step metres.
func _along(step: float,make: Callable):
	for wall in _walls():
		var n := roundi(wall[3]/step)
		for i in n:
			make.call(wall[0]+wall[1]*((i+.5)*wall[3]/n-wall[3]*.5),wall[1],wall[2])

func _box(at: Vector3,along: Vector3,out: Vector3,size: Vector3,col: Color,rim := .07):
	_prism(at-along*size.x*.5,along,UP,out*size.z,[Vector2(0,0),Vector2(0,size.y),Vector2(size.x,size.y),Vector2(size.x,0)],col,rim)

func _fence_dunes(_root): # a low clay wall, and the ribs of something large
	_along(4.2,func(at,along,out): _box(at+out*(LEAN+.15),along,out,Vector3(4.15,rng.randf_range(1.3,1.7),.7),[Color("c98a52"),Color("d59a60"),Color("bd7c48")][rng.randi()%3]))
	_along(3.1,func(at,along,out):
		var bone := Color("f3ead2")
		var h := rng.randf_range(.85,1.1)
		var a: Vector3 = at+out*1.9
		_pole(a,a+out*.7+UP*1.6*h,.2,bone,.07)
		_pole(a+out*.7+UP*1.6*h,a+out*.4+UP*2.9*h,.16,bone,.07)
		_pole(a+out*.4+UP*2.9*h,a-out*.5+UP*3.7*h+along*.1,.1,bone,.07))

func _fence_lava(_root): # six-sided columns of basalt, some still hot on top
	_along(1.25,func(at,_along_,out):
		var a: Vector3 = at+out*rng.randf_range(1.25,1.7)
		var h := rng.randf_range(1.5,3.3)
		var stone: Color = [Color("4c3e5a"),Color("5a4a68"),Color("433650")][rng.randi()%3]
		var shape := range(6).map(func(i): return Vector2.from_angle(i*TAU/6)*.66)
		_prism(a,X,Z,UP*h,shape,stone,.07)
		if rng.randf() < .22:
			_prism(a+UP*h,X,Z,UP*.12,shape.map(func(p): return p*.8),Color("ff9a3a"),0))

func _fence_city(root): # a tall cage, so the ball comes back
	_along(4.2,func(at,along,out): _pole(at+out*.95-along*2.1,at+out*.95-along*2.1+UP*4.6,.12,Color("7f8bb0"),.06))
	for wall in _walls():
		for y in [1.75,4.6]:
			var a: Vector3 = wall[0]+wall[2]*.95+UP*y
			_pole(a-wall[1]*wall[3]*.5,a+wall[1]*wall[3]*.5,.09,Color("9aa5c6"),.05)
	_commit(root,_material("solid",{"shade":Color("1c1a52"),"depth":.34}))
	for wall in _walls():
		var a: Vector3 = wall[0]+wall[2]*.95-wall[1]*wall[3]*.5
		var b: Vector3 = a+wall[1]*wall[3]
		_quad(a+UP*4.6,b+UP*4.6,b+UP*1.75,a+UP*1.75,Color(1,1,1,.55),Rect2(0,0,wall[3],2.85))
	_commit(root,_material("net",{"ink":ink,"diamond":true,"cord":Color("c9d2ea")}),1)

func _fence_moon(_root): # steel posts with a light on each
	_along(3.15,func(at,along,out):
		var a: Vector3 = at+out*1.1
		_pole(a,a+UP*2.7,.14,Color("b9b6d6"),.06)
		_prism(a+UP*2.7-X*.26-Z*.26,X,Z,UP*.5,[Vector2(0,0),Vector2(.52,0),Vector2(.52,.52),Vector2(0,.52)],Color("8ff5e4") if rng.randf() < .8 else Color("ff8fb5"),.07)
		for y in [1.0,1.9]:
			_pole(a-along*1.6+UP*y,a+along*1.6+UP*y,.07,Color("8f8bb5"),.05))

func _fence_ice(_root): # sawn blocks, stacked by someone with mittens
	for row in 2:
		_along(2.4+row*.5,func(at,along,out): 
			if row == 0 or rng.randf() < .6:
				_box(at+out*(1.1+row*.1)+UP*row*1.3,along,out,Vector3(2.3+row*.3,1.3-row*.25,1.1),[Color("bfe2f0"),Color("a9d3e8"),Color("d6eef7")][rng.randi()%3]))

func _fence_bog(_root): # stakes rammed into the mud
	_along(.95,func(at,along,out):
		var a: Vector3 = at+out*1.2
		_pole(a,a+UP*rng.randf_range(1.5,2.7)+along*rng.randf_range(-.18,.18)+out*rng.randf_range(0,.3),.32,[Color("7a5a40"),Color("8b6a4a"),Color("695040"),Color("6f7a4a")][rng.randi()%4],.07))

func _rowdy(_root):
	var candy := [Color("ff8fb5"),Color("fff1d8"),Color("7fd6f7"),Color("ffd65c"),Color("a5e8b5")]
	for wall in _walls():
		_board_body(wall,Color("fff1d8"),Color("ff5d73") if wall[2].x>=0 else Color("ffd23f"))
		var count := roundi(wall[3]/6.3)
		for j in 5:
			for i in count:
				var at: Vector3 = wall[0]+wall[1]*((i+.5)*wall[3]/count-wall[3]*.5)+wall[2]*(2.9+j*1.85)+UP*(j*.72)
				var long: float = wall[3]/count*.5-.05
				_puff(at,wall[1].abs()*long+UP*.8+wall[2].abs()*1.0,candy[(j+(i%2)*2)%5])
			var seats := floori(wall[3]/1.95)
			for i in seats:
				if rng.randf() < .1:
					continue
				var s: float = (i+.5)*wall[3]/seats-wall[3]*.5
				_fan(wall[0]+wall[1]*(s+rng.randf_range(-.2,.2))+wall[2]*(3.0+j*1.85)+UP*(j*.72+.78),rng.randf_range(2.8,3.15))
		for i in count+1:
			var p: Vector3 = wall[0]+wall[1]*(i*wall[3]/count-wall[3]*.5)
			if i%2 == 0:
				_card("flag%d" % (0 if p.x<0 or (p.x==0 and i%4==0) else 1),p+wall[2]*12.6,7,2,p.x<0)
	# Bunting across the stands, always square to the camera.
	for s in [-1,1]:
		for k in 8:
			var z := -END+4+k*11.5
			_bunting(Vector3((SIDE+.9)*s,3.6,z),Vector3((SIDE+12.2)*s,7.6,z))
	for k in 4:
		_bunting(Vector3(-SIDE+k*SIDE*.5,4.4,-END-1.4),Vector3(-SIDE+(k+1)*SIDE*.5,4.4,-END-1.4))
	for s in [-1,1]:
		for i in 11:
			_card("tree%d" % (rng.randi()%3),Vector3(s*(SIDE+14.5+rng.randf_range(0,2.2)),0,-END-4+i*8.6+rng.randf_range(-1.5,1.5)),rng.randf_range(7,9),3)
		_card("happy3",Vector3(s*(SIDE+14),0,6+s*9),7,0)
		_card("happy4",Vector3(s*(SIDE+13.8),0,-17+s*4),6,3)
		_card("happy2",Vector3(s*(SIDE+3.4),1,-END-3),7.5,3)
		for i in 4:
			_card("happy%d" % (i%2),Vector3(s*(50+(i%2)*6),-3,-38+i*17),rng.randf_range(7,10),4)
	for spec in [["balls",9,L+4.4,1.7],["happy2",-15,L+5.4,5.5],["happy3",17,L+6.2,5.6]]:
		_card(spec[0],Vector3(spec[1],0,spec[2]),spec[3])
	for i in 5:
		_card("tree%d" % (i%3),Vector3(-24+i*12,0,-END-13.5),6.5,3)

func _bunting(a: Vector3,b: Vector3):
	var candy := ["ff5d73","ffd23f","4cc9f0","ffffff","49c97a","b48cf0"]
	var down := Vector3(0,-.642,.767) # straight down on the screen
	var n := 9
	var sag := func(t): return a.lerp(b,t)+down*sin(t*PI)*1.1
	var lift := -SEE*.03
	_pole(Vector3(a.x,0,a.z),a,.09,Color.WHITE,.07)
	_pole(Vector3(b.x,0,b.z),b,.09,Color.WHITE,.07)
	for i in n:
		var p: Vector3 = sag.call(i/float(n))
		var q: Vector3 = sag.call((i+1)/float(n))
		_face([p,q,q+down*.09,p+down*.09],-SEE,Color(ink,0))
		var l := p.lerp(q,.1)
		var r := p.lerp(q,.9)
		var m := p.lerp(q,.5)+down*1.15
		_face([l,r,m],-SEE,Color(ink,0))
		var mid := (l+r+m)/3
		_face([mid.lerp(l,.78)+lift,mid.lerp(r,.78)+lift,mid.lerp(m,.78)+lift],-SEE,Color(candy[i%6]))
