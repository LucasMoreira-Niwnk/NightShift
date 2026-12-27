shader_type spatial;
render_mode cull_back;
uniform sampler2D base_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_map : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D facade_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D facade_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D broken_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dust_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(0.88, 0.85, 0.74, 1.0);
uniform float texture_scale = 0.45;
uniform int pattern = 0;
uniform bool upper_layout = false;
uniform bool facade_faces = false;
uniform bool force_facade = false;
uniform bool outdoor_ground = false;
uniform bool asfalto = false;
// Com `asfalto`: a rua de z 30,8 a 37,4, e não o pátio (rua.gd).
uniform bool rua = false;
// 1 com Ultra Graphics ligado (ultra_graphics.gd). Em 0 nada aqui muda.
global uniform float ultra_graphics;
varying vec3 wp;
varying vec3 wn;
// Sin-free hash avoids large-coordinate precision bands on broad surfaces.
float hash(vec2 p) {
 vec3 q=fract(vec3(p.xyx)*0.1031);
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
float fbm(vec2 p) { return noise(p)*0.57+noise(p*2.03)*0.28+noise(p*4.1)*0.15; }
// A foto do asfalto é barro com folhas: dela ficam só as folhas. A brita vem do
// mapa de sombra, e por cima entram remendo, rachadura e emenda de piche.
vec3 pista(vec2 p, vec2 uv, vec3 foto) {
 float brita=texture(ao_map,uv*1.7).r;
 vec3 piche=vec3(0.066,0.069,0.075)*(0.45+brita*1.0)*mix(0.72,1.3,fbm(p*0.33+3.0));
 vec2 q=p/vec2(8.3,6.1);
 vec2 casa=floor(q);
 vec2 meio=abs(fract(q)-vec2(0.35)-0.3*vec2(hash(casa+4.0),hash(casa+9.0)))*vec2(8.3,6.1);
 vec2 metade=vec2(0.6+1.5*hash(casa+2.0),0.45+0.9*hash(casa+7.0));
 float fora=max(meio.x-metade.x,meio.y-metade.y)+(noise(p*3.0)-0.5)*0.05;
 float tem=step(0.45,hash(casa));
 piche*=1.0-tem*0.42*(1.0-smoothstep(-0.02,0.02,fora));
 // Rachadura: a divisa entre placas tortas, só onde o chão cedeu.
 vec2 g=p*0.85+vec2(noise(p*6.0),noise(p*6.0+9.0))*0.13+vec2(noise(p*21.0),noise(p*21.0+5.0))*0.05;
 vec2 placa=floor(g);
 float perto=9.0;
 float depois=9.0;
 for(int i=0;i<9;i++) {
  vec2 c=placa+vec2(float(i%3)-1.0,float(i/3)-1.0);
  float d=distance(c+vec2(hash(c),hash(c+31.7)),g);
  depois=min(depois,max(d,perto));
  perto=min(perto,d);
 }
 float risco=1.0-smoothstep(0.004,0.019,depois-perto);
 risco*=smoothstep(0.46,0.60,fbm(p*0.21+vec2(17.0,2.0)));
 float emenda=tem*(1.0-smoothstep(0.02,0.045,abs(fora)));
 piche*=1.0-0.75*max(risco,emenda);
 return mix(piche,foto*0.8,smoothstep(0.10,0.24,foto.r-foto.b));
}
// A rua é outro asfalto: mais escuro, mais fino e gasto no sentido do trânsito.
// Duas faixas em volta de z 34,07; a sujeira corre para as sarjetas.
float do_meio(vec2 p) { return abs(p.y-34.07); }
vec3 via(vec2 p, vec2 uv, vec3 foto) {
 float brita=texture(ao_map,uv*2.9).r;
 float lado=do_meio(p);
 vec3 piche=vec3(0.043,0.046,0.052)*(0.5+brita*0.9)*mix(0.74,1.26,fbm(vec2(p.x*0.16,p.y*1.1)+5.0));
 // Onde o pneu passa a pedra aparece polida; no meio da faixa pinga óleo.
 float faixa=lado-1.62;
 float roda=1.0-smoothstep(0.12,0.46,abs(abs(faixa)-0.72)+(noise(p*vec2(0.5,2.0))-0.5)*0.16);
 piche*=1.0+roda*0.34;
 piche*=1.0-(1.0-smoothstep(0.05,0.40,abs(faixa)))*0.30*fbm(p*vec2(0.5,1.3));
 // Emenda da obra: um fio de piche ao longo da pista e um corte de lado a lado
 // a cada quinze metros, onde passaram cano.
 float fio=1.0-smoothstep(0.012,0.032,abs(p.y-34.62+(noise(vec2(p.x*0.7,3.0))-0.5)*0.12));
 float vala=abs(mod(p.x+4.0,15.0)-7.5)-0.42+(noise(p*vec2(1.0,2.6))-0.5)*0.05;
 piche*=1.0-0.38*(1.0-smoothstep(-0.02,0.02,vala));
 piche*=1.0-0.65*max(fio,1.0-smoothstep(0.018,0.04,abs(vala)));
 float sarjeta=smoothstep(2.62,3.22,lado+(fbm(p*1.7)-0.5)*0.7);
 return mix(piche,foto*0.62,sarjeta*0.8);
}
float floor_edge() {
 float d=2.0-abs(wp.x);
 if(wp.y<1.0) {
  if(wp.z>4.0) d=min(8.0-abs(wp.x),min(wp.z-4.0,12.0-wp.z));
  else if(wp.x < -2.0 && wp.z > -2.0) d=min(min(wp.x+8.0,-2.0-wp.x),min(wp.z+2.0,4.0-wp.z));
  else if(wp.x > 2.0) d=min(min(wp.x-2.0,8.0-wp.x),min(wp.z+10.0,-2.0-wp.z));
  else if(wp.x < -2.0) d=min(min(wp.x+8.0,-2.0-wp.x),min(wp.z+14.0,-6.0-wp.z));
 } else {
  d=1.6-abs(wp.x);
  if(wp.x < -1.6) d=min(wp.x+8.0,-1.6-wp.x);
  else if(wp.x > 1.6) d=min(wp.x-1.6,8.0-wp.x);
 }
 return max(d,0.0);
}
void vertex() { wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize(mat3(MODEL_MATRIX)*NORMAL); }
void fragment() {
 bool wall=abs(wn.y)<0.4;
 vec2 p=wp.xz;
 if(abs(wn.x)>0.7) p=wp.zy;
 else if(abs(wn.z)>0.7) p=wp.xy;
 vec2 uv=p*texture_scale;
 bool ultra=ultra_graphics>0.5;
 vec3 paint=tint.rgb;
 // Rodameio: a mesma tinta no predio todo (0.3,0.4,0.35 em sRGB, aqui linear).
 // No Ultra o 2o andar vira madeira e o 3o (e a copia dele no corredor
 // repetido, a 160 m) branco clinico; o terreo continua verde.
 if(ultra && distance(paint,vec3(0.0732,0.1329,0.1004))<0.004) {
  if(wp.y>8.2 || (wp.x>100.0 && wp.z<0.0)) paint=vec3(0.342,0.448,0.477);
  else if(wp.y>4.1) paint=vec3(0.147,0.0593,0.022);
 }
 vec3 color=texture(base_color,uv).rgb*paint;
 vec3 bump=texture(base_normal,uv).xyz*2.0-1.0;
 int style=pattern;
 if(upper_layout) {
  if(wp.x < -1.6 && wp.z < -5.0) style=3;
  // TI e sanitarios: piso frio.
  else if(wp.x < -1.6 || (wp.x > 1.6 && wp.z < -9.0)) {style=1; color=texture(dust_color,p*0.42).rgb*vec3(0.7,0.85,0.73);}
  else if(wp.x > 1.6) style=3;
 }
 if(style==3) {
  color=texture(wood_color,p*1.3).rgb*vec3(0.84,0.8,0.68);
  bump=texture(wood_normal,p*1.3).xyz*2.0-1.0;
 }
 if(style==1) {
  vec2 edge=min(fract(p/0.45),1.0-fract(p/0.45));
  color*=mix(0.72,1.0,smoothstep(0.004,0.014,min(edge.x,edge.y)));
 }
 bool main_shell=(wp.x>7.75 && wn.x>0.7) || (wp.x < -7.75 && wn.x < -0.7 && (wp.z>3.2 || wp.z< -10.7)) || (wp.z>9.85 && wn.z>0.7) || (wp.z < -15.8 && wn.z < -0.7);
 bool stair_shell=(wp.z< -16.0 && abs(wp.x)>2.85 && abs(wp.x)<3.2 && wn.x*wp.x>0.7) || (wp.x< -8.2 && ((wp.z< -10.4 && wn.z< -0.7) || (wp.z>2.85 && wn.z>0.7) || (wp.x< -14.1 && wn.x< -0.7)));
 // Setores sem registro ficam em bolsões a 160 m do prédio: lá dentro
 // nenhuma face é fachada, mesmo com x além do contorno do edifício.
 bool on_site=abs(wp.x)<60.0;
 bool exterior=force_facade || (facade_faces && on_site && (main_shell || stair_shell));
 float dirt=0.0;
 if(exterior) {
  // Faded mineral render, with local water tracks rather than a dark soot coat.
  vec2 fuv=p*0.43;
  float moisture=smoothstep(0.3,0.68,fbm(vec2(p.x*1.7,p.y*0.19)+vec2(3.0,9.0)));
  float rising=1.0-smoothstep(0.0,1.1,mod(wp.y,4.2));
  vec3 plaster=texture(base_color,fuv).rgb*vec3(0.84,0.85,0.79);
  vec3 weathered=texture(facade_color,fuv*0.91).rgb;
  // Keep the substrate readable, even where algae have settled.
  weathered=mix(plaster,weathered,0.58);
  color=mix(plaster,weathered,clamp(0.32+moisture*0.45+rising*0.3,0.0,0.82));
  // Faded upper-storey paint and warm ground-floor render separate the volumes.
  color*=wp.y>4.1 ? vec3(0.78,0.85,0.8) : vec3(0.94,0.88,0.76);
  color*=1.0-moisture*0.12-rising*0.06;
  float chip=smoothstep(0.68,0.84,fbm(p*0.8+12.3))*0.16;
  color=mix(color,texture(broken_color,fuv).rgb,chip);
  bump=texture(base_normal,fuv).xyz*2.0-1.0;
  bump*=0.5;
 } else if(wall) {
  // Photograph carries the cracks; broad layers add peeling and rising damp.
  // O 2o andar esta fechado ha mais tempo (roteiro, cap. 2) e o subsolo ainda
  // funciona: a agua desce mais num e nao desce no outro.
  float gasto=wp.x<-100.0 ? 0.0 : (wp.y>4.1 && wp.y<8.2 ? 1.0 : 0.5);
  float peeled=smoothstep(0.72-gasto*0.08,0.85,fbm(p*0.37+12.0))*(0.2+gasto*0.25);
  color=mix(color,texture(broken_color,p*0.42).rgb*vec3(0.83,0.8,0.69),peeled);
  float damp=(1.0-smoothstep(0.15,1.0,mod(wp.y,4.2)))*0.65;
  // Escorridos so onde a agua entrou, cada um com seu comprimento a partir do
  // teto; `plano` tira a repeticao entre paredes paralelas.
  float plano=abs(wn.x)>0.7 ? wp.x : wp.z;
  float onde=smoothstep(0.60-gasto*0.12,0.72-gasto*0.08,fbm(vec2(p.x*0.42+plano*3.1,plano*1.7+4.0)));
  float comprido=0.7+2.6*noise(vec2(p.x*1.4+plano,plano*2.3));
  float queda=1.0-smoothstep(comprido*0.45,comprido,3.0-mod(wp.y,4.2));
  damp=max(damp,smoothstep(0.46,0.72,fbm(vec2(p.x*3.2+plano*5.0,p.y*0.25)))*onde*queda*0.8*min(gasto*2.0,1.0));
  color=mix(color,color*vec3(0.32,0.37,0.24),damp);
 } else if(style==6) {
  // Lime-painted ceiling: faint water halos and hairline cracks, no floor dirt.
  float damp=smoothstep(0.58,0.79,fbm(p*0.48+vec2(31.0,7.0)));
  color=mix(color,color*vec3(0.78,0.75,0.66),damp*0.4);
  bump*=0.18;
 } else if(wn.y>0.5 && !outdoor_ground) {
  float corner=exp(-floor_edge()*2.6);
  float patches=smoothstep(0.35,0.72,fbm(p*0.62+vec2(9.2,3.8)));
  dirt=clamp(0.04+patches*0.27+corner*0.25,0.0,0.58);
  // A broken, trodden path leaves heavier dust beside the walls.
  if(abs(wp.x)<0.7) dirt*=0.55;
  vec3 powder=mix(vec3(0.52,0.48,0.38),texture(dust_color,p*0.34+vec2(0.1,0.8)).rgb*vec3(0.78,0.72,0.58),0.3);
  color=mix(color,mix(color,powder,0.55),dirt);
  float stains=smoothstep(0.61,0.80,fbm(p*0.72-15.0))*0.18;
  color*=1.0-stains;
 }
 if(outdoor_ground) {
  if(rua) color=via(p,uv,color);
  else if(asfalto) color=pista(p,uv,color);
  float encroach=smoothstep(0.64,0.84,fbm(p*0.24+vec2(2.0,8.4)))*(asfalto ? 0.0 : 0.35);
  encroach=max(encroach,smoothstep(rua ? 26.0 : 20.0,rua ? 31.0 : 29.0,abs(wp.x))*(rua ? 0.55 : 0.8));
  color=mix(color,texture(mud_color,p*0.7).rgb*vec3(0.82,0.85,0.7),encroach);
  bump=mix(bump,texture(mud_normal,p*0.7).xyz*2.0-1.0,encroach);
 }
 float wet=0.0;
 if(outdoor_ground) {
  // Shallow water retains the asphalt below it; feathered, irregular banks.
  vec2 q=(wp.xz-vec2(3.5,24.0))/vec2(2.2,1.15);
  vec2 q2=(wp.xz-vec2(-14.0,23.0))/vec2(1.7,1.2);
  vec2 q3=(wp.xz-vec2(20.0,27.0))/vec2(2.6,1.4);
  float basin=min(length(q),min(length(q2),length(q3)));
  float bank=basin+fbm(p*2.1)*0.5+noise(p*7.0)*0.12;
  wet=1.0-smoothstep(0.82,1.22,bank);
  // Na rua a água empoça na sarjeta, em trechos.
  if(rua) wet=smoothstep(2.45,2.95,do_meio(p)+(noise(p*2.4)-0.5)*0.6)*smoothstep(0.46,0.60,fbm(vec2(p.x*0.23,floor(p.y/34.07)*9.0+2.0)));
  color*=mix(1.0,0.78,wet);
  bump*=mix(1.0,0.2,wet);
 }
 bump*=mix(1.0,0.25,dirt);
 vec3 tangent=abs(wn.x)>0.7 ? vec3(0,0,1) : vec3(1,0,0);
 vec3 bitangent=wall ? vec3(0,1,0) : vec3(0,0,1);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(wn+tangent*bump.x*0.72+bitangent*bump.y*0.72));
 ALBEDO=max(color,vec3(0.012));
 ROUGHNESS=mix(clamp(texture(rough_map,uv).r,0.76,1.0),1.0,dirt);
 ROUGHNESS=mix(ROUGHNESS,0.32,wet);
 AO=mix(1.0,texture(ao_map,uv).r,0.4);
 AO_LIGHT_AFFECT=0.5;
 SPECULAR=wall ? 0.10 : mix(0.06,0.24,wet);
 if(ultra) {
  if(outdoor_ground) {
   float dry=smoothstep(0.45,0.75,fbm(wp.xz*0.35+21.0));
   ROUGHNESS=mix(0.10,0.55,dry)*mix(1.0,0.5,wet);
   ALBEDO*=mix(0.5,0.85,dry);
   SPECULAR=0.5;
  } else if(!wall && wn.y>0.5 && style!=6) {
   // Cera gasta em manchas: brilha onde ninguem pisou nem juntou poeira.
   float wax=smoothstep(0.35,0.7,fbm(wp.xz*0.9+4.0));
   ROUGHNESS=mix(0.26,0.62,max(wax*0.8,dirt));
   SPECULAR=0.5;
  } else if(wall && !exterior && mod(wp.y,4.2)<1.05) {
   ROUGHNESS=0.38;
   SPECULAR=0.4;
  }
 }
}
