// ==============================================================================
// NIGHTSHIFT — CORPO DA CRIATURA DE MALHA
// ==============================================================================
// FAMÍLIA: Pós-Processamento & Shaders (res://shaders/memesis_malha.gdshader)
// APLICAÇÃO:
//   material da malha criada por scripts/memesis_malha.gd.
// OBJETIVO DO AGENTE:
//   A criatura é sólida da cintura para cima e se desfaz da cintura para o
//   chão: o manto perde opacidade até sumir, então ela parece sair da própria
//   sombra em vez de estar apoiada no piso. Sem isso a barra do manto encosta
//   no chão com uma borda dura, e a coisa lê como estátua.
//   O desvanecimento é por ALTURA DO VÉRTICE, não por distância da câmera: é
//   uma característica da criatura, e tem de ser a mesma de qualquer ângulo.
// POR QUE AS TEXTURAS SÃO UNIFORMES:
//   este shader substitui o material que veio do .glb, então o PBR não chega
//   sozinho — o script lê albedo, normal e ORM do material importado e passa
//   para cá. Sem isso a criatura perde o relevo do tecido e vira um borrão.
// POR QUE `cull_back` E NAO `cull_disabled`:
//   o material entra na fila de transparentes assim que escreve ALPHA, e ali
//   nao ha ordenacao por pixel. Com as duas faces desenhando, as de TRAS
//   saiam por cima das da frente e via-se o interior do manto, de cabeca
//   para baixo. O .glb vinha marcado doubleSided; aqui isso e descartado de
//   proposito. O preco e que farrapos de face unica somem de um dos lados.
// NOTA DE TRANSPARÊNCIA:
//   `depth_prepass_alpha` deixa a parte sólida ocluir direito e só a barra
//   desvanecida entrar na mistura. Sem o prepass, o próprio manto se desenha
//   fora de ordem e aparecem buracos no tronco.
// ==============================================================================
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_roughness_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap;
uniform bool tem_normal = false;
uniform bool tem_orm = false;

// Alturas em metros, medidas a partir dos pés. A criatura tem 2,2 m e a
// cintura dela fica em 1,30 — é onde o manto começa a abrir.
uniform float cintura : hint_range(0.0, 3.0) = 1.30;
// Onde a opacidade chega a zero. Acima de 0 de propósito: terminando exatamente
// no chão, sobra uma franja de pixels quase transparentes rente ao piso que
// cintila quando a câmera anda.
uniform float fim : hint_range(0.0, 2.0) = 0.12;
// 1.0 é queda linear; acima disso ela segura a opacidade perto da cintura e
// some mais rápido lá embaixo, que lê melhor como névoa.
uniform float curva : hint_range(0.3, 4.0) = 1.7;

// Desfiamento. Alfa puro nao resolve: medido no jogo, o manto desvanecido
// fica mais ESCURO, nao mais arejado, porque o fundo noturno atras dele e
// mais escuro que o proprio tecido — a opacidade cai e ninguem ve.
// Recortando a silhueta em tiras com ruido, quem muda e o CONTORNO, e isso
// se enxerga contra qualquer fundo.
uniform float desfiar : hint_range(0.0, 1.0) = 0.75;
uniform float grossura_tira : hint_range(2.0, 60.0) = 22.0;

uniform vec3 tinta : source_color = vec3(1.0);
uniform float rugosidade : hint_range(0.0, 1.0) = 0.95;

varying float altura_local;
varying vec3 pos_local;

void vertex() {
	// VERTEX já vem deformado pelo esqueleto. A barra do manto está presa ao
	// osso do quadril, que não sobe nem desce, então a altura é estável mesmo
	// com os braços e a cintura em movimento.
	altura_local = VERTEX.y;
	pos_local = VERTEX;
}

void fragment() {
	vec4 cor = texture(albedo_tex, UV);
	ALBEDO = cor.rgb * tinta;

	if (tem_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	if (tem_orm) {
		// Convenção ORM do glTF: oclusão em R, rugosidade em G, metal em B.
		vec3 orm = texture(orm_tex, UV).rgb;
		AO = orm.r;
		AO_LIGHT_AFFECT = 1.0;
		ROUGHNESS = orm.g * rugosidade;
		METALLIC = orm.b;
	} else {
		ROUGHNESS = rugosidade;
		METALLIC = 0.0;
	}

	float t = clamp((altura_local - fim) / max(cintura - fim, 0.001), 0.0, 1.0);
	float a = pow(t, curva);

	// Tiras verticais: ruido so em X e Z, constante ao longo de Y, para o
	// manto rasgar em fiapos que descem — ruido 3D daria manchas de traca.
	vec2 semente = pos_local.xz * grossura_tira;
	float n = fract(sin(dot(floor(semente), vec2(12.9898, 78.233))) * 43758.5453);
	float suave = mix(n, fract(sin(dot(floor(semente + 0.5), vec2(12.9898, 78.233))) * 43758.5453), 0.5);
	// A tira some quando o degrade cai abaixo do sorteio dela: embaixo quase
	// todas somem, perto da cintura quase nenhuma.
	float corte = smoothstep(suave * desfiar, suave * desfiar + 0.25, a);

	ALPHA = mix(a, a * corte, desfiar) * cor.a;
}
