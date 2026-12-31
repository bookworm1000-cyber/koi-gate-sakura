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
const CUSTOM=9
const CONFIG="user://sakura_colors.cfg"
var selected=CUSTOM
var focus=0
var tuning=[0,0,0]
var use_custom=false
var config_path=CONFIG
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
            meshes.append([copy,idx,source.roughness,obj,i,source.metallic_specular,source.albedo_color,source.emission,source.emission_energy_multiplier])
            obj.set_surface_override_material(i,copy)
    for obj in g.temple.find_children("*","MeshInstance3D",true,false):
        var m=obj.material_override
        if m and m.has_meta("original") and not extras.has(m):extras.append(m)
    for lamp in g.lamps:lights.append([lamp,lamp.light_color])
    test=OS.get_cmdline_user_args().has("--test")
    if not test:load_settings()
    apply(selected,false)

func load_settings():
    var cfg=ConfigFile.new()
    if cfg.load(config_path)!=OK:return
    selected=clampi(int(cfg.get_value("palette","active",CUSTOM)),0,CUSTOM)
    for i in 3:
        tuning[i]=clampi(int(cfg.get_value("tuning",str(i),0)),-5,5)

func store_settings():
    var cfg=ConfigFile.new()
    cfg.set_value("palette","active",selected)
    for i in 3:cfg.set_value("tuning",str(i),tuning[i])
    cfg.save(config_path)

func adjust(amount):
    tuning[focus]=clampi(tuning[focus]+amount,-5,5)
    apply(CUSTOM)

func tune(c:Color,channel:int):
    if not use_custom or channel<0 or tuning[channel]==0:return c
    var step=tuning[channel]
    return Color.from_hsv(c.h,clampf(c.s+.028*step,0.,1.),clampf(c.v*(1.+.052*step),0.,1.),c.a)

# Keep each material's hue while giving lacquer, brass and porcelain different highlights.
func finish_color(c:Color,value:float,saturation:float=1.):
    return Color.from_hsv(c.h,c.s*saturation,c.v*value,c.a)

func apply(preset,persist=true):
    selected=preset
    use_custom=preset==CUSTOM
    var n=0 if use_custom else preset
    var row=SETS[n]
    ink=Color(row[2]).darkened(.39)
    trim=Color(row[3])
    petal=Color(row[9])
    if n==0:
        ink=Color("061e27")
        trim=tune(Color("ffca76"),2)
    fabric.set_shader_parameter("original",n==0)
    fabric.set_shader_parameter("cloth",Color(row[10]))
    var deep=n>=5
    if deep:
        pool.set_shader_parameter("pigment",Color(row[0]))
        pool.set_shader_parameter("core",Color(["123560","113987","034560","1b3358"][n-5]))
    pool.set_shader_parameter("sheen",.24 if n==8 else .075)
    pool.set_shader_parameter("gloss_width",.475 if n==8 else .34)
    if use_custom:
        var water=tune(Color(SETS[0][0]),0)
        pool.set_shader_parameter("pigment",finish_color(water,.72))
        pool.set_shader_parameter("core",finish_color(water,1.02))
        pool.set_shader_parameter("sheen",.16)
        pool.set_shader_parameter("gloss_width",.45)
    if edge:
        edge.albedo_color=trim if deep else tune(Color("ffd071"),2)
        if use_custom:edge.albedo_color=finish_color(edge.albedo_color,.9,.88)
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
            part.set_surface_override_material(obj[4],pool if deep or use_custom else m)
        if n==0:
            # Work from the original imported materials on every adjustment.
            m.albedo_color=tune(obj[6],[0,1,-1,2,-1,0,2,-1][id])
            m.roughness=obj[2]
            m.metallic_specular=obj[5]
            if m.emission_enabled:
                m.emission=obj[7]
                m.emission_energy_multiplier=obj[8]
            if use_custom:
                var value=[1.,.815,.92,.89,.82,.82,.89,.86][id]
                if id==1 and part.name=="Cabinet":value=.74
                var saturation=[1.,.94,1.,.85,.54,.95,.87,.8][id]
                m.albedo_color=finish_color(m.albedo_color,value,saturation)
                m.roughness=obj[2]+(.065 if id==3 else .09)
                m.metallic_specular=.33 if id==3 else .22
                if id==7:
                    m.emission=finish_color(obj[7],.90,.92)
                    m.emission_energy_multiplier=.45
            continue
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
    var ids={"ffbc49":3,"0d2e39":2,"ffce57":7,"f23c37":1,"fff1cf":4}
    for m in extras:
        var key=m.get_meta("original")
        if not ids.has(key):continue
        var color=Color(row[ids[key]]) if n else Color(key)
        if n==0:
            if ids[key]==1:color=tune(color,1)
            if ids[key]==3:color=tune(color,2)
        if use_custom:
            if ids[key]==3:color=finish_color(color,.92,.82)
            if ids[key]==1:color=finish_color(color,.87,.94)
            if ids[key]==4:color=finish_color(color,.80)
        m.albedo_color=color
        if m.emission_enabled:
            m.emission=color
            m.emission_energy_multiplier=m.get_meta("emission_power")*(.65 if use_custom else (.7 if n else 1.))
    if persist and not test:store_settings()
