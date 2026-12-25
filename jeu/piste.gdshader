shader_type spatial;
uniform sampler2D graviers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D terre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D passage : filter_linear, repeat_disable;
varying vec2 sol;
void vertex(){sol=(MODEL_MATRIX*vec4(VERTEX,1.0)).xz;}
void fragment(){
    vec3 carte=texture(passage,sol/48.0+0.5).rgb;
    vec3 cailloux=texture(graviers,sol*.24).rgb;
    vec3 poudre=texture(terre,sol*.31).rgb;
    ALBEDO=mix(cailloux*vec3(.98,.85,.67),poudre,carte.r*.83)*carte.g*(.56+carte.b*.69);
    NORMAL_MAP=texture(relief,sol*.24).rgb;
    NORMAL_MAP_DEPTH=mix(.47,.14,carte.r);
    ROUGHNESS=.96;
}
