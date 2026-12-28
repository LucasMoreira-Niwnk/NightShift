shader_type spatial;
render_mode world_vertex_coords, shadows_disabled, depth_draw_never;
// A gota e a pocinha onde ela cai. As duas tiram o relógio do mesmo lugar (x, z e
// andar), então a onda na poça começa quando a gota chega, sem script nenhum.
// Quem monta: abandono/goteiras.gd.
uniform bool gota = false;
uniform float raio = 0.27;
const float ALTURA = 2.67;
const float QUEDA = 0.7382;  // segundos para cair ALTURA
varying flat float tempo;    // desde que a gota se soltou
varying vec3 mundo;
varying flat vec3 centro;

float acaso(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x), mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	centro = MODEL_MATRIX[3].xyz;
	float sorte = acaso(floor(centro.xz * 20.0) + floor(centro.y / 4.0));
	// Uma gota a cada 5 a 11 segundos: bem de leve.
	tempo = mod(TIME + sorte * 40.0, mix(5.0, 11.0, sorte));
	if (gota) {
		vec3 onde = centro + vec3(0.0, ALTURA - 4.9 * tempo * tempo, 0.0);
		vec3 olhar = normalize(vec3(CAMERA_POSITION_WORLD.x - onde.x, 0.0001, CAMERA_POSITION_WORLD.z - onde.z));
		// Quanto mais rápida, mais comprida na vista.
		float cheia = tempo < QUEDA ? 1.0 : 0.0;
		VERTEX = onde + (cross(vec3(0.0, 1.0, 0.0), olhar) * (UV.x - 0.5) * 0.007 + vec3(0.0, (0.5 - UV.y) * (0.012 + 0.09 * tempo), 0.0)) * cheia;
		NORMAL = normalize(olhar + vec3(0.0, 0.6, 0.0));
	}
	mundo = VERTEX;
}

void fragment() {
	if (gota) {
		vec2 p = UV * 2.0 - 1.0;
		ALBEDO = vec3(0.72, 0.78, 0.80);
		ALPHA = (1.0 - smoothstep(0.3, 1.0, length(p))) * 0.65;
		ROUGHNESS = 0.1;
	} else {
		vec2 p = mundo.xz - centro.xz;
		float longe = length(p);
		// Beira torta, diferente em cada lugar.
		vec2 canto = p + fract(centro.xz) * 40.0 + 7.0;
		float beira = longe / raio + (ruido(canto * 6.0) - 0.5) * 0.62 + (ruido(canto * 17.0) - 0.5) * 0.14;
		float agua = 1.0 - smoothstep(0.52, 0.60, beira);
		float molhado = 1.0 - smoothstep(0.50, 0.95, beira);
		float onda = tempo - QUEDA;
		float frente = onda * 0.22;
		float anel = onda > 0.0 ? sin((longe - frente) * 190.0) * exp(-abs(longe - frente) * 45.0 - onda * 2.2) : 0.0;
		vec2 fora = p / max(longe, 0.001);
		// A água faz barriga na beira e pega a luz ali.
		float barriga = smoothstep(0.47, 0.56, beira) * agua;
		float rasante = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(fora.x * (anel * 0.6 + barriga * 0.5), 1.0, fora.y * (anel * 0.6 + barriga * 0.5))), 0.0)).xyz);
		// Fundo escuro, um resto do ambiente refletido e um fio claro na beira.
		ALBEDO = mix(vec3(0.016, 0.016, 0.013), vec3(0.20, 0.23, 0.23), agua * (rasante * 0.35 + barriga * 0.16 + abs(anel) * 0.6));
		ALPHA = max(agua * 0.74, molhado * 0.52);
		ROUGHNESS = mix(0.85, 0.05, agua);
		SPECULAR = mix(0.1, 0.9, agua);
	}
}
