shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment(){
    vec2 p=2.*UV-1.;
    ALBEDO=vec3(.021,.009,.005);
    ALPHA=.54*pow(max(0.,1.-dot(p,p)),2.6);
}
