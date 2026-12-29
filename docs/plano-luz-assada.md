# Plano — luz assada do jeito certo (Godot 4.7)

Base: pesquisa de 2026-12-28 (docs do Godot 4.7, LightmapGI). Nada executado ainda.

## Objetivo
Lâmpadas fixas com luz e sombra 100% no lightmap (sem sombra em tempo real), sem artefatos, e sem o encaixe por posição.

## Escopo
- Só no **4.7**. No 4.0 a luz assada fica desligada (opção some ou fica cinza).
- Fica em tempo real: lanterna, luzes que piscam, Memesis/vultos, portas, lua (Dynamic + shadowmask Replace).

## Fases

### 1. Prédio estático vira cena salva
- Gerar uma vez o que não se mexe (paredes, lajes, escadas, móveis fixos) e salvar como `scenes/predio_estatico.tscn`.
- O jogo passa a **instanciar essa cena** em vez de montar essas peças em código. Portas, objetos da história e luzes dinâmicas continuam por código.
- Apaga: `scene_export.gd`, o encaixe por posição de `baked_light.gd`, `<parte>-malhas.json`, `cenario_ids_40.json` (se só servia a isso).
- Pronto quando: a cena carrega no jogo e os testes passam sem bake nenhum.

### 2. Geometria boa para lightmap
- Trocar caixas que se cruzam por paredes contínuas (Blender → `.glb`, importação "Static Lightmaps", `.unwrap_cache` no Git).
- Modelos importados (plantas, móveis) também com "Static Lightmaps" → entram no bake.
- Pronto quando: nenhuma malha estática sem UV2 (`conferir()` reporta 0).

### 3. Luzes
- Lâmpadas fixas: `light_bake_mode = STATIC`, `light_size` 0,05–0,15 (sombra macia), `shadow_enabled = false` no jogo.
- Luz que muda com a energia: Static também, coberta pelos dois bakes (aceso/apagado). Só a que pisca de verdade continua Dynamic.
- Lua: Dynamic, `shadowmask_mode = REPLACE`.
- `light_culling.gd`: ignorar as Static (não há o que cortar).

### 4. Bake
- Um `LightmapGI` para o interior (térreo + 2º andar juntos, `interior = true`) e um para o exterior.
- `texel_scale` para ~0,05 m nas salas, `supersampling = true` (fator 2), `directional = true` se o normal map pedir, denoiser JNLM (ou OIDN se instalado), `bounces 3`, qualidade High.
- Sondas: `generate_probes_subdiv = 8`.

### 5. Validação
- Capturas antes/depois nos mesmos pontos (recepção, corredor, segurança, 2º andar, calçada, escada).
- fps nos mesmos pontos: espera-se ganho por tirar as sombras em tempo real das lâmpadas fixas.
- Suítes do 4.7 passando.

## Riscos / decisões pendentes
- **Lâmpadas que apagam no roteiro** (apagão do cap. 1, subsolo): **decidido (Lucas, 2026-12-29): segundo bake apagado.** Cada LightmapGI ganha dois `LightmapGIData` (aceso / apagado), e o jogo troca `light_data` quando a energia muda (`set_interior_power`, `corridor_powered`). Custo: dobra o tamanho dos `.exr` e o tempo de bake; a troca pode dar um soluço de carregamento (medir; pré-carregar os dois).
- Fase 2 é a mais cara (modelagem). Dá para começar só pela fase 1 + 3 + 4 e medir.
- 4.0 e 4.7 divergem no cenário a partir da fase 1 (regra do projeto: mudar os dois juntos) — decidir se o 4.0 recebe a cena estática sem bake.

## Diário da execução (branch `feat/luz-assada-47`, worktree `game lucas-luz`)

### 2026-12-29 — causas achadas no bloco de teste

Ferramentas novas (rodam na área de trabalho invisível):
- `addons/assar_luz`: `--editor -- --assar=res://cena.scn` abre a cena, cria o `.lmbake`, aperta "Bake Lightmaps", salva e fecha. `tools/assar.ps1 <cenas>` chama isso.
- `scripts/ver_assado.gd`: abre a cena do bake com tudo branco fosco, sem luz de tempo real nem céu, e fotografa cada lâmpada. `--tempo-real` faz o gabarito (sem lightmap, lâmpadas acesas).
- `scripts/ver_assado_jogo.gd`: o mesmo dentro do jogo (`-- --ver-assado`). Preto = sem mapa.
- `scenes/bake/teste/reduzir.gd`: recorta a cena do bake numa caixa em planta e muda propriedades do LightmapGI (`--lm.texel_scale=2.0`). Um bloco de 303 peças assa em 6 min.

Achados:
1. **Três partes = salas incompletas.** Malha ia para a parte pela camada, luz pela posição: a luz do 2º andar assava sem as paredes e o teto da sala dela. Vazava e a sala saía escura. → um bake só (`predio`). 39 GB de RAM sobram.
2. **Luz de céu dentro do prédio.** Ambiente "Cena" acendia de azul o chão fora do alcance das lâmpadas. → ambiente = cor da noite do jogo (0,18/0,26/0,30 × 0,04).
3. **Luz dobrada no jogo.** A lâmpada assada continuava pintando o cenário em tempo real, com a sombra listrada (acne) por cima da assada. → no jogo ela vira `BAKE_STATIC` (só acende jogador, porta e modelo importado). Corredor assa só a rebatida (pisca no ritmo).
4. **10 cm por pixel apaga sombra pequena.** `texel_scale = 2`: o atlas dobrou e o bake levou o mesmo tempo.
5. **Modelo importado pequeno assa mal** (cabeça do boneco metade clara, caixas com faces trocadas). No jogo ele já fica de fora do mapa (sem UV2) e é iluminado em tempo real; só a sombra dele vai para o chão assado.

Não era problema: as "travadas" do bake. O editor só é lento (~1 s por peça) e quase não usa a placa nem a CPU; eu matava antes de terminar. A única trava real era o editor reabrir as cenas pesadas do bake em abas — `assar.ps1` limpa as abas antes.
