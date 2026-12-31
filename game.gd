extends Node3D
const Physics=preload("res://physics.gd")
var sim=Physics.new()
var colors=preload("res://colors.gd").new()
var temple=preload("res://temple.gd").new()
var score=0
var best=0
var remaining=3
var paused=false
var ended=false
var charge=false
var flare=0.
var save=0.
var time=0.
var view=0
var yaw=0.
var cam_angle=.58
var lift=[0.,0.,0.]
var ball
var light
var shadow
var clear_ball
var audio=preload("res://audio.gd").new()
var markers=[]
var dragged=0.
@onready var camera=$Camera
@onready var blossoms=$Blossoms
@onready var hud=$Overlay/HUD

func _ready():
    if not OS.get_cmdline_user_args().has("--test"):
        get_window().title="KOI GATE   /   Sakura"
    studio()
    add_child(temple)
    sim.bell.connect(strike_bell)
    sim.wheel.connect(turn_wheel)
    sim.rescue.connect(save_ball)
    sim.gate.connect(pass_gate)
    sim.hit.connect(rebound)
    sim.smash.connect(smash)
    sim.drain.connect(drain)
    sim.kick.connect(rail)
    sim.knock.connect(knock)
    for i in 3:
        var lamp=OmniLight3D.new()
        add_child(lamp)
        var pin=sim.BUMPERS[i]
        lamp.position=Vector3(pin.x,1.05,-pin.y)
        lamp.light_color=[Color("ff96be"),Color("69ffed"),Color("ffdd73")][i]
        lamp.omni_range=2.18
        lamp.light_energy=0.
        lamps.append(lamp)
    add_child(pulse_light)
    pulse_light.light_energy=0.
    pulse_light.omni_range=1.68
    add_child(audio)
    colors.setup(self)
    sync()
    hud.game=self
    if FileAccess.file_exists("user://best.txt"):
        best=FileAccess.get_file_as_string("user://best.txt").to_int()

func material(hex:String,metallic=.0,rough=.34):
    var mat=StandardMaterial3D.new()
    mat.albedo_color=Color(hex)
    mat.metallic=metallic
    mat.roughness=rough
    return mat

func mesh_node(shape,mat,pos):
    var n=MeshInstance3D.new()
    shape.material=mat
    n.mesh=shape
    add_child(n)
    n.position=pos
    return n

func sphere(r):
    var orb=SphereMesh.new()
    orb.radius=r
    orb.height=r*2
    return orb

func soft_shade(pos,width,depth,opacity):
    var plane=PlaneMesh.new()
    plane.size=Vector2(width,depth)
    var shader=Shader.new()
    shader.code="""shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform float weight;
void fragment(){
    ALBEDO=vec3(.006,.014,.025);
    ALPHA=weight*(1.0-smoothstep(.12,.5,distance(UV,vec2(.5))));
}"""
    var m=ShaderMaterial.new()
    m.shader=shader
    m.set_shader_parameter("weight",opacity)
    var node=mesh_node(plane,m,pos)
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return node

func studio():
    var world=WorldEnvironment.new()
    var env=Environment.new()
    world.environment=env
    add_child(world)
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("092430")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("e5f0ff")
    env.ambient_light_energy=.27
    env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
    var sky=Sky.new()
    var sky_mat=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color("6b97cb")
    sky_mat.sky_horizon_color=Color("fff7db")
    sky_mat.ground_horizon_color=Color("bbdee8")
    sky_mat.ground_bottom_color=Color("092233")
    sky_mat.ground_curve=.20
    sky_mat.sky_curve=.3
    sky.sky_material=sky_mat
    sky_mat.energy_multiplier=.46
    env.sky=sky
    for i in 2:
        var sun=DirectionalLight3D.new()
        add_child(sun)
        sun.rotation_degrees=[Vector3(-56,-38,0),Vector3(-38,158,0)][i]
        sun.light_color=Color("ffe8ce" if i==0 else "cdeaff")
        sun.light_energy=[.63,.24][i]
        sun.shadow_enabled=i==0
        sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
        sun.directional_shadow_max_distance=37
        sun.shadow_bias=.032
        sun.shadow_normal_bias=.53
    light=OmniLight3D.new()
    add_child(light)
    light.position=Vector3(-.28,2.5,-3.42)
    light.omni_range=5.3
    light.light_color=Color("ff9d98")
    var floor_shape=PlaneMesh.new()
    floor_shape.size=Vector2(48,48)
    var fabric=ShaderMaterial.new()
    fabric.shader=Shader.new()
    fabric.shader.code="""shader_type spatial;
render_mode unshaded;
uniform bool original=false;
uniform vec4 cloth : source_color = vec4(1.);
void fragment(){
 vec2 p=(UV-.5)*48.;
 vec2 uv=p/1.16;
 float lines=0.;
 for(int j=0;j<3;j++){
   float row=floor(uv.y*3.)+float(j);
   vec2 q=vec2(fract(uv.x+row*.5)-.5,uv.y-row/3.);
   float r=length(q);
   if(r<.5){lines=1.-smoothstep(.012,.085,abs(fract(r*9.)-.5));}
 }
 vec3 c=mix(vec3(.08,.27,.28),vec3(.015,.08,.115),smoothstep(2.,10.,length(p)));
 ALBEDO=original ? c+lines*vec3(.012,.023,.026) : mix(cloth.rgb*1.6,cloth.rgb,smoothstep(2.,10.,length(p)))+lines*vec3(.013,.016,.018);
}"""
    colors.fabric=fabric
    mesh_node(floor_shape,fabric,Vector3(0,-1.08,0))
    soft_shade(Vector3(0,-1.07,.22),12.8,21,.87)
    for q in sim.BUMPERS:soft_shade(Vector3(q.x,.017,-q.y),2.15,2.15,.51)
    for i in [-1,1]:
        soft_shade(Vector3(-.28+i*1.23,.022,-4.45),1.15,1.14,.51)
        soft_shade(Vector3(-.28+i*2.33,.022,-4.99),1.28,1.3,.5)
    var chrome=ShaderMaterial.new()
    chrome.shader=Shader.new()
    chrome.shader.code="""shader_type spatial;
render_mode unshaded;
uniform vec4 tint : source_color=vec4(1.);
void fragment(){
 vec3 n=normalize(NORMAL);
 vec3 r=reflect(-VIEW,n);
 float t=smoothstep(-.18,.09,r.y+.16*r.x);
 vec3 col=mix(vec3(.23,.35,.48),vec3(.97,.985,1.),t);
 col-=vec3(.2,.17,.11)*smoothstep(.42,1.,r.y);
 col+=.52*pow(max(0.,dot(n,normalize(vec3(-.36,.38,.83)))),84.);
 col+=vec3(.53,.34,.12)*pow(max(0.,dot(n,normalize(vec3(.51,-.49,.61)))),16.);
 col+=vec3(.3,.53,.6)*pow(1.-n.z,3.);
 ALBEDO=mix(tint.rgb,col*tint.rgb,smoothstep(.04,.33,n.z));
}"""
    ball=mesh_node(sphere(sim.R),chrome,Vector3.ZERO)
    # When the sphere is behind a tall target, keep its silhouette readable.
    clear_ball=ShaderMaterial.new()
    clear_ball.shader=Shader.new()
    clear_ball.shader.code=chrome.shader.code.replace("render_mode unshaded;","render_mode unshaded, depth_test_disabled, depth_draw_never;").replace("ALBEDO=mix(tint.rgb","ALPHA=1.; ALBEDO=mix(tint.rgb")
    clear_ball.render_priority=6
    shadow=soft_shade(Vector3.ZERO,.83,.76,.68)
    # Three physical indicator lamps in the apron.
    for i in 3:
        var mat=material("ffdb88",.24)
        mat.emission_enabled=true
        mat.emission=Color("ffac4d")
        var bulb=mesh_node(sphere(.089),mat,Vector3(1.49+i*.37,.175,5.41))
        bulb.scale.y=.46
        markers.append(bulb)
    # A small enamel cherry blossom inset on the left apron.
    var glaze=material("ff9fba",.09,.32)
    colors.glaze=glaze
    glaze.emission_enabled=true
    glaze.emission=Color("ff8da8")
    glaze.emission_energy_multiplier=.52
    var hub=Vector3(-2.42,.17,5.41)
    for i in 5:
        var a=i*TAU/5
        var petal=mesh_node(sphere(.087),glaze,hub+Vector3(sin(a),0,-cos(a))*.111)
        petal.scale=Vector3(.79,.34,1.18)
        petal.rotation.y=-a
    var inlay=material("ffd786",.23)
    mesh_node(sphere(.045),inlay,hub+Vector3.UP*.021)
    for k in [-1,1]:
        var stroke=BoxMesh.new()
        stroke.size=Vector3(.46,.013,.024)
        mesh_node(stroke,inlay,hub+Vector3(k*.575,0,0))
    # The rounded brass edge follows the launch guide.
    var brass=material("ffd071",.64,.18)
    colors.edge=brass
    var prev=Vector3.ZERO
    for i in range(1,sim.chute.size()):
        var q=sim.chute[i]
        var tangent=sim.chute[mini(i+1,sim.chute.size()-1)]-sim.chute[i-1]
        q+=tangent.normalized().orthogonal()*.265
        var here=Vector3(q.x,.24+.28*smoothstep(3.75,4.85,q.y)*smoothstep(.24,1.4,q.x),-q.y)
        if i>1:
            var edge=CylinderMesh.new()
            edge.radial_segments=8
            edge.top_radius=.046
            edge.bottom_radius=.046
            edge.height=prev.distance_to(here)+.015
            var node=mesh_node(edge,brass,(prev+here)*.5)
            node.quaternion=Quaternion(Vector3.UP,(here-prev).normalized())
        prev=here

var roll=0.
var lamps=[]
var chain=0
var chain_timer=0.
var petal_lock=0.
var shot=0.
var rumble=0.
var feedback=true
var after_return=false
var contact_point=Vector3.ZERO
var impact_age=1.
var perfect_hit=false
var trail=[]
var hit_stop=0.
var pulse_light=OmniLight3D.new()

func clear_impact():
    rumble=0.
    hit_stop=0.
    impact_age=1.
    trail.clear()
    pulse_light.light_energy=0.

func score_hit(points):
    chain+=1
    chain_timer=1.25/sim.PACE
    score+=points*mini(5,1+int(chain/3.))
    best=maxi(score,best)

func smash(q:Vector2,perfect:bool):
    shot=1.25/sim.PACE
    after_return=true
    audio.strike(-1 if q.x<-.28 else 1,perfect)
    if feedback:
        perfect_hit=perfect
        rumble=.94 if perfect else .54
        hit_stop=.033 if perfect else .016
        impact_age=0.
        contact_point=Vector3(q.x,.29,-q.y)
        trail.assign([contact_point])
        pulse_light.position=contact_point+Vector3.UP*.55
        pulse_light.light_color=Color("ffb947") if perfect else Color("ffddb6")
    if perfect:score_hit(250)

func pass_gate():
    score_hit(1500 if shot>0 else 500)
    shot=0.
    var earned=after_return
    after_return=false
    if petal_lock>0 and not earned:return
    petal_lock=.45
    flare=1.
    blossoms.blossom(36 if earned else 28)

func strike_bell(normal):
    score_hit(1080)
    temple.strike(normal)
    audio.ring()

func turn_wheel(i):
    score_hit(200)
    temple.turn(i)
    audio.hit("release",-13.,2*i-1,1.38,.16)

func save_ball():
    temple.rescue()
    audio.hit("sweet",-5.,0,1.08)
    score_hit(500)

func rebound(k,q):
    var side=signi(roundi(q.x+.28))
    if k<3:
        score_hit(100)
        lift[k]=1.
        audio.hit("bumper",-8.5,side,[.86,1.03,1.16][k],.105)
    else:
        score_hit(25)
        audio.hit("post",-11.,side,1.07,.132)

func knock(x,force):
    audio.hit("contact",clampf(-24.+force*.53,-21.,-13.),signi(roundi(x+.28)),.85,.13)

func rail():
    score_hit(350)
    audio.hit("release",-11.,signi(roundi(sim.p.x)),.84,.14)

func drain():
    after_return=false
    clear_impact()
    audio.hit("drive",-9.,0,.63)
    if save<=0:remaining-=1
    ended=remaining<=0
    charge=false
    shot=0.
    chain=0
    chain_timer=0.
    save=0.
    persist()

func restart():
    persist()
    audio.quiet()
    after_return=false
    clear_impact()
    score=0
    roll=0.
    remaining=3
    save=0.
    flare=0.
    paused=false
    ended=false
    charge=false
    dragged=0.
    chain=0
    chain_timer=0.
    shot=0.
    rumble=0.
    petal_lock=0.
    sim.serve()
    sim.shield=false
    sim.lit.fill(false)
    temple.reset()
    sim.arms=[0.,0.]
    sim.down=[false,false]
    sim.cooldown.fill(0.)
    sim.strike_cooldown=0.
    lift.fill(0.)
    blossoms.reset()

func waiting():
    return sim.loading and not ended

func persist():
    if OS.get_cmdline_user_args().has("--test"):return
    if FileAccess.file_exists("user://best.txt"):
        var old=FileAccess.get_file_as_string("user://best.txt").to_int()
        if old>=best:
            best=old
            return
    var file=FileAccess.open("user://best.txt",FileAccess.WRITE)
    if file:file.store_string(str(best))

func _exit_tree():
    audio.quiet()
    persist()

func _input(e):
    if not paused or colors.selected not in [0,9]:return
    if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
        hud.palette_click(e.position)

func _unhandled_key_input(e):
    if e.echo:return
    if e.pressed and e.keycode>=KEY_0 and e.keycode<=KEY_9:
        colors.apply(e.keycode-KEY_0)
        return
    if paused and e.pressed and colors.selected in [0,9]:
        match e.keycode:
            KEY_UP,KEY_DOWN:
                colors.focus=posmod(colors.focus+(1 if e.keycode==KEY_DOWN else -1),3)
                return
            KEY_LEFT,KEY_RIGHT:
                colors.adjust(1 if e.keycode==KEY_RIGHT else -1)
                return
    match e.keycode:
        KEY_P,KEY_ESCAPE:
            if e.pressed and not ended:
                paused=not paused
                charge=false
        KEY_R:
            if e.pressed:restart()
        KEY_V:
            if e.pressed:view=(view+1)%3
        KEY_M:
            if e.pressed:
                audio.toggle()
        KEY_F:
            if e.pressed:
                feedback=not feedback
                clear_impact()
        KEY_SPACE:
            if paused:return
            if ended and e.pressed:restart()
            if not waiting():return
            if e.pressed:
                charge=true
            elif charge:
                charge=false
                fire()

func fire():
    if not waiting():return
    dragged=sim.pull
    sim.launch()
    save=1.65/sim.PACE
    audio.hit("coil",-4.,1,.94+sim.pull*.15)

func _physics_process(dt):
    if not paused and not ended:
        var controls=[Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT),Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)]
        for i in 2:
            if controls[i]!=sim.down[i]:audio.paddle(i,controls[i])
        sim.down=controls
        if waiting():sim.pull=move_toward(sim.pull,1. if charge else 0.,dt*1.23)
        step(dt)
    sync()

func step(dt):
    audio.clock+=dt
    time+=dt
    rumble=maxf(0,rumble-7.*dt)
    impact_age+=dt
    pulse_light.light_energy=(2.4 if perfect_hit else 1.35)*maxf(0.,1.-impact_age/.135)
    if hit_stop>0:
        hit_stop=maxf(0.,hit_stop-dt)
        return
    flare=maxf(0,flare-dt*.98)
    petal_lock=maxf(0,petal_lock-dt)
    roll=lerpf(roll,float(score),minf(1.,dt*22))
    if abs(roll-score)<1.:roll=score
    for i in 3:lift[i]=maxf(0,lift[i]-dt*5.7)
    blossoms.update(dt)
    temple.tick(dt)
    save=maxf(0,save-dt)
    shot=maxf(0,shot-dt)
    chain_timer=maxf(0,chain_timer-dt)
    if chain_timer<=0:chain=0
    sim.advance(dt)
    if feedback and impact_age<.21 and not sim.loading:
        trail.push_front(Vector3(sim.p.x,.29+sim.height,-sim.p.y))
        if trail.size()>8:trail.pop_back()
    elif not trail.is_empty():trail.clear()

func sync():
    var angle=[.58,.80,.35][view]
    cam_angle=lerpf(cam_angle,angle,.055)
    yaw=lerpf(yaw,[0.,.24,0.][view],.055)
    var aim=Vector3(0,.165,0)
    camera.position=aim+Vector3(sin(yaw)*sin(cam_angle),cos(cam_angle),cos(yaw)*sin(cam_angle))*23.
    camera.look_at(aim)
    camera.size=lerpf(camera.size,[13.05,16.1,14.65][view],.16)
    $Table/Left.rotation.y=sim.arms[0]*.91
    $Table/Right.rotation.y=-sim.arms[1]*.91
    var spring=sim.pull if sim.loading else dragged
    $Table/Plunger.position.z=4.34+spring*.67
    $Table/Coil.scale.z=1.-spring*.55
    for i in 3:
        [$Table/PetalA,$Table/PetalB,$Table/PetalC][i].position.y=lift[i]*.094
        markers[i].visible=i<remaining
        lamps[i].light_energy=.79*lift[i]
    camera.h_offset=rumble*.032*sin(impact_age*103.)
    camera.v_offset=rumble*.061*cos(impact_age*85.)+.25
    light.light_energy=.10+flare*1.4
    var delta=sim.p-sim.BELL
    ball.material_override=clear_ball if absf(delta.x)<1.04 and delta.y>.18 and delta.y<1.90 else null
    ball.visible=not ended
    shadow.visible=ball.visible
    ball.position=Vector3(sim.p.x,sim.height+sim.R+.039,-sim.p.y)
    shadow.position=Vector3(sim.p.x+.032,sim.height+.038,-sim.p.y+.047)
    hud.queue_redraw()
