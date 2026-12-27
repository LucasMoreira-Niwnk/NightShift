shader_type spatial;
// Buraco na parede sem geometria: o plano é liso e a profundidade vem do alfa da
// textura (0 = face da parede, 1 = FUNDO). O raio do olho anda por dentro dela até
// bater, e a luz faz o mesmo caminho de volta para dar sombra lá dentro.
// Texturas: tools/texturas_abandono.py. Quem monta: abandono/kit.gd, `buraco`.
uniform sampler2D mapa : source_color, filter_linear_mipmap, repeat_disable;
uniform float lado = 1.3;     // metros do quadrado
uniform float espelho = 1.0;  // -1 inverte a figura na horizontal
const float FUNDO = 0.12;     // metros, igual ao gerador
const float PIXELS = 768.0;
const int PASSOS = 36;
const int PASSOS_LUZ = 12;
varying vec3 batida;  // uv e profundidade onde o olho bateu
varying float nivel;
varying vec3 eixo_x;  // direita, baixo e fora da parede, na vista
varying vec3 eixo_y;
varying vec3 eixo_z;

float fundura(vec2 uv, float lod) { return textureLod(mapa, uv, lod).a; }

void fragment() {
	vec2 uv = vec2(espelho > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	mat3 base = mat3(normalize(TANGENT) * espelho, -normalize(BINORMAL), normalize(NORMAL));
	eixo_x = base[0];
	eixo_y = base[1];
	eixo_z = base[2];
	nivel = max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * PIXELS));
	if (fundura(uv, nivel) < 0.007) discard;
	vec3 olho = normalize(VIEW) * base;
	vec2 anda = -olho.xy / max(olho.z, 0.14) * FUNDO / lado / float(PASSOS);
	float passo = 1.0 / float(PASSOS);
	float raio = 0.0;
	for (int i = 0; i < PASSOS && raio < fundura(uv, nivel); i++) {
		uv += anda;
		raio += passo;
	}
	// Passou da parede: volta partindo ao meio, senão a lateral funda fica listrada.
	for (int i = 0; i < 6; i++) {
		anda *= 0.5;
		passo *= 0.5;
		float vai = raio < fundura(uv, nivel) ? 1.0 : -1.0;
		uv += anda * vai;
		raio += passo * vai;
	}
	batida = vec3(uv, raio);
	vec2 e = vec2(1.5 * exp2(nivel) / PIXELS, 0.0);
	vec2 cai = vec2(fundura(uv + e.xy, nivel) - fundura(uv - e.xy, nivel), fundura(uv + e.yx, nivel) - fundura(uv - e.yx, nivel));
	cai = clamp(cai * FUNDO / (2.0 * e.x * lado), vec2(-1.6), vec2(1.6));
	NORMAL = normalize(base * normalize(vec3(cai, 1.0)));
	ALBEDO = textureLod(mapa, uv, nivel).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
	// Luz ambiente quase não entra no fundo.
	AO = mix(1.0, 0.25, smoothstep(0.1, 0.8, raio));
}

void light() {
	// Do ponto batido até sair pela face: se a parede passa na frente, é sombra.
	vec3 luz = vec3(dot(LIGHT, eixo_x), dot(LIGHT, eixo_y), dot(LIGHT, eixo_z));
	vec2 sai = luz.xy / max(luz.z, 0.10) * FUNDO / lado * batida.z;
	float tapa = 0.0;
	for (int i = 1; i <= PASSOS_LUZ; i++) {
		float t = float(i) / float(PASSOS_LUZ);
		tapa = max(tapa, batida.z * (1.0 - t) - fundura(batida.xy + sai * t, nivel));
	}
	float passa = 1.0 - smoothstep(0.02, 0.09, tapa);
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * passa * ATTENUATION * LIGHT_COLOR / PI;
}
