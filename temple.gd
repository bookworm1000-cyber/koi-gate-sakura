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
    # Radius, height and edge wear, from the open mouth to the crown.
    var profile=[
        Vector3(.438,.44,.0),Vector3(.49,.155,.0),Vector3(.532,.04,.07),
        Vector3(.557,.012,.35),Vector3(.598,.012,.42),Vector3(.623,.031,.7),
        Vector3(.627,.073,.45),Vector3(.612,.095,.38),Vector3(.588,.105,.24),
        Vector3(.57,.116,.14),Vector3(.564,.14,.06),Vector3(.572,.157,.37),
        Vector3(.567,.177,.49),Vector3(.54,.195,.19),Vector3(.514,.24,.07),
        Vector3(.48,.37,.035),Vector3(.454,.60,.0),
        Vector3(.452,.64,.02),Vector3(.466,.65,.32),Vector3(.466,.68,.33),
        Vector3(.449,.697,.045),Vector3(.417,.994,.03),Vector3(.421,1.017,.26),
        Vector3(.416,1.04,.25),Vector3(.399,1.06,.12),Vector3(.366,1.1,.03),
        Vector3(.294,1.138,.06),Vector3(.20,1.16,.05),
        Vector3(.134,1.17,.15),Vector3(.124,1.21,.28),Vector3(0,1.21,.06)
    ]
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for j in range(profile.size()-1):
        for k in 64:
            for off in [Vector2i(0,0),Vector2i(1,1),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,0)]:
                var a=(k+off.x)*TAU/64
                var i=j+off.y
                var b=profile[i]
                var prev=profile[maxi(i-1,0)]
                var next=profile[mini(i+1,profile.size()-1)]
                var slope=(Vector2(b.x-prev.x,b.y-prev.y).normalized()+Vector2(next.x-b.x,next.y-b.y).normalized()).normalized()
                st.set_normal(Vector3(cos(a)*slope.y,-slope.x,sin(a)*slope.y))
                st.set_color(Color(b.z,0.,0.))
                st.add_vertex(Vector3(b.x*cos(a),b.y,b.x*sin(a)))
    st.index()
    var casting=ShaderMaterial.new()
    casting.shader=preload("res://bronze.gdshader")
    piece(pivot,st.commit(),casting,Vector3.ZERO).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    var metal=finish("958061",.74,.45)
    var high=finish("c09758",.68,.38)
    var groove=finish("52432f",.5,.54)
    # Broad raised ribs divide the studded upper casting into four fields.
    for i in 4:
        var a=PI*.25+i*PI*.5
        var dir=Vector3(cos(a),0,sin(a))
        post(pivot,metal,dir*.493+Vector3.UP*.26,dir*.444+Vector3.UP*.65,.021)
        post(pivot,metal,dir*.444+Vector3.UP*.68,dir*.408+Vector3.UP*1.02,.023)
        for j in 3:
            var d=Vector3(cos(a+.366+j*.42),0,sin(a+.366+j*.42))
            for row in 2:
                var loc=d*(.437-.014*row)+Vector3.UP*(.777+.129*row)
                pearl(pivot,metal,loc,.05)
    # Cast loop and two flared feet above the shoulder.
    var hoop=ring(pivot,metal,Vector3(0,1.256,0),.113,.048)
    hoop.rotation.x=PI*.5
    hoop.scale.x=1.25
    for s in [-1.,1.]:
        post(pivot,metal,Vector3(.18*s,1.148,0),Vector3(.126*s,1.26,0),.046)
    # Worn striking boss with a recessed border.
    var center=Vector3(0,.431,.466)
    post(pivot,groove,center-Vector3.BACK*.05,center+Vector3.BACK*.022,.147)
    ring(pivot,metal,center+Vector3.BACK*.024,.136,.018).rotation.x=PI*.5
    var face=pearl(pivot,high,center+Vector3.BACK*.032,.107)
    face.scale.z=.32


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
    dark=finish("0d2e39",.45,.32)
    warm=finish("ffce57",.22,.21,1.6)
    add_child(hanger)
    hanger.position=Vector3(P.BELL.x,.372,-P.BELL.y+.38)+Vector3(0,1.127,0).rotated(Vector3.RIGHT,-.651)
    hanger.add_child(pivot)
    pivot.scale.y=.896
    pivot.rotation.x=-.651
    pivot.position=Vector3(0,-1.127,0).rotated(Vector3.RIGHT,-.651)
    body()
    add_child(light)
    light.light_color=AMBER
    light.light_energy=0.
    light.omni_range=2.28
    light.position=Vector3(P.BELL.x,1.34,-P.BELL.y+.44)
    playfield.soft_shade(Vector3(P.BELL.x,.025,-P.BELL.y),2.06,1.88,.43)
    playfield.soft_shade(Vector3(P.BELL.x,.032,-P.BELL.y+.12),1.56,1.04,.56)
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
    light.light_energy=1.74*exp(-age*5.)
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
