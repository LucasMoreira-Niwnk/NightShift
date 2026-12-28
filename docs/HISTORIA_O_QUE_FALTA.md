# O que a história está precisando

Estudo de 28/12/2026: os cinco roteiros e a bíblia (`docs/narrative/LORE.md`) comparados com o que cada cena mostra no código, mais fotos dos personagens no 4.0. Nada foi mudado no jogo nem no roteiro. **Tem spoiler.**

## Resumo

A história está inteira e jogável do começo aos três finais. O que falta é **ver e ouvir** as pessoas dela:

1. **Ninguém tem corpo.** Todo humano é um boneco liso, sem rosto, roupa ou movimento.
2. **Ninguém tem voz.** São cerca de 125 falas (uns 850 palavras, 6 a 7 minutos), todas só em legenda. A história gira em torno de uma voz falsa.
3. **Vários momentos fortes são só uma frase entre colchetes**, sem nada acontecendo na tela.

## Prioridade 1 — sem isso a história não funciona

### Personagens

Todos os bonecos saem da mesma função (`humanoid()`, em `chapter_world.gd`), usada em 9 pontos do código. Trocar ali resolve quase todos de uma vez. Basta **um corpo masculino e um feminino, com esqueleto**, variando rosto e roupa.

| Quem | Onde aparece | O que precisa ter |
|---|---|---|
| **Daniel** (o mais importante) | Duplo na CAM-01 (cap. 1); gravação da porta (cap. 2); ocupante da cadeira, crachá e lado de fora do vidro (cap. 4); reflexo (cap. 5) | Rosto reconhecível, 29 anos, uniforme e crachá. No cap. 4 o texto diz "É Daniel", mas o que vira a cabeça é um boneco verde sem rosto |
| **Henrique** | Fotografia e cadeira (cap. 2); quatro gravações e a gravação infinita (cap. 3); perfis (cap. 5) | Rosto diferente do de Daniel, uniforme da segurança, crachá 017. Ele precisa olhar para a lente |
| **Helena, Marcos, Clara, Rafael e Elisa** | Gravação da reunião (cap. 2) e parede de perfis (cap. 5) | Roupa de escritório de 2006. Hoje são cinco bonecos iguais; nos perfis, dois círculos num chiado |
| **Novo funcionário** | Gravação do dia 15 (cap. 2) | Mesmo corpo de Daniel, sempre de costas ou no escuro: o roteiro pede sem rosto |
| **Figura da CAM-00** | Cap. 4 | Pode ser o corpo de Daniel quase todo no escuro |

Augusto e a Dra. Sandoval **não precisam de corpo**: a história pede só a voz dos dois. O MÍMESIS também não.

### Vozes

| Voz | Falas | Observação |
|---|---|---|
| Daniel | ~52 | Também é usada atrás da porta (cap. 2), no arquivo original e no gravador do Final B |
| MÍMESIS | ~28 | Mistura das vozes de Augusto, Henrique e Daniel; dá para montar com as três prontas |
| Augusto | ~25 | Som de rádio, calmo. No cap. 4 a voz precisa falhar: é a revelação |
| Henrique | ~8 | Telefone e fita. "Não olhe para trás" sussurrado atrás do jogador hoje é só chiado |
| Sandoval, operadora, pesquisador, funcionário | ~6 | Uma ou duas frases cada |

Se for em partes, comece pelo Augusto e pelo sussurro do Henrique.

### Animações

- Andar (duplo, gravações, reunião).
- Sentado, parado e respirando (ocupante, CAM-00, Henrique). Hoje o boneco "senta" afundado no chão, com as pernas retas.
- Virar a cabeça devagar (ocupante, Henrique na gravação infinita, perfis olhando todos juntos).
- Pegar o envelope (duplo, cap. 1).
- Atender o telefone (Henrique, gravação B).
- Digitar, arquivar, falar ao telefone (perfis, cap. 5).
- Bater no vidro (Daniel do lado de fora, cap. 4). Hoje são caixinhas paradas.

## Prioridade 2 — a cena existe, mas é só texto

### Objetos

| Objeto | Cap. | Hoje |
|---|---|---|
| Fotografia de Henrique | 2 e 3 | Só texto. É a pista do puzzle das pastas |
| Retratos dos funcionários (corredor, laboratório, corredor repetido) | 3 e 5 | Molduras cinza vazias. No corredor repetido elas somem para assustar, mas não há nada nelas para sentir falta |
| Ficha do Daniel com a foto arrancada | 3 | Só texto. É a primeira pista forte do Final C |
| Crachá da sessão 019, com a foto do Daniel | 4 | Só texto. É a prova de que ele já viveu esta noite |
| Microcassete e fitas (Henrique, Augusto, teste 14) | 3 e 4 | Caixa simples; a fita nunca roda |
| Módulo de voz SV-2 | 4 | Só a alavanca gira; o texto diz que ele "desliza para fora" |
| Documentos do quadro de cortiça | 5 | Quatro papéis em branco, já presos antes de o jogador organizar |
| Ponto de ônibus e celular | Final A | Não existem: o fim é uma janela de texto |

As fotos podem ser tiradas do próprio modelo 3D. Assim o rosto da ficha é o mesmo da gravação, e é isso que o puzzle pede.

### Efeitos

| Efeito | Cap. | Hoje |
|---|---|---|
| Amanhecer na porta da recepção | Final A | Uma luz laranja; o céu continua de noite |
| Imagem congelando com moldura de câmera | Final A | Uma frase. É a dúvida final do jogo |
| Prédio se desfazendo por camadas | Final C | Os objetos só somem |
| Perfis apagando um a um, Henrique por último, "Obrigado" | Final A | Apagam juntos, longe do jogador, que só lê |
| Reflexo que fica parado | 5 | Boneco atrás do vidro; com o corpo de Daniel passa a funcionar |
| Papéis caindo do quadro ao errar | 5 | Uma frase |
| Rosto de Daniel no segundo em que o ocupante vira | 4 | Precisa de um pouco de luz do monitor no rosto |

### Sons

- Porta batendo com força (cap. 2, usa o som de batida de mão).
- Maçaneta mexendo (cap. 1, mexe em silêncio).
- Fita rodando e clique de gravador.
- Cadeira girando (cap. 4).
- Trinco elétrico e porta do subsolo (caps. 3 a 5, usam um clique de interruptor).
- Ecos da descida (cap. 5): hoje chiado; precisam ser as falas dos capítulos anteriores.
- Disjuntor caindo e motores parando (contenção e Final A).
- Passarinhos e rua cedo (finais A e C).

## Prioridade 3 — melhora, mas não segura nada

- Respiração do Daniel nos sustos.
- Mão pegando papel, fita e crachá (hoje existe um gesto só para tudo).
- Marcas do Henrique pelo prédio, com a mesma letra das notas.
- Mesa de cada funcionário no 2º andar com algo da rotina que aparece no perfil dele.
- Opção de reduzir as piscadas de luz, que o roteiro pede.

## Coisas que não batem (decisão do autor)

1. **Data da reunião.** A ata e a gravação (cap. 2) dizem 14/11/2008. A bíblia diz 16/08/2006, na véspera do incidente. Do jeito que está, pessoas mortas em 2006 se reúnem em 2008.
2. **Fim do capítulo 2.** O texto diz que Henrique está sentado na cadeira; a câmera mostra o vulto de névoa, em pé.
3. **Pista da fotografia.** O jogo manda comparar o uniforme e o rosto da foto, mas o texto dela não fala de nenhum dos dois. O puzzle ainda se resolve pelo cartaz do RH.
4. **Número da câmera.** O arquivo D chama a sala de segurança de CAM-01, que é a recepção. A gravação infinita diz CAM-07, mas mostra a segurança.

## Não mexer

- Nenhuma câmera mostrar o Daniel jogável é pista do Final C, não falta de corpo.
- O vulto de névoa sem rosto está certo no corredor, no vidro e na contenção.
- Sem combate, perseguição ou morte.

## Ordem sugerida

1. **Corpo do Daniel e do Henrique**, com andar, sentar e virar a cabeça.
2. **Fotos** tiradas deles: retrato, fichas e crachá.
3. **Os quatro erros acima**, depois da decisão.
4. **Vozes**, começando por Augusto.
5. **Os cinco funcionários** e a parede de perfis.
6. **Final A**, depois o C.
7. Sons e o resto.

Os corpos, o esqueleto e os movimentos básicos já existem em [personagens](personagens/README.md); falta colocá-los no jogo no lugar dos bonecos. Precisa vir de fora: as vozes ([ficha](personagens/CARISMA_E_VOZES.md)), alguns sons e talvez animações mais específicas. O repositório é público, então só serve material que permita redistribuir (de preferência CC0). Todo o resto dá para fazer no projeto.

## Limites deste estudo

Feito lendo roteiro e código, com fotos paradas do ocupante, dos perfis, do reflexo, do laboratório, da CAM-00 e do corredor de pesquisa. Ninguém jogou do começo ao fim. A contagem de falas é aproximada.
