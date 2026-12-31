extends RefCounted
# The same lamps, enamel, wood and metals can be repainted between shots.
const SETS=[
    # water, wood, ink, brass, enamel, print, trim, lamps, bronze, flower, fabric
    ["126068","e6371a","102b37","ffbd52","ffe8ba","258084","f8a33e","fff294","3c887a","ffafc6","041c25"],
    ["42645e","93483c","202f2d","c49661","c7bfad","658078","b48b61","ffe1b0","365950","e8b3af","182825"],
    ["243851","884048","121d30","aa9173","bfbdba","425972","967453","f5daaf","405566","d9a4ac","101929"],
    ["9d9178","633b2e","342f26","ac8656","dbcfb7","786d58","9d704a","fae3b8","545848","e3baa0","29251e"],
    ["644d5a","aa6662","322631","bf977a","d2beb5","856572","ac826e","fbe2ca","513c43","efb7c6","241c26"],
    ["051d39","8f2419","061325","c39151","c9b79e","1c456a","986837","ffd881","184667","f8b8a4","050f20"],
    ["031943","a12c19","040f29","d7a348","cbb994","20498a","ac6c23","ffda81","193978","edc797","040a1a"],
    ["031d32","92241b","041220","9ab6c8","aebbbb","215268","7793aa","c4eeff","123a4a","d7eafa","030e1b"],
    ["142b48","8c322f","0c182b","b99262","c4bbac","2e4f70","976c45","fada98","2c4e67","e9aeaa","0a1424"]
]
var pool=ShaderMaterial.new()
var edge
var glaze
var fabric
var ink:Color
var trim:Color
var petal:Color
var meshes=[]
var extras=[]
var selected=8
var test=false
var lights=[]

func setup(g):
    pool.shader=Shader.new()
    pool.shader.code="""shader_type spatial;
uniform vec4 pigment : source_color;
uniform vec4 core : source_color;
uniform float sheen = .075;
uniform float gloss_width = .34;
varying vec2 q;
void vertex() {
    q=(MODEL_MATRIX*vec4(VERTEX,1.)).xz-vec2(-0.28,0.);
}
void fragment() {
    float centre=1.-smoothstep(.12,1.2,length((q-vec2(.15,-.8))/vec2(3.75,6.6)));
    float glint=exp(-pow(abs((q.x+.46*q.y+.12)/2.4),2.));
    vec3 lacquer=mix(pigment.rgb,core.rgb,clamp(.68*centre+.19*glint,0.,1.));
    ALBEDO=lacquer;
    SPECULAR=sheen;
    ROUGHNESS=gloss_width;
}"""
    for obj in g.get_node("Table").get_children():
        if not obj is MeshInstance3D:continue
        for i in obj.mesh.get_surface_count():
            var source=obj.mesh.surface_get_material(i)
            var idx=["Lacquer","Shell","Midnight","Brushed brass","Porcelain","Print","Trim","Bulb"].find(source.resource_name)
            if idx<0:continue
            var copy=source.duplicate()
            meshes.append([copy,idx,source.roughness,obj,i,source.metallic_specular])
            obj.set_surface_override_material(i,copy)
    for obj in g.temple.find_children("*","MeshInstance3D",true,false):
        var m=obj.material_override
        if m and m.has_meta("original") and not extras.has(m):extras.append(m)
    for lamp in g.lamps:lights.append([lamp,lamp.light_color])
    test=OS.get_cmdline_user_args().has("--test")
    if not test and FileAccess.file_exists("user://palette.txt"):
        selected=clampi(FileAccess.get_file_as_string("user://palette.txt").to_int(),0,SETS.size()-1)
    if OS.get_cmdline_user_args().has("--ai"):selected=8
    apply(selected,false)

func apply(n,persist=true):
    selected=n
    var row=SETS[n]
    ink=Color(row[2]).darkened(.39)
    trim=Color(row[3])
    petal=Color(row[9])
    fabric.set_shader_parameter("cloth",Color(row[10]))
    var deep=n>=5
    if deep:
        pool.set_shader_parameter("pigment",Color(row[0]))
        pool.set_shader_parameter("core",Color(["123560","113987","034560","1b3358"][n-5]))
    pool.set_shader_parameter("sheen",.24 if n==8 else .075)
    pool.set_shader_parameter("gloss_width",.475 if n==8 else .34)
    if edge:edge.albedo_color=trim if deep else Color("ffd071")
    if glaze:
        glaze.albedo_color=petal if deep else Color("ff9fba")
        glaze.emission=petal if deep else Color("ff8da8")
        glaze.emission_energy_multiplier=.18 if deep else .52
    for l in lights:
        l[0].light_color=l[1].lerp(Color(row[7]),.42 if n>0 else 0.)
    for obj in meshes:
        var m=obj[0]
        var id=obj[1]
        var part=obj[3]
        if id==0:
            part.set_surface_override_material(obj[4],pool if deep else m)
        m.albedo_color=Color(row[id])
        m.roughness=obj[2]+(.125 if n>0 else 0.)
        m.metallic_specular=obj[5]
        if deep:
            m.metallic_specular=.14 if id in [1,2,4,5] else obj[5]
            m.roughness=obj[2]+(.0 if id==3 else .04)
            if id==1:
                if n==6 and part.name in ["Cabinet","Rails","PetalA","PetalB","PetalC"]:
                    m.albedo_color=Color("07163d")
                if n==6 and part.name in ["Shrine","Bridge"]:
                    m.albedo_color=Color("9d691c")
                if n==7 and part.name in ["Cabinet","Rails","PetalA","PetalB","PetalC","Left","Right"]:
                    m.albedo_color=Color("082634")
                if n==5 and part.name=="Cabinet":
                    m.albedo_color=Color("71160c")
            if id==5:m.metallic_specular=.09
        if n==8:
            m.metallic_specular=lerpf(obj[5],m.metallic_specular,.5)
            m.roughness=lerpf(obj[2]+.125,m.roughness,.5)
            if id==1 and part.name=="Cabinet":m.albedo_color=Color("7d2b2a")
        if id==7:
            m.emission=Color(row[7])
            m.emission_energy_multiplier=.47 if n else 1.5
    var ids={"ffbc49":3,"3c887a":8,"0d2e39":2,"ffce57":7,"cf3323":1,"f23c37":1,"fff1cf":4}
    for m in extras:
        var key=m.get_meta("original")
        var color=Color(row[ids[key]]) if n else Color(key)
        m.albedo_color=color
        if m.emission_enabled:
            m.emission=color
            m.emission_energy_multiplier=m.get_meta("emission_power")*(.7 if n else 1.)
    if persist and not test:
        var f=FileAccess.open("user://palette.txt",FileAccess.WRITE)
        if f:f.store_string(str(n))
