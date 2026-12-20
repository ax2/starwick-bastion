extends Node2D

const C = preload("res://core/catalog.gd")
const FACE = preload("res://fonts/StarwickSC.ttf")
const Gallery=preload("res://ui/gallery.gd")
var gallery:=Gallery.new()
const INK = Color("091632")
const NIGHT = Color("101e3c")
const GOLD = Color("ffdc8b")
const CREAM = Color("fff3d2")
const BLUE = Color("a6c5ec")
const TEAL = Color("82f8e0")
const RED = Color("ff9790")
const EDGE = Color("50658c")
const CUTS = {
	"vanguard":[[0,507,1007,1536],[0,475,1024]],
	"sand":[[0,615,1254],[0,622,1254]],
	"isle":[[0,512,1024,1536],[0,512,1024]],
	"portrait":[[0,724,1448,2172],[0,724]],
	"elite":[[0,502,1024,1536],[0,512,1024]],
	"guard":[[0,410,836,1254],[0,410,811,1254]],
	"rift":[[0,419,827,1254],[0,398,814,1254]],
	"item":[[0,315,628,943,1254],[0,312,625,917,1254]]
}
var h := 1280.0
var t := 0.0
var hot := {}
var pressed := ""
var boxes := {}
var sprites := {}
var pin := Vector2.ZERO
var tip := ""
var tip_time := 0.0
var tip_at := 0.0
var theme_fx := true
var quality := 2
const BATTLE_MASKS=preload("res://ui/glyphs.svg")
const STAR=Rect2(16,16,128,128)
const DIAMOND=Rect2(176,16,128,128)
const DISC=Rect2(336,16,128,128)
const LIGHT=Rect2(496,16,128,128)
const CROSS=Rect2(656,16,128,128)
const RING=Rect2(816,16,128,128)
const PLATFORM=Rect2(16,176,224,108)
const VACANT=Rect2(272,176,224,108)
const LEVEL_STAR=Rect2(528,166,128,128)
const BADGE=Rect2(672,166,128,128)
const BAR_BG=Rect2(16,330,144,22)
const BAR_FG=Rect2(192,334,136,14)
const SHARD=Rect2(458,298,160,80)
const FACET=Rect2(650,298,160,80)
const RIPPLE=Rect2(852,300,76,76)
const BUBBLE=Rect2(938,300,76,76)
var canvas_offset:=Vector2.ZERO

func init_canvas():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fit_screen()
	get_viewport().size_changed.connect(fit_screen)

func fit_screen():
	var view := get_viewport_rect().size
	var space := Rect2(Vector2.ZERO,view)
	if OS.has_feature("mobile"):
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area():
			space = space.intersection(get_viewport().get_screen_transform().affine_inverse()*safe)
			if not space.has_area():
				space = Rect2(Vector2.ZERO,view)
	var factor := minf(space.size.x/720.0,space.size.y/1280.0)
	if factor <= 0:
		return
	h = clampf(space.size.y/factor,1280,1650)
	scale = Vector2.ONE*factor
	position = space.get_center()-Vector2(360,h*0.5)*factor
	queue_redraw()

func notify_player(message: String, y := -1.0):
	tip = message
	tip_time = 2.15
	tip_at = h-215 if y<0 else y

func show_tip():
	if tip_time <= 0:
		return
	var w := clampf(FACE.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x+66,190,675)
	panel(Rect2(360-w/2,tip_at-30,w,60),Color("06122df5"),GOLD,26,2)
	label(tip,360,tip_at,25,CREAM,w-26)

func panel(r: Rect2,fill: Color,edge:=Color.TRANSPARENT,radius:=15,border:=2):
	var key := [fill.to_rgba32(),edge.to_rgba32(),radius,border]
	if not boxes.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.set_corner_radius_all(radius)
		style.set_border_width_all(border if edge.a>0 else 0)
		style.border_color = edge
		boxes[key] = style
	draw_style_box(boxes[key],r)

func label(msg: String,x: float,y: float,size: int,color:=CREAM,width:=700.0,outline:=0):
	var actual := size
	var w := FACE.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x
	if w > width:
		actual = maxi(10,floori(size*width/w))
		w = FACE.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x
	var pos := Vector2(round(x-w*0.5),round(y+(FACE.get_ascent(actual)-FACE.get_descent(actual))*0.5))
	if outline>0:
		draw_string_outline(FACE,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,actual,outline,Color("081430"))
	draw_string(FACE,pos,msg,HORIZONTAL_ALIGNMENT_LEFT,-1,actual,color)

func glyph(region:Rect2,p:Vector2,half:Vector2,c:Color):
	draw_texture_rect_region(BATTLE_MASKS,Rect2(p-half,half*2),region,c)

func disc(p:Vector2,r:float,c:Color):
	if r>0:
		glyph(DISC,p,Vector2.ONE*r,c)

func ripple(p:Vector2,r:float,c:Color):
	if r>0:
		var mask:=BUBBLE if r<12 else (RIPPLE if r<46 else RING)
		glyph(mask,p,Vector2.ONE*(r*1.1 if r<46 else r),c)

func glow(p: Vector2,r: float,c: Color):
	if theme_fx and quality>0 and r>0:
		glyph(LIGHT,p,Vector2.ONE*r,c)

func mark(p: Vector2,r: float,c: Color):
	if r>=1.0:
		glyph(STAR,p,Vector2.ONE*r,c)

func gem(p: Vector2,r: float,c: Color):
	if r>=1.0:
		glyph(DIAMOND,p,Vector2.ONE*r,c)

func sprite(group: String,idx: int,p: Vector2,sz: float,tint:=Color.WHITE):
	if group=="leader":
		group="guard"
		idx+=6
	elif group in ["guard","elite"] and idx>=6:
		idx-=6 if group=="guard" else 3
		group="vanguard"
	elif group=="rift" and idx>=9:
		group="sand"
		idx-=9
	if group=="vanguard" and idx in [3,4]:
		# The tip of the raised spear and the lower hem of the adjacent dress
		# occupy the same columns on different rows of the atlas.
		var split := 645
		var full := Rect2(0,475,544,549) if idx==3 else Rect2(475,475,532,549)
		var factor := sz/full.size.y
		var origin := p-full.size*factor*.5
		for src in ([Rect2(0,475,544,split-475),Rect2(0,split,475,1024-split)] if idx==3 else [Rect2(544,475,463,split-475),Rect2(475,split,532,1024-split)]):
			var dst := Rect2(origin+(src.position-full.position)*factor,src.size*factor)
			draw_texture_rect_region(gallery.sheet("vanguard"),dst,src,tint)
		return
	var key := group+str(idx)
	if not sprites.has(key):
		var lines = CUTS.isle if group in ["solar","lunar","cog","oath"] else CUTS[group]
		var cols: int = lines[0].size()-1
		var col := idx%cols
		var row := int(idx/float(cols))
		var x: int = lines[0][col]
		var y: int = lines[1][row]
		var rect := Rect2(x,y,lines[0][col+1]-x,lines[1][row+1]-y)
		if group=="solar":
			var lefts := [0,549,1022,1536] if row==0 else [0,462,998,1536]
			rect=Rect2(lefts[col],0 if row==0 else 495,lefts[col+1]-lefts[col],495 if row==0 else 529)
		if group=="guard" and idx>=6:
			rect.position.x = [0,434,825][col]
			rect.size.x = [434,391,429][col]
		if group=="item" and idx>=12:
			rect.position.x = [0,311,627,924][col]
			rect.size.x = [311,316,297,330][col]
		var atlas := AtlasTexture.new()
		atlas.atlas=gallery.sheet(group)
		atlas.region = rect
		atlas.filter_clip = true
		sprites[key] = atlas
	var tex = sprites[key]
	var wh: Vector2 = tex.get_size()*sz/maxf(tex.get_width(),tex.get_height())
	draw_texture_rect(tex,Rect2(p-wh/2,wh),false,tint)

func icon(id: int,x: float,y: float,sz: float):
	sprite("item",id,Vector2(x,y),sz)

func interactive(key: String,r: Rect2):
	hot[key] = r

func query(p: Vector2) -> String:
	for key in hot:
		if hot[key].has_point(p):
			return key
	return ""

func button(key: String,r: Rect2,txt: String,style:="blue",fs:=30,item:=-1):
	interactive(key,r)
	var palette = {
		"blue":["122857","26519a","477aca","86b9ff"],
		"gold":["803c1d","ed9534","ffcf62","ffe9a4"],
		"mint":["0b4659","0a797d","18a59a","86ffe7"],
		"red":["682135","a6364b","cd5352","ffa790"],
		"dark":["081529","132345","20375c","57739b"],
		"off":["08152d","1c2a40","263755","3b5277"]
	}[style]
	var down := pressed==key
	var rr := r
	rr.position.y += 4 if down else 0
	rr.size.y -= 4 if down else 0
	var curve := mini(24,int(r.size.y*0.29))
	panel(rr,Color(palette[0]),Color("07142b"),curve,3)
	rr.size.y -= 5
	panel(rr,Color(palette[1]),Color(palette[3]),curve,3)
	var top := rr.grow(-5)
	top.size.y *= 0.55
	panel(top,Color(palette[2]),Color.TRANSPARENT,curve-4)
	var m := rr.get_center()
	var text_c := Color("532513") if style=="gold" else (BLUE if style=="off" else CREAM)
	var room := rr.size.x-20
	var pad := 0.0
	if item>=0:
		var side := minf(rr.size.y*.68,fs*1.56)
		var line := minf(room-side-8,FACE.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
		icon(item,m.x-(line+9)/2,m.y,side)
		pad = (side+9)*.5
	label(txt,m.x+pad,m.y,fs,text_c,room-pad*2,0 if style=="gold" else 3)

func meter(r: Rect2,f: float,c: Color):
	panel(r,INK,Color("040e24"),int(r.size.y/2),1)
	var inner := r.grow(-2)
	inner.size.x *= clampf(f,0,1)
	if inner.size.x>1:
		panel(inner,c,Color.TRANSPARENT,int(inner.size.y/2))
		inner.size.y *= 0.4
		panel(inner,Color(1,1,1,.25),Color.TRANSPARENT,int(inner.size.y/2))

func sky():
	var extent := get_viewport_rect().size / scale
	var bg := Rect2(Vector2(360,h*.5)-extent,extent*2)
	draw_rect(bg,Color("060f26"))
	var bleed: float = minf(100,maxf(0,position.y/scale.y))
	var city:=gallery.sheet("sky")
	var width := maxf(720,(h+bleed)*city.get_width()/city.get_height())
	draw_texture_rect(city,Rect2(360-width/2,-bleed,width,h+bleed),false)
	if theme_fx:
		for i in range([6,19,38][quality]):
			var p := Vector2(fposmod(i*159.3+sin(t+i)*8,720),fposmod(i*277-t*12,h))
			var a := .55+.44*sin(i*27+t*1.6)
			glow(p,14,Color(1,.75,.17,a*.6))
			mark(p,3.5+a*2,Color(1,.93,.67,a))
		for j in range(3):
			var cycle := fposmod(t*.15+.33*j,1.0)
			if cycle<.29:
				var v := cycle/.29
				var end := Vector2(-72+j*237+320*v,25+j*47+v*171)
				var light := sin(v*PI)
				draw_line(end-Vector2(80,43),end,Color(1,.82,.48,light*.48),2,true)
				mark(end,6,Color(1,.88,.53,light))
		glow(Vector2(368,(h+bleed)*.241-bleed),80+16*sin(t*2),Color(1,.82,.3,.44))

func veil():
	draw_rect(Rect2(-1800,-1000,4320,h+2000),Color("020a20cb"))
	hot.clear()

func title_rule(y: float,width:=480.0):
	for s in [-1,1]:
		draw_line(Vector2(360+s*22,y),Vector2(360+s*width*.5,y),Color("e4c376"),2,true)
		gem(Vector2(360+s*width*.5,y),5,GOLD)
	mark(Vector2(360,y),14,GOLD)
