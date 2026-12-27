// ==============================================================================
// NIGHTSHIFT — TUBO CRT DE MONITOR (curvatura na própria tela)
// ==============================================================================
// FAMÍLIA: Pós-Processamento & Shaders (res://shaders/crt_screen.gdshader)
// APLICAÇÃO:
//   material_override do vidro das TVs da segurança (Art.crt_glass).
// OBJETIVO DO AGENTE:
//   Diferente de crt.gdshader, este não amostra a tela do jogo: a imagem sai
//   do vidro da própria TV (EMISSION) e o vidro continua recebendo a luz da
//   sala, por isso reflete e parece aceso por dentro. Desligada (brightness 0),
//   sobra só o vidro escuro.
// ==============================================================================
shader_type spatial;

uniform sampler2D feed : source_color, filter_linear_mipmap;
uniform float curvature : hint_range(1.0, 12.0) = 4.0;
uniform float chromatic_aberration : hint_range(0.0, 5.0) = 0.8;
uniform float line_count : hint_range(50.0, 800.0) = 260.0;
uniform float line_opacity : hint_range(0.0, 1.0) = 0.22;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.3;
uniform float brightness : hint_range(0.0, 2.0) = 1.0;
// Largura / altura do vidro: corta as laterais da câmera em vez de achatar.
uniform float glass_aspect = 1.78;

void fragment() {
	// Curvatura do vidro: estica a UV a partir do centro da tela.
	vec2 uv = UV * 2.0 - 1.0;
	vec2 bulge = abs(uv.yx) / vec2(curvature);
	uv = uv + uv * bulge * bulge;
	uv = uv * 0.5 + 0.5;
	// Borda da imagem some em vez de cortar reto.
	vec2 rim = smoothstep(vec2(0.0), vec2(0.02), uv) * smoothstep(vec2(0.0), vec2(0.02), 1.0 - uv);
	uv = clamp(uv, vec2(0.0), vec2(1.0));

	vec2 shot = uv;
	vec2 pixels = vec2(textureSize(feed, 0));
	shot.x = (uv.x - 0.5) * min(1.0, glass_aspect * pixels.y / pixels.x) + 0.5;
	float split = chromatic_aberration * 0.001;
	vec3 col = vec3(
		texture(feed, vec2(shot.x + split, shot.y)).r,
		texture(feed, shot).g,
		texture(feed, vec2(shot.x - split, shot.y)).b);
	// O tubo nunca fica preto: fósforo aceso, mais claro nas sombras.
	col = pow(col, vec3(0.8)) * vec3(1.35, 1.55, 1.45) + vec3(0.006, 0.013, 0.012);

	// Varredura segue a UV curvada. De longe as linhas ficam menores que um
	// pixel e viram desenho torto (moiré): aí elas somem.
	float cycles = fwidth(uv.y) * line_count * 0.5;
	float line = sin(uv.y * line_count * 3.14159) * 0.5 + 0.5;
	col *= 1.0 - line * line_opacity * (1.0 - smoothstep(0.2, 0.45, cycles));
	// Faixa clara que desce devagar, como câmera e tubo fora de sincronia.
	col *= 1.0 + 0.12 * smoothstep(0.12, 0.0, abs(fract(uv.y - TIME * 0.09) - 0.5));

	vec2 edge = uv * (1.0 - uv.yx);
	float vig = pow(clamp(edge.x * edge.y * 15.0, 0.0, 1.0), vignette_strength);

	ALBEDO = vec3(0.012, 0.016, 0.015);
	ROUGHNESS = 0.22;
	// Reflexo fraco: a lâmpada da sala não pode tapar uma câmera escura.
	SPECULAR = 0.2;
	EMISSION = col * vig * rim.x * rim.y * brightness;
}
