// ==============================================================================
// NIGHTSHIFT — PASSE DE COMPOSIÇÃO (filtro "Anime", screen_filters.gd)
// ==============================================================================
// FAMÍLIA: Pós-Processamento & Shaders (res://shaders/anime_compositing.gdshader)
// APLICAÇÃO:
//   ColorRect de tela cheia na camada 7, só com o filtro "Anime" ligado.
// OBJETIVO DO AGENTE:
//   Duas camadas da fotografia de anime, adaptadas para terror:
//   1. aberração cromática de lente: os canais se afastam do centro, nulo no
//      meio e crescendo para as bordas, então o que o jogador mira fica limpo;
//   2. degradê: um véu mínimo no topo e o pé da tela escurecido, puxando o
//      olho para o meio da cena.
//   O resto do filtro (difusão, névoa, foco, ajuste de cor) é do Environment.
// ==============================================================================
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
// Fração da largura da tela que os canais se afastam no canto, na horizontal.
// 0.0016 ≈ 2 px em 1280 (0.008 dava 10 px e já era chamativo demais).
uniform float aberration : hint_range(0.0, 0.03) = 0.0016;
uniform vec4 haze_color : source_color = vec4(0.96, 0.9, 0.82, 1.0);
uniform float haze_strength : hint_range(0.0, 0.5) = 0.02;
uniform float floor_shade : hint_range(0.0, 0.6) = 0.32;

void fragment() {
	// Aberração radial: cresce com o quadrado da distância ao centro.
	vec2 from_center = SCREEN_UV - vec2(0.5);
	float reach = dot(from_center, from_center) * 4.0;
	vec2 shift = from_center * aberration * reach;
	vec3 image = vec3(
		texture(screen_tex, SCREEN_UV + shift).r,
		texture(screen_tex, SCREEN_UV).g,
		texture(screen_tex, SCREEN_UV - shift).b);

	// UV.y vale 0 no topo e 1 no pé da tela.
	float top = pow(1.0 - UV.y, 2.0);
	float bottom = smoothstep(0.55, 1.0, UV.y);
	// Véu em tela (screen blend): clareia sem estourar o que já é claro.
	vec3 veiled = 1.0 - (1.0 - image) * (1.0 - haze_color.rgb * haze_strength * top);
	COLOR = vec4(veiled * (1.0 - floor_shade * bottom), 1.0);
}
