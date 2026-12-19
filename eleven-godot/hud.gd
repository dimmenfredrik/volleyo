extends Node2D

var m
var state := "ready"
var seconds := 90.0
var half := 1
var pad := false
var muted := false
var scorer := 0

const INK := Color("111b34")
const SHADOW := Color(0.02,0.04,0.11,0.52)
const PAPER := Color("fff7e2")
const GOLD := Color("ffce38")
const CORAL := Color("ff584e")
const ICE := Color("69efd2")
const NAMES := ["GULL","THE TROLL","INKY","THE KING","BUCKET"]
const SKILLS := ["Dash","Charge","Snatch","Leap","Keeper"]
var font := ThemeDB.fallback_font

func _bar(x: float,y: float,w: float,h: float,col: Color,shadow := false) -> void:
	var sl := h * 0.23
	var pts := PackedVector2Array([Vector2(x+sl,y),Vector2(x+w+sl,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	if shadow:
		var shade = pts.duplicate()
		for i in shade.size():
			shade[i].y+=4
		draw_colored_polygon(shade,SHADOW)
	draw_colored_polygon(pts,col)

func _text(s: String,x: float,y: float,size: int,col: Color,weight := 2,slant := 0.0) -> void:
	var width := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos := Vector2(roundf(-width/2),roundf((font.get_ascent(size) - font.get_descent(size)) * 0.5))
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-slant,1),Vector2(x,y)))
	if weight > 0:
		draw_string_outline(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,weight,col)
	draw_string(font,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
	draw_set_transform(Vector2.ZERO)

func _score() -> void:
	var offset := -400 if state in ["play","ready"] else 0
	_bar(422+offset,14,425,48,INK,true)
	_bar(429+offset,19,129,38,GOLD)
	_bar(713+offset,19,129,38,CORAL)
	_text("GULLS",498+offset,37,23,INK,3,.17)
	_text("HEAT",782+offset,37,23,INK,3,.17)
	_text(str(m.score[0]),597+offset,37,31,PAPER,3)
	_text(str(m.score[1]),683+offset,37,31,PAPER,3)
	_bar(631+offset,36,17,4,GOLD)
	_bar(572+offset,62,130,26,INK,true)
	var sec := maxi(0,ceili(seconds))
	_text("H%d" % half,604+offset,74,15,GOLD)
	_text("%d:%02d" % [floori(sec/60.0),sec%60],661+offset,74,18,PAPER)
	if muted:
		_bar(1162,18,92,27,INK)
		_text("MUTED",1211,31,14,PAPER)

func _hint(x: float,y: float,key: String,what: String) -> void:
	var w := maxf(25,font.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x + 15)
	_bar(x,y-12,w,24,PAPER)
	_text(key,x+w*.5+3,y-1,14,INK,2)
	_text(what,x+w+11+font.get_string_size(what,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*.5,y-1,16,PAPER,1)

func _footer() -> void:
	_bar(-20,658,1320,62,INK)
	_hint(28,689,"LS" if pad else "WASD","Move")
	_hint(175,689,"RT" if pad else "Shift","Sprint")
	_hint(320,689,"A" if pad else "Space","Pass / Switch")
	_hint(535,689,"B" if pad else "J","Shoot / Tackle")
	_hint(729,689,"X" if pad else "K","Cross / Slide")
	_hint(915,689,"Y" if pad else "L","Skill")
	_hint(1022,689,"Start" if pad else "Esc","Pause")
	_hint(1150 if pad else 1163,689,"View" if pad else "M","Audio")

func _title(left: String,right: String) -> void:
	var lw := font.get_string_size(left,HORIZONTAL_ALIGNMENT_LEFT,-1,45).x
	var rw := font.get_string_size(right,HORIZONTAL_ALIGNMENT_LEFT,-1,45).x
	var w := lw+rw+88
	_bar(632-w/2,498,w,70,INK,true)
	for j in range(3):
		_bar(611-w/2-j*15,498,10,70,GOLD)
		_bar(657+w/2+j*15,498,10,70,CORAL)
	_text(left,629-rw/2,531,45,PAPER,5,.23)
	_text(right,651+lw/2,531,45,GOLD,5,.23)

func _prompt(label: String) -> void:
	var key := "A" if pad else "ENTER"
	_bar(506,580,258,47,GOLD,true)
	_bar(516,586,76,35,INK)
	_text(key,558,603,17,PAPER)
	_text(label,677,602,22,INK,3,.14)

func _live() -> void:
	var i: int = m.controlled
	var left: float = maxf(m.cd[i],0)
	var ready := left <= 0
	var col := ICE if ready else PAPER
	_bar(20,626,262,71,INK,true)
	_bar(31,636,7,45,GOLD)
	_text(NAMES[i],122,646,22,PAPER,3,.15)
	_text(("Y" if pad else "L")+"   "+SKILLS[i],106,674,16,GOLD)
	_text("READY" if ready else "%.1fs" % left,230,673,15,col)
	_bar(31,688,242,4,Color("415375"))
	var ratio := 1.0 - left / maxf(1,m.COOLDOWN[i])
	if ratio > 0:
		_bar(31,688,242 * ratio,4,col)
	var attack: bool = m.owner == i
	_bar(656,653,590,44,INK,true)
	_hint(680,675,"A" if pad else "Space","Pass" if attack else "Switch")
	_hint(826,675,"B" if pad else "J","Hold to shoot" if attack else "Tackle")
	_hint(994,675,"X" if pad else "K","Cross" if attack else "Slide")
	_hint(1104,675,"RT" if pad else "Shift","Sprint")
	if m.charge > 0 and attack:
		_bar(448,650,170,28,INK,true)
		_bar(454,656,158*clampf(m.charge,0,1),16,GOLD if m.charge < .85 else CORAL)

func _draw() -> void:
	if m == null:
		return
	if state in ["paused","over","half"]:
		draw_rect(Rect2(0,0,1280,720),SHADOW)
	_score()
	match state:
		"play":
			_live()
		"goal":
			_title("GULLS" if scorer == 0 else "HEAT","GOAL!")
		"ready":
			_title("VOLLEYO","ELEVEN")
			_prompt("KICK OFF")
			_footer()
		"paused":
			_title("MATCH","PAUSED")
			_prompt("RESUME")
			_footer()
			_bar(361,210,545,211,INK,true)
			_text("GULLS  /  SKILLS",640,244,24,GOLD,3,.16)
			_text("Gull dashes past defenders. Troll charges through.",640,289,18,PAPER,1)
			_text("Inky steals nearby balls. King leaps over tackles.",640,322,18,PAPER,1)
			_text("Hold %s for power. Aim left or right and release." % ("B" if pad else "J"),640,375,18,ICE,1)
		"half":
			_title("HALF","TIME")
			_prompt("CONTINUE")
		"over":
			var gap: int = m.score[0] - m.score[1]
			if gap == 0:
				_title("MATCH","DRAWN")
			else:
				_title("GULLS" if gap > 0 else "HEAT","WIN!")
			_prompt("REMATCH")
