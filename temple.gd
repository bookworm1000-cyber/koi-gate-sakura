extends Node3D
const P=preload("res://physics.gd")
const AMBER=Color("ffb844")
var hanger=Node3D.new()
var pivot=Node3D.new()
var light=OmniLight3D.new()
var age=9.
var side=1.
var spin=[0.,0.]
var rotors=[]
var frames=[]
var bar=Node3D.new()
var runners=[]
var timers=[0.,0.]
var lit=[false,false]
var playfield
var gold
var warm
var bronze
var dark

func finish(color,metal=.0,rough=.32,glow=.0):
    var m=StandardMaterial3D.new()
    m.albedo_color=Color(color)
    m.set_meta("original",color)
    m.set_meta("emission_power",glow)
    m.metallic=metal
    m.roughness=rough
    if glow>0:
        m.emission_enabled=true
        m.emission=Color(color)
        m.emission_energy_multiplier=glow
    return m

func piece(parent,mesh,mat,loc):
    var part=MeshInstance3D.new()
    part.mesh=mesh
    part.material_override=mat
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
    part.position=loc
    return part

func pearl(parent,mat,loc,r):
    var mesh=SphereMesh.new()
    mesh.radial_segments=12
    mesh.rings=6
    mesh.radius=r
    mesh.height=2.*r
    return piece(parent,mesh,mat,loc)

func ring(parent,mat,loc,r,tube):
    var mesh=TorusMesh.new()
    mesh.outer_radius=r+tube
    mesh.inner_radius=r-tube
    mesh.rings=48
    mesh.ring_segments=10
    return piece(parent,mesh,mat,loc)

func post(parent,mat,a,b,r):
    var mesh=CylinderMesh.new()
    mesh.radial_segments=16
    mesh.top_radius=r
    mesh.bottom_radius=r
    mesh.height=a.distance_to(b)
    var obj=piece(parent,mesh,mat,(a+b)*.5)
    obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
    return obj

func body():
    # Turned bronze profile. Each pair is radius and height from the lip.
    var profile=[Vector2(.04,.025),Vector2(.58,.025),Vector2(.627,.07),Vector2(.61,.122),Vector2(.55,.18),Vector2(.514,.28),Vector2(.488,.74),Vector2(.466,1.05),Vector2(.449,1.128),Vector2(.38,1.20),Vector2(.24,1.254),Vector2(.06,1.28),Vector2(0,1.28)]
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in range(profile.size()-1):
        for k in 64:
            for off in [Vector2i(0,0),Vector2i(1,1),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,0)]:
                var a=(k+off.x)*TAU/64
                var b=profile[j+off.y]
                var slope=(profile[j+1]-profile[j]).normalized()
                st.set_normal(Vector3(cos(a)*slope.y,-slope.x,sin(a)*slope.y))
                st.add_vertex(Vector3(b.x*cos(a),b.y,b.x*sin(a)))
    bronze.cull_mode=BaseMaterial3D.CULL_DISABLED
    piece(pivot,st.commit(),bronze,Vector3.ZERO)
    for band in [[.078,.616,.035],[.172,.563,.019],[.275,.516,.018],[.686,.495,.017],[.747,.493,.013],[1.085,.466,.023],[1.167,.417,.018],[1.246,.24,.025]]:
        ring(pivot,gold,Vector3.UP*band[0],band[1],band[2])
    for i in 4:
        var a=PI*.25+i*PI*.5
        var dir=Vector3(cos(a),0,sin(a))
        post(pivot,gold,dir*.52+Vector3.UP*.28,dir*.47+Vector3.UP*1.1,.018)
    for i in 18:
        var a=TAU*i/18
        for j in 2:
            var v=Vector3(cos(a),0,sin(a))*(.487-.012*j)
            pearl(pivot,gold,v+Vector3.UP*(.85+.136*j),.041)
    ring(pivot,gold,Vector3(0,1.364,0),.132,.049).rotation.x=PI*.5
    var red=finish("cf3323",.23,.41,.23)
    ring(pivot,red,Vector3.UP*1.27,.147,.037)
    var center=Vector3(0,.474,.519)
    post(pivot,gold,center-Vector3.BACK*.045,center+Vector3.BACK*.018,.182)
    post(pivot,dark,center+Vector3.BACK*.018,center+Vector3.BACK*.028,.145)
    for i in 5:
        var a=TAU*i/5.
        var bud=pearl(pivot,warm,center+Vector3(sin(a)*.075,cos(a)*.075,.035),.041)
        bud.scale.y=1.48
        bud.rotation.z=-a
    pearl(pivot,gold,center+Vector3.BACK*.069,.038)

func make_wheel(id):
    var pos=P.WHEELS[id]
    var mount=Node3D.new()
    add_child(mount)
    mount.position=Vector3(pos.x,.041,-pos.y)
    post(mount,dark,Vector3.ZERO,Vector3.UP*.028,.382)
    frames.append(ring(mount,gold,Vector3.UP*.037,.377,.022))
    var disk=Node3D.new()
    mount.add_child(disk)
    rotors.append(disk)
    var cherry=finish("f23c37",.05,.32,.47)
    var white=finish("fff1cf",.12,.3,.52)
    for j in 4:
        var blade=Node3D.new()
        disk.add_child(blade)
        blade.rotation.y=j*PI*.5
        var v=[Vector3.ZERO,Vector3(-.032,.014,-.218),Vector3(.22,.032,-.256),Vector3(.16,.057,-.022)]
        for k in 2:
            var st=SurfaceTool.new()
            st.begin(Mesh.PRIMITIVE_TRIANGLES)
            for a in [0,k+1,k+2]:
                st.set_normal(Vector3.UP)
                st.add_vertex(v[a])
            var mat=cherry if k==0 else white
            mat.cull_mode=BaseMaterial3D.CULL_DISABLED
            piece(blade,st.commit(),mat,Vector3.UP*.056)
    pearl(disk,gold,Vector3.UP*.103,.067)
    var bead=pearl(self,warm,Vector3.ZERO,.052)
    bead.hide()
    runners.append(bead)

func _ready():
    playfield=get_parent()
    gold=finish("ffbc49",.68,.24,.22)
    bronze=finish("3c887a",.52,.32,.10)
    dark=finish("0d2e39",.45,.32)
    warm=finish("ffce57",.22,.21,1.6)
    add_child(hanger)
    hanger.position=Vector3(P.BELL.x,.209,-P.BELL.y+.116)+Vector3(0,1.105,0).rotated(Vector3.RIGHT,-.293)
    hanger.add_child(pivot)
    pivot.scale.y=.877
    pivot.rotation.x=-.293
    pivot.position=Vector3(0,-1.105,0).rotated(Vector3.RIGHT,-.293)
    body()
    add_child(light)
    light.light_color=AMBER
    light.light_energy=0.
    light.omni_range=2.28
    light.position=Vector3(P.BELL.x,1.34,-P.BELL.y+.44)
    playfield.soft_shade(Vector3(P.BELL.x,.025,-P.BELL.y),2.06,2.03,.61)
    ring(self,gold,Vector3(P.BELL.x,.052,-P.BELL.y),P.BELL_R,.019)
    for i in 2:make_wheel(i)
    add_child(bar)
    bar.position=Vector3(P.CX,.22,-P.SAVE_Y)
    post(bar,gold,Vector3.LEFT*1.1,Vector3.RIGHT*1.1,.086)
    post(bar,warm,Vector3(-1.,.051,.012),Vector3(1.,.051,.012),.049)
    for sign_x in [-1,1]:
        pearl(bar,warm,Vector3(sign_x*1.1,0,0),.092)
    bar.hide()

func strike(normal):
    side=-1. if normal.x>.0 else 1.
    age=0.
    playfield.blossoms.ripple(Vector3(P.BELL.x,.20,-P.BELL.y),.96,AMBER)

func turn(i):
    spin[i]=(1. if i==0 else -1.)*21.
    if not lit[i]:
        lit[i]=true
        timers[i]=.38
    frames[i].material_override=warm

func rescue():
    lit.fill(false)
    for obj in frames:obj.material_override=gold
    playfield.blossoms.ripple(bar.position,.68,AMBER)
    bar.hide()

func reset():
    lit.fill(false)
    spin.fill(0.)
    timers.fill(0.)
    for obj in frames:obj.material_override=gold
    for bead in runners:bead.hide()
    bar.hide()
    age=9.
    hanger.rotation=Vector3.ZERO
    light.light_energy=0.

func tick(dt):
    age+=dt
    var s=exp(-age*2.8)*sin(age*18.)
    hanger.rotation.z=side*.175*s
    hanger.rotation.x=.11*s
    light.light_energy=2.55*exp(-age*5.)
    for i in 2:
        rotors[i].rotation.y+=spin[i]*dt
        spin[i]*=exp(-dt*2.25)
        timers[i]=maxf(0,timers[i]-dt)
        runners[i].visible=timers[i]>0
        if timers[i]>0:
            var u=1.-timers[i]/.38
            var start=rotors[i].get_parent().position
            runners[i].position=start.lerp(bar.position+Vector3.RIGHT*(2*i-1)*1.1,u)+Vector3.UP*(.13+.4*sin(PI*u))
    bar.visible=playfield.sim.shield
    if bar.visible:bar.scale.y=1.+.15*sin(8.*playfield.time)
