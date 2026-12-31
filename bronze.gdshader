shader_type spatial;

// Local space keeps the bronze patina stable as the bell swings.
varying vec3 cast_pos;
void vertex() { cast_pos = VERTEX; }

float grain(vec3 p) {
    p = fract(p * vec3(.1031, .1030, .0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.x + p.y) * p.z);
}
float mottle(vec3 p) {
    vec3 b = floor(p);
    vec3 f = fract(p);
    f = f*f*(3.0-2.0*f);
    vec2 v = vec2(0.,1.);
    float a = mix(mix(grain(b),grain(b+v.yxx),f.x),
                  mix(grain(b+v.xyx),grain(b+v.yyx),f.x),f.y);
    float c = mix(mix(grain(b+v.xxy),grain(b+v.yxy),f.x),
                  mix(grain(b+v.xyy),grain(b+v.yyy),f.x),f.y);
    return mix(a,c,f.z);
}
void fragment(){
    float speck = .6*mottle(cast_pos*7.) + .4*mottle(cast_pos*29.);
    float patina = smoothstep(.38,.84,speck);
    float wear = COLOR.r;
    vec3 oxide = mix(vec3(.365,.285,.16),vec3(.122,.29,.265),patina);
    ALBEDO=mix(oxide,vec3(.68,.456,.186),wear)*(.75+.5*speck);
    ROUGHNESS=.57-.26*wear+.10*(speck-.5);
    METALLIC=.47+.16*wear;
    SPECULAR=.38;
}