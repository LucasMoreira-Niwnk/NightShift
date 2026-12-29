shader_type spatial;
// Lua no ceu (lua.gd): disco com manchas, halo e nuvem fina passando na frente.
// Fica sempre a DISTANCIA metros de qualquer camera, na direcao da luz da lua.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 direcao = vec3(0.0, 1.0, 0.0);
// Menor que o alcance da camera do jogador (70 m) e alem dos predios da rua.
const float DISTANCIA = 64.0;
const float MEIO_LADO = 12.0;
const float RAIO = 0.17;

float sorteio(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(sorteio(i), sorteio(i + vec2(1.0, 0.0)), f.x), mix(sorteio(i + vec2(0.0, 1.0)), sorteio(i + vec2(1.0, 1.0)), f.x), f.y);
}

float nuvem(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.1) * 0.3 + ruido(p * 4.3) * 0.15;
}

void vertex() {
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), direcao));
	vec3 cima = cross(direcao, lado);
	vec3 ponto = direcao * DISTANCIA + (lado * VERTEX.x + cima * VERTEX.y) * MEIO_LADO;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * ponto, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float disco = 1.0 - smoothstep(RAIO * 0.95, RAIO * 1.03, r);
	float manchas = mix(0.55, 1.0, smoothstep(0.3, 0.62, nuvem(p / RAIO * 1.7 + vec2(5.0, 2.0))));
	float borda = sqrt(max(1.0 - r * r / (RAIO * RAIO), 0.0));
	float halo = pow(max(1.0 - r, 0.0), 4.0) * 0.10;
	float veu = mix(1.0, 0.35, smoothstep(0.42, 0.75, nuvem(p * vec2(1.6, 3.2) + vec2(TIME * 0.012, 0.0))));
	ALBEDO = vec3(0.74, 0.84, 0.95) * (disco * manchas * mix(0.7, 1.0, borda) + halo) * veu;
	// A lua esta alem da neblina do patio.
	FOG = vec4(0.0);
}
