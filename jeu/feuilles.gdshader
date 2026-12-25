shader_type spatial;
render_mode cull_disabled;
varying float proximite;
void vertex(){
    vec3 monde=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float souffle=sin(TIME*1.31+monde.z*.87)+.28*sin(TIME*3.19+monde.x*2.15);
    VERTEX.x+=souffle*.043*smoothstep(.8,3.,monde.y);
    proximite=distance(CAMERA_POSITION_WORLD,monde);
}
void fragment(){
    float seuil=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
    if (smoothstep(.66,1.3,proximite)<seuil) discard;
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.84;
}
