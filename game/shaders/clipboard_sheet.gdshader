shader_type spatial;
render_mode cull_disabled;

// Folha presa no clipe. O comprimento do papel percorre um trilho: deitado na
// prancheta, meia volta para cima, reto por cima do clipe e meia volta para
// baixo, até ficar escondido atrás da madeira. Medidas em decímetros.
uniform sampler2D page : source_color, filter_linear, repeat_disable;
uniform bool printed = true;
uniform vec3 paper : source_color;
uniform float flip = 0.0; // 0 = na pilha, 1 = atrás da prancheta
uniform float nest = 0.0; // folga entre folhas que viram ao mesmo tempo

const float START = -1.30;  // borda presa
const float SHEET = 2.86;   // comprimento da folha
const float CREASE = 0.25;  // da borda presa até sair de baixo do clipe
const float OVER = -1.80;   // logo depois da ponta do clipe
const float LIFT = 0.55;    // parte da animação que é só levantar a folha
const float TRAVEL = 3.1;   // quanto ela corre para sumir inteira

void vertex() {
	float lift = min(flip / LIFT, 1.0);
	float s = VERTEX.z - START + max(flip - LIFT, 0.0) / (1.0 - LIFT) * TRAVEL;
	float fold = mix(SHEET, CREASE, lift);
	float r1 = mix(0.7, 0.24, lift) + nest;
	float r2 = r1 + 0.06;
	float run = START + fold - OVER;
	float a = 0.0;
	vec2 p = vec2(s, 0.0);
	s -= fold;
	if (s > 0.0) {
		if (s < PI * r1) {
			a = s / r1;
			p = vec2(fold + r1 * sin(a), r1 - r1 * cos(a));
		} else if (s < PI * r1 + run) {
			a = PI;
			p = vec2(fold - (s - PI * r1), 2.0 * r1);
		} else {
			a = min((s - PI * r1 - run) / r2, PI);
			float rest = max(s - PI * r1 - run - PI * r2, 0.0);
			p = vec2(fold - run - r2 * sin(a) + rest, 2.0 * r1 - r2 + r2 * cos(a));
			a += PI;
		}
	}
	VERTEX.z = START + p.x;
	VERTEX.y += p.y;
	NORMAL = vec3(0.0, cos(a), -sin(a));
}

void fragment() {
	ALBEDO = printed && FRONT_FACING ? texture(page, UV).rgb : paper * 0.94;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
