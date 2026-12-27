shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dirt : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta = vec3(0.34,0.31,0.19);
varying vec3 wp;
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
 // A altura entra na conta para a tinta da face em pé não esticar em listra.
 vec2 onde=wp.xz+wp.y*vec2(0.31,0.95);
 float wear=texture(dirt,onde*0.65).r;
 float scratches=smoothstep(0.30,0.80,texture(dirt,onde*2.7+0.37).r);
 ALBEDO=tinta*(0.5+wear*0.5);
 ROUGHNESS=1.0;
 SPECULAR=0.0;
 ALPHA=wear*(0.5+scratches*0.5);
 ALPHA_SCISSOR_THRESHOLD=0.52;
}
