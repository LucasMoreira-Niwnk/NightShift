extends RefCounted
# Mede placa de vídeo e processador em menos de meio segundo, para a qualidade
# "Automático" (game_settings.gd). 1.0 = o PC de referência: RTX 4060 Laptop.
# ponytail: a placa é medida só em conta (compute), sem memória de vídeo; o
# processador, num núcleo só. Ajustar PLACA_MS e PROCESSADOR_MS se errar.
const PLACA_MS := 1.2
const PROCESSADOR_MS := 4.1
const DURACAO_PLACA_MS := 150.0
const RODADAS_PROCESSADOR := 10

# Muda quando a peça muda: é o que faz o automático medir de novo.
static func computador() -> String:
	# O número muda junto com as regras do automático: quem já mediu mede de novo.
	return RenderingServer.get_video_adapter_name() + " | " + OS.get_processor_name() + " | 2"

# Menor tempo da mesma conta pesada, em ms; -1 sem Vulkan. Repete por
# DURACAO_PLACA_MS porque a placa parada começa com o relógio baixo.
static func placa_ms() -> float:
	var rd := RenderingServer.create_local_rendering_device()
	if rd == null: return -1.0
	var fonte := RDShaderSource.new()
	fonte.source_compute = """#version 450
layout(local_size_x = 64) in;
layout(set = 0, binding = 0, std430) restrict buffer Saida { vec4 v[]; };
void main() {
	vec4 a = vec4(gl_GlobalInvocationID.x) * 0.0001;
	for (int i = 0; i < 8000; i++) a = fma(a, vec4(0.999), vec4(0.001, 0.002, 0.003, 0.004));
	v[gl_LocalInvocationIndex] = a;
}"""
	var spirv := rd.shader_compile_spirv_from_source(fonte)
	if not spirv.compile_error_compute.is_empty():
		push_warning("Automático: " + spirv.compile_error_compute)
		rd.free()
		return -1.0
	var shader := rd.shader_create_from_spirv(spirv)
	var saida := rd.storage_buffer_create(64 * 16)
	var ligacao := RDUniform.new()
	ligacao.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	ligacao.binding = 0
	ligacao.add_id(saida)
	var conjunto := rd.uniform_set_create([ligacao], shader, 0)
	var pipeline := rd.compute_pipeline_create(shader)
	var melhor := INF
	var fim := Time.get_ticks_usec() + int(DURACAO_PLACA_MS * 1000.0)
	while Time.get_ticks_usec() < fim:
		var inicio := Time.get_ticks_usec()
		var lista := rd.compute_list_begin()
		rd.compute_list_bind_compute_pipeline(lista, pipeline)
		rd.compute_list_bind_uniform_set(lista, conjunto, 0)
		rd.compute_list_dispatch(lista, 4096, 1, 1)
		rd.compute_list_end()
		rd.submit()
		rd.sync()
		melhor = minf(melhor, (Time.get_ticks_usec() - inicio) / 1000.0)
	for recurso in [pipeline, conjunto, saida, shader]: rd.free_rid(recurso)
	rd.free()
	return melhor

# Menor tempo para ordenar a mesma lista: código do motor, não GDScript.
static func processador_ms() -> float:
	var sorteio := RandomNumberGenerator.new()
	sorteio.seed = 4711
	var lista := PackedFloat32Array()
	for i in 60000: lista.append(sorteio.randf())
	var melhor := INF
	for rodada in RODADAS_PROCESSADOR:
		var copia := lista.duplicate()
		var inicio := Time.get_ticks_usec()
		copia.sort()
		melhor = minf(melhor, (Time.get_ticks_usec() - inicio) / 1000.0)
	return melhor
