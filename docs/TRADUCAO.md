# Países e idiomas

## Como está (28/12/2026)

- **Pronto nas duas versões (4.0 e 4.7):** inglês, chinês simplificado, russo, espanhol da América Latina, japonês, coreano e alemão, em menus, objetivos, tablet, terminal, bolsa, placas, documentos e legendas das falas. Português continua sendo o padrão. Troca em Configurações > **Idioma / Language**, durante o jogo.
- **A tradução foi feita por IA.** Cada idioma precisa da revisão de um falante nativo antes de vender o jogo.
- **Falas:** estão traduzidas as que existem no jogo hoje. As gravações novas de `personagens/GRAVACOES.md` só entram depois de aprovadas.
- **Continuam em português:** palavras desenhadas dentro das plantas da parede (`game/assets/signage`, são imagens) e nomes próprios.
- **Letras:** o jogo usa as do Windows do jogador. Falta incluir uma fonte livre para chinês, japonês, coreano e russo.

### Como mexer

- O português no código é a chave. `game/locale/<idioma>.po` traz cada frase em português (`msgid`) e a tradução (`msgstr`). Corrigir uma tradução é editar o `msgstr`, com qualquer editor de `.po` (Poedit, por exemplo).
- **Mudou ou criou uma frase no código?** Mude ou acrescente o `msgid` igual em todos os `.po`. Vale também para as falas. `idioma_tests.gd` roda na suíte e acusa o que faltar, encaixe (`%s`, `%d`) trocado e número que sumiu.
- Texto montado em partes precisa de `tr("... %s") % valor`; texto de várias linhas, de `Idioma.t()`. Rótulo simples o Godot traduz sozinho.
- **Numa fala traduzida**, mantenha `Nome: ` com dois-pontos e espaço comuns (e `[` ou `(` comuns nas descrições): é assim que a legenda destaca quem fala.
- **Idioma novo:** crie o `.po`, acrescente em `NOMES` (`game/scripts/idioma.gd`) e na lista `locale/translations` do `project.godot`.
- Só o teste de texto: `-- --smoke-test --idioma-lista`. Fotos das telas: `-- --smoke-test --ui-capture --idioma=de,ru`, que também avisa texto que não cabe (`IDIOMA_NAO_CABE`) e placa que cresceu demais (`IDIOMA_PLACA_LARGA`).
- Os `.po` são iguais nas duas versões; copie de uma para a outra.

## Pesquisa de 28/12/2026
### Onde esse tipo de jogo vende

Não achei estatística pública só de "terror indie barato por país". Os casos mais parecidos:

| Jogo | Países |
|---|---|
| [DON'T SCREAM](https://wnhub.io/news/indie/item-42422) (terror indie, vendas, 2023) | EUA 24%, Rússia 10%, Alemanha 9%, Japão 9%, Argentina 5% |
| [R.E.P.O.](https://wnhub.io/news/indie/item-47358) (terror cooperativo, estimativa, 2025) | EUA 29%, Rússia 10%, Canadá 4% |
| [World of Horror](https://gamalytic.com/game/913740) (estimativa de jogadores) | EUA 36%, China 11%, Reino Unido 5% |

[Idiomas de quem usa o Steam](https://store.steampowered.com/hwsurvey/Steam-Hardware-Software-Survey-Welcome-to-Steam) (novembro de 2026): inglês 39,5%, chinês simplificado 21,9%, russo 10,2%, espanhol da Espanha 4,7%, português do Brasil 4,3%.

Em [21 jogos com dados reais](https://www.trapster.gg/blog/game-localization-steam) (gêneros variados), as listas de desejos vieram de: EUA 28,6%, Alemanha 8,6%, Rússia 7,1%, China 6,5%, Brasil 2,9%.

### O que jogos parecidos traduziram

Loja do Steam, 28/12/2026: 18 jogos de terror indie de até US$ 15, escolhidos à mão pela semelhança (The Exit 8, Iron Lung, Buckshot Roulette, Mouthwashing, Chilla's Art e outros). É uma amostra pequena, só de jogos que deram certo.

| Idioma | Quantos dos 18 |
|---|---|
| Inglês | 18 |
| Japonês, coreano | 13 |
| Chinês simplificado, russo | 12 |
| Alemão | 11 |
| Francês, português do Brasil, chinês tradicional | 10 |
| Espanhol da Espanha, italiano | 9 |
| Espanhol da América Latina, turco | 8 |

Voz: quase todos têm em um idioma só ou não marcam nenhum; o resto é legenda. O Steam não mostra vendas por país de outros jogos. A contagem de análises por idioma, que ajudaria, recusou as consultas neste dia.

### Ordem sugerida

1. **Inglês**: abre EUA, Canadá e Reino Unido, e serve de base para os outros.
2. **Chinês simplificado e russo**: muita gente e, nos dois, pouca alternativa em inglês.
3. **Espanhol da América Latina**: próximo do português e fácil de revisar.
4. **Japonês, coreano e alemão**: comuns nesse gênero; depois, se a página do Steam mostrar interesse desses países.

Traduzir primeiro a **página do Steam**; os países que mais colocarem o jogo na lista de desejos decidem a ordem final. Vozes: português e inglês; o resto só com legenda.

## O que falta

- Revisão por falante nativo, principalmente em chinês e russo.
- Refazer a tradução das falas que mudarem (o teste avisa quais).
- Fonte incluída no jogo.
