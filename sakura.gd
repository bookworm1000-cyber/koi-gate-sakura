extends Node3D
# Notched petals with a folded centre and contrasting pink tips.
var meshes=[]
var flowers=[]
var rings=[]
var pool=[]
var rng=RandomNumberGenerator.new()
func _ready():
    for col in ["fff0ef","ffabc5","ff779d","ffd6df"]:
        var st=SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        var edge=[Vector3(0,0,-1),Vector3(.49,.06,-.54),Vector3(.69,.18,.07),Vector3(.57,.22,.66),Vector3(.26,.13,1),Vector3(0,.068,.72),Vector3(-.26,.13,1),Vector3(-.57,.22,.66),Vector3(-.69,.18,.07),Vector3(-.49,.06,-.54)]
        for i in edge.size():
            for q in [Vector3(0,-.11,.02),edge[i],edge[(i+1)%edge.size()]]:
                st.set_color(Color(col).lerp(Color("d9336d"),clampf(-q.z*.56,0,1)))
                st.add_vertex(q)
        st.generate_normals()
        var mat=StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo=true
        mat.cull_mode=BaseMaterial3D.CULL_DISABLED
        mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        st.set_material(mat)
        meshes.append(st.commit())

func reset():
    for f in flowers:
        f[0].hide()
        pool.append(f[0])
    flowers.clear()
    for r in rings:r[0].queue_free()
    rings.clear()

func blossom(count=24):
    var budget=mini(count, maxi(0,65-flowers.size()))
    for i in budget:
        var n:MeshInstance3D
        if pool.is_empty():
            n=MeshInstance3D.new()
            n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(n)
        else:
            n=pool.pop_back()
        n.mesh=meshes[i%4]
        var pos=Vector3(-.28+rng.randf_range(-.94,.94),rng.randf_range(.55,2.3),rng.randf_range(-4.68,-4.08))
        var vel=Vector3(rng.randf_range(-4.1,4.1),rng.randf_range(.9,4.3),rng.randf_range(-1.7,5.8))
        var spin=Vector3(rng.randf_range(-4.5,4.5),rng.randf_range(-5,5),rng.randf_range(-2,2))
        n.rotation=Vector3(rng.randf_range(-.98,.98),rng.randf_range(0,TAU),.3)
        n.position=pos
        n.hide()
        flowers.append([n,vel,spin,-rng.randf_range(0,.36),rng.randf_range(.079,.166),rng.randf_range(1.55,2.65)])

func ripple(pos:Vector3,radius:float,c:Color):
    var node=MeshInstance3D.new()
    var tor=TorusMesh.new()
    tor.inner_radius=.969
    tor.outer_radius=1.016
    tor.rings=48
    tor.ring_segments=6
    var m=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color=c
    tor.material=m
    node.mesh=tor
    node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    node.position=pos
    rings.append([node,0.,radius,m])

func update(dt):
    for i in range(flowers.size()-1,-1,-1):
        var f=flowers[i]
        f[3]+=dt
        var t=f[3]
        if t<0:continue
        var n=f[0]
        if t>=f[5]:
            n.hide()
            pool.append(n)
            flowers.remove_at(i)
            continue
        n.show()
        var v=f[1]
        v.y=maxf(-1.96,v.y-dt*6.8)
        v.x*=exp(-dt*1.27)
        v.z=lerpf(v.z,1.62,dt*.97)
        f[1]=v
        n.position+=(v+Vector3(.7*sin(t*5+f[4]*100),.23*sin(t*6),.28*cos(t*4)))*dt
        n.position.y=maxf(n.position.y,.09)
        n.rotation+=f[2]*dt
        n.scale=Vector3.ONE*f[4]*minf(1,(f[5]-t)*2.8)
    for i in range(rings.size()-1,-1,-1):
        var r=rings[i]
        r[1]+=dt*2.85
        if r[1]>=1:
            r[0].queue_free()
            rings.remove_at(i)
        else:
            r[0].scale=Vector3.ONE*r[2]*(.69+r[1])
            r[3].albedo_color.a=.85*(1.-r[1])


