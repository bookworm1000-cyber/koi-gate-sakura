extends Node2D
var game
var ui=SystemFont.new()
var score_font=SystemFont.new()
const PAPER=Color("fff1d9")
const GOLD=Color("ffca76")
const INK=Color("061e27")
const PINK=Color("ffafc6")
const DIM=Color("426973")

func _ready():
    ui.font_names=PackedStringArray(["Yu Gothic UI","Meiryo","Noto Sans CJK JP"])
    ui.font_weight=700
    score_font.font_names=PackedStringArray(["Bahnschrift","Arial"])
    score_font.font_weight=700

func text(x,y,s,sz,c,big=false):
    var f=score_font if big else ui
    var w=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
    draw_string(f,Vector2(round(x-w*.5),y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func sakura(q,r,c):
    for i in 5:
        var axis=Vector2.from_angle(i*TAU/5-PI/2)
        var side=axis.orthogonal()
        var arr=[]
        for pt in [Vector2(0,0),Vector2(.57,.36),Vector2(.89,.29),Vector2(1,.106),Vector2(.82,0),Vector2(1,-.106),Vector2(.89,-.29),Vector2(.57,-.36)]:
            arr.append(q+(axis*pt.x+side*pt.y)*r)
        draw_colored_polygon(arr,c)
    draw_circle(q,r*.15,INK,true,-1,true)

# A very short contact flash and a tapered trail along the actual ball path.
func draw_strike(g):
    if not g.feedback or g.impact_age>=.21 or g.ended:return
    var warm=Color("ffca51") if g.perfect_hit else Color("ffdcc0")
    var fade=1.-smoothstep(.065,.21,g.impact_age)
    var center=g.camera.unproject_position(g.contact_point)
    var t=minf(1.,g.impact_age/.163)
    var radius=(18.+48.*(1.-pow(1.-t,2.)))*(1.09 if g.perfect_hit else .83)
    if t<1.:
        draw_arc(center,radius,0,TAU,36,Color(warm,.78*(1.-t)),3.*(1.-t)+.6,true)
        var n=10 if g.perfect_hit else 6
        for j in n:
            var d=Vector2.from_angle(TAU*(j+.3)/n)
            var v=center+d*(radius+4.)
            draw_line(v,v+d*(1.-t)*(14.+j%3*5.),Color(PAPER,1.-t),2.5,true)
    if g.trail.size()<3:return
    var x=g.camera.unproject_position(g.trail[0])
    for i in range(1,g.trail.size()):
        var y=g.camera.unproject_position(g.trail[i])
        var a=1.-float(i)/g.trail.size()
        if x.distance_squared_to(y)>.8:
            draw_line(x,y,Color(warm,.48*a*fade),a*13.+1.,true)
            draw_line(x,y,Color(PAPER,.83*a*fade),a*4.+.5,true)
        x=y

func _draw():
    if not game:return
    var g=game
    draw_strike(g)
    draw_rect(Rect2(0,0,800,80),g.colors.ink)
    for side in [-1,1]:
        draw_line(Vector2(400+side*168,40),Vector2(400+side*318,40),Color(g.colors.trim,.54),1.6)
        sakura(Vector2(400+side*141,41),13,g.colors.petal)
    text(400,57,str(roundi(g.roll)),46,PAPER.lerp(GOLD,clampf((g.score-g.roll)/500.,0.,.8)),true)
    if g.paused or g.ended:
        draw_rect(Rect2(0,0,800,1080),Color(INK,.69))
        sakura(Vector2(400,405),28,PINK)
        text(400,497,"終了" if g.ended else "一時停止",36,PAPER)
        if g.ended:
            text(400,565,str(g.score),50,GOLD,true)
            text(400,615,"最高  "+str(g.best),24,PAPER)
        else:
            text(400,565,"A・D   フリッパー       R   リセット",23,PAPER)
            text(400,615,"M   音 "+("OFF" if g.audio.muted else "ON")+"       V   視点       F   揺れ",23,PAPER)
        text(400,692,"Space  もう一度" if g.ended else "P  再開",26,PINK)
    elif g.waiting():
        if g.charge:
            draw_line(Vector2(286,1050),Vector2(514,1050),DIM,8.)
            draw_line(Vector2(286,1050),Vector2(286+228*g.sim.pull,1050),GOLD,8.)
        else:
            text(400,1063,"Space  発射",24,PAPER)
