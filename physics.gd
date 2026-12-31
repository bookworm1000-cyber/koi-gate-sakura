extends RefCounted
# Coordinates on the inclined playfield. +Y runs from the drain to the gate.
signal bell(normal:Vector2)
signal wheel(index:int)
signal rescue
signal gate
const BELL=Vector2(-.28,-1.02)
const BELL_R=.63
const WHEELS=[Vector2(-1.94,-2.01),Vector2(1.38,-2.01)]
const SAVE_Y=-5.57
const PACE=.85
var shield=false
var lit=[false,false]
var inside=[false,false]
var on_bell=false

signal knock(x:float,force:float)
signal hit(index:int, where:Vector2)
signal drain
signal kick
signal smash(point:Vector2,perfect:bool)
var strike_cooldown=0.
var R=.222
var substeps=4
var power=0.
const CX=-.28
const LOOP=4.45
const PINS=[Vector2(-1.96,-4.61),Vector2(1.40,-4.61)]
const BUMPERS=[Vector2(-1.47,2.48),Vector2(.93,2.48),Vector2(-.27,.92)]
var p=Vector2(3.4,-4)
var v=Vector2.ZERO
var arms=[0.0,0.0]
var down=[false,false]
var loading=true
var pull=0.0
var channel=-1.0
var speed=0.0
var chute=PackedVector2Array()
var length=PackedFloat32Array()
var walls=[]
var posts=[]
var cooldown=[0.,0.,0.,0.,0.]
var gate_armed=true
var parked=Vector2.ZERO
var stationary=0.0
var track_from=0.
var track=0
var height=0.0

func _init():
    # The launch guide runs behind the shrine, ending above the bridge.
    chute.append(Vector2(3.4,-4))
    for i in 25:
        chute.append(Vector2(2.18,4.37)+Vector2.from_angle(i*PI/48)*1.22)
    for i in 25:
        chute.append(Vector2(.52,4.79)+Vector2.from_angle(PI*.5+i*PI/48)*.8)
    length.append(0)
    for i in range(1,chute.size()):
        length.append(length[i-1]+chute[i].distance_to(chute[i-1]))
    for k in [-1,1]:
        var side=CX+k*2.77
        var pin=CX+k*1.68
        wall(Vector2(side,-.98),Vector2(side,-3.56),.078)
        wall(Vector2(side,-3.56),Vector2(pin,-4.28),.08)
        wall(Vector2(CX+k*3.14,3.4),Vector2(CX+k*3.14,-3.63),.07)
        wall(Vector2(CX+k*3.14,-3.63),Vector2(pin,-4.61),.07)
        wall(Vector2(pin,-4.28),Vector2(pin,-4.61),.09)
        var a=Vector2(CX+k*2.35,-2.49)
        var b=Vector2(CX+k*2.36,-3.52)
        var c=Vector2(CX+k*1.56,-4.013)
        wall(a,b,.072)
        wall(b,c,.072)
        wall(c,a,.071,3)
        for i in 3:
            posts.append([Vector2(CX+k*(2.67-i*.23),1.04-i*.36),.144,4])
        posts.append([Vector2(CX+k*1.23,4.45),.27,-1])
        posts.append([Vector2(CX+k*2.3,4.99),.33,-1])
    wall(Vector2(-3.42,3.4),Vector2(-3.42,5.78),.06)
    wall(Vector2(2.86,3.4),Vector2(2.86,5.78),.06)
    wall(Vector2(-3.42,5.78),Vector2(2.86,5.78),.06)
    for i in 3:
        posts.append([BUMPERS[i],.69 if i==2 else .601,i])

func wall(a,b,r,id=-1):
    walls.append([a,b,r,id,Rect2(a,b-a).abs().grow(r+R+.015)])

func serve():
    loading=true
    channel=-1.0
    p=Vector2(3.4,-4)
    v=Vector2.ZERO
    track=0
    pull=0
    gate_armed=true
    height=0
    stationary=0
    inside.fill(false)
    on_bell=false

func launch():
    if not loading:return
    loading=false
    power=pull
    speed=20.2+pull*6.5
    channel=-pull*.67
    v=Vector2(0,speed)

func elevation(q:Vector2):
    var t=(q.y-3.02)/1.8
    if t<0 or t>1: return 0.0
    return (.11+.18*sin(t*PI))*(1.-smoothstep(.61,.95,abs(q.x-CX)))*smoothstep(0,.16,minf(t,1-t))

func advance(dt:float):
    strike_cooldown=maxf(0,strike_cooldown-dt)
    for i in 5:cooldown[i]=maxf(0,cooldown[i]-dt)
    if loading:p.y=-4-pull*.67
    var started=loading
    for step in substeps:
        var h=dt/substeps
        for k in 2:
            var old=arms[k]
            arms[k]=move_toward(old,1. if down[k] else 0.,h*(14.0 if down[k] else 8.2))
            if not loading and channel<0 and track==0 and p.y< -3.4:
                flipper(k,(arms[k]-old)/h)
        if loading:continue
        # Keep the swing on real time, slow only motion on the playfield.
        h*=PACE
        if channel>=0 or (p.x>3.11 and channel>-.99):
            channel+=h*speed
            if channel<0:
                p=Vector2(3.4,-4+channel)
            elif channel>=length[-1]:
                p=chute[-1]
                v=Vector2(-1.7+pull*3.4,-speed*.59)
                channel=-1
            else:
                var i=clampi(length.bsearch(channel),1,length.size()-1)
                p=chute[i-1].lerp(chute[i],inverse_lerp(length[i-1],length[i],channel))
                height=.28*smoothstep(3.75,4.85,p.y)*smoothstep(.24,1.4,p.x)
            continue
        var before=p
        if track!=0:
            var t=clampf((p.y+.95)/5.59,0,1)
            v.y-=h*13
            p.y+=v.y*h
            p.x=lerpf(track_from,CX+track*(2.72+.21*sin(t*PI)-1.53*pow(t,4)),smoothstep(.0,.16,t))
            height=.134+.65*sin(t*PI)
            if p.y>=4.05 or v.y<=0:
                v=Vector2(-track*4.4,6.8)
                track=0
                height=0
            continue
        v.y-=16.5*h
        v*=1.-.10*h
        v=v.limit_length(27.5)
        p+=v*h
        if before.y<-.95 and p.y>=-.95 and abs(abs(p.x-CX)-2.72)<.47 and v.y>10.5:
            track_from=p.x
            track=1 if p.x>CX else -1
            v.y=maxf(15,v.y)
            kick.emit()
            continue
        for ob in walls:
            if ob[4].has_point(p):
                resolve(Geometry2D.get_closest_point_to_segment(p,ob[0],ob[1]),ob[2],ob[3])
        for ob in posts:
            if ob[0].distance_squared_to(p)<1:resolve(ob[0],ob[1],ob[2])
        if absf(p.x-BELL.x)<1.1 and absf(p.y-BELL.y)<1.1:
            resolve_bell(before)
        else:
            on_bell=false
        for i in 2:
            var d2=p.distance_squared_to(WHEELS[i])
            if not inside[i] and d2<.43*.43:
                inside[i]=true
                lit[i]=true
                shield=lit[0] and lit[1]
                wheel.emit(i)
            elif d2>.53*.53:inside[i]=false
        if shield and v.y<0. and p.y<=SAVE_Y+R+.08 and absf(p.x-CX)<1.22:
            p.y=SAVE_Y+R+.081
            v=Vector2(5.3 if p.x<CX else -5.3,18.7)
            shield=false
            lit.fill(false)
            rescue.emit()
        height=elevation(p)
        if abs(p.y-LOOP)>.42:gate_armed=true
        if gate_armed and ((before.y<LOOP and p.y>=LOOP) or (before.y>LOOP and p.y<=LOOP)):
            var x=lerpf(before.x,p.x,inverse_lerp(before.y,p.y,LOOP))
            if abs(x-CX)<1.23-.27-R+.004:
                gate_armed=false
                gate.emit()
        if p.y< -5.92:
            serve()
            drain.emit()
            return
    if loading or started or parked.distance_squared_to(p)>.018 or (p.y< -3.5 and down.has(true)):
        parked=p
        stationary=0
    else:
        stationary+=dt
        if stationary>1.12:
            v=Vector2(4.5 if p.x<CX else -4.5,8.3)
            stationary=0

func resolve(q:Vector2,r:float,id:int):
    var d=p-q
    if d.length_squared()>=pow(R+r,2):return
    var n=d.normalized()
    p=q+n*(R+r+.0001)
    var speed_in=-v.dot(n)
    if speed_in<=0:return
    v+=n*speed_in*1.78
    if id<0:
        if speed_in>4.:knock.emit(p.x,speed_in)
        return
    if cooldown[id]>0 or speed_in<.31:return
    cooldown[id]=.105
    v+=n*(maxf(4.4,9-speed_in*.25) if id<3 else 4.7)
    hit.emit(id,q)

func flipper(k:int,rate:float):
    var side=1 if k==0 else -1
    var a=PINS[k]
    var angle=-.35+arms[k]*.91
    var b=a+Vector2(side*cos(angle),sin(angle))*1.24
    var closest=Geometry2D.get_closest_point_to_segment(p,a,b)
    var d=p-closest
    if d.length_squared()>=pow(.205+R,2):return
    var n=d.normalized()
    p=closest+n*(R+.205+.0001)
    var surface=-(closest-a).orthogonal()*side*.91*rate
    var rel=(v-surface).dot(n)
    if rel<0:
        v-=1.55*n*rel
        if rate>0 and n.y>.28:
            v.y=maxf(v.y,13.7+closest.distance_to(a)*9.05)
            var reach=closest.distance_to(a)
            v.x+=side*(.69-reach)*5.6
            if strike_cooldown<=0:
                strike_cooldown=.14
                var sweet=reach>.88 and reach<1.225 and arms[k]<.65
                if sweet:v.y=maxf(v.y,26.25)
                smash.emit(p,sweet)




# Check the entire path so a tangential strike between substeps still rings.
func resolve_bell(before:Vector2):
    var reach=BELL_R+R
    var start=before-BELL
    var motion=p-before
    if start.length_squared()>pow(reach+.001,2):on_bell=false
    var contact=Geometry2D.get_closest_point_to_segment(BELL,before,p)-BELL
    if contact.length_squared()>reach*reach+.000001:
        if p.distance_to(BELL)>reach+.001:on_bell=false
        return
    var dist=motion.length_squared()
    var u=0.
    if dist>.0000000001 and start.length_squared()>reach*reach:
        var b=start.dot(motion)
        var d=maxf(0.,b*b-dist*(start.length_squared()-reach*reach))
        u=clampf((-b-sqrt(d))/dist,0.,1.)
    var n=(start+u*motion).normalized()
    if n==Vector2.ZERO:n=Vector2.DOWN
    var force=-v.dot(n)
    var fresh=not on_bell
    on_bell=true
    if force>0.:
        v+=n*force*1.78
        if force>.42 and fresh:v+=n*maxf(2.,5.2-force*.18)
    var rest=motion*(1.-u)
    p=BELL+n*(reach+.0005)+rest.slide(n)
    if fresh:bell.emit(n)
