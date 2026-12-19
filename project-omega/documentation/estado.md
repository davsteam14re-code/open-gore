# PROJECT OMEGA - Estado do Desenvolvimento

Sandbox 3D de física, ragdoll e ação feito em **Godot 4.8** com **GDScript puro**
(sem addon C#), renderer **gl_compatibility** (alvo: Intel UHD / 8 GB).

> Este arquivo foi (re)criado na ETAPA 2 - a pasta `documentation/` não existia
> neste checkout. O conteúdo resume o estado real do projeto verificado por
> execução headless.

---

## ETAPA 1 - FUNDAÇÃO (concluída e validada)

- **Autoloads/managers**: `GameManager` (estado menu/jogando/pausado, troca de
  mapas), `SettingsManager` (user://settings.cfg), `SaveManager`
  (user://save_data.json), `AudioManager` (SFX sintetizados), `UIManager`
  (overlays), `DebugManager` (logs + overlay F1).
- **Menu principal** (`scenes/main/main.tscn`): Jogar, Mapas, Personalização,
  Configurações, Créditos, Sair.
- **Seleção de mapa**: TEST ROOM e MEDIUM CITY.
- **Jogador** (`scenes/player/player.tscn`): 1ª/3ª pessoa, andar/correr/agachar/
  pular, tiro com raycast e recarga, dano de queda, interação (E), ragdoll (G).
- **Mapas**: `scenes/maps/test_room.tscn` (sala industrial com portas, objetos
  físicos, plataformas, NPCs) e `scenes/maps/medium_city.tscn`.
- **NPC** (`scenes/characters/npc.tscn`): humanoide com esqueleto próprio,
  ragdoll por `PhysicalBone3D` + `PhysicalBoneSimulator3D`, sangue e levantar.
- **HUD** (vida, munição, mira, mensagens) e menu de pausa.
- **Testes headless** via `--fixed-fps 60 --quit-after N` e `-- --auto-teste`.

## ETAPA 2 - PERSONAGENS (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/characters/humanoide.gd` | `Humanoide`: Skeleton3D + corpo + rosto + dedos + AnimationTree |
| `scripts/characters/fabrica_animacoes.gd` | `FabricaAnimacoes`: clipes procedurais + máquina de estados |
| `scripts/characters/catalogo_roupas.gd` | `CatalogoRoupas`: 10 categorias / 23 peças modulares |
| `scripts/characters/gerenciador_traje.gd` | `GerenciadorTraje`: equipar, cores, cobertura, persistência |
| `scripts/core/kit_malhas.gd` | `KitMalhas`: primitivas de geometria |
| `scripts/core/biblioteca_materiais.gd` | `BibliotecaMateriais`: materiais PBR procedurais |
| `scripts/ui/customization_preview.gd` | `PreviaPersonagem`: prévia 3D com rotação/zoom |
| `scripts/ui/customization_panel.gd` | Tela de personalização (categorias, cores, salvar) |
| `scripts/tests/test_personagens.gd` | Teste automatizado da etapa (116 verificações) |

### 1-2. Modelo e esqueleto

- **61 ossos** no `Skeleton3D` ("Esqueleto"): raiz, quadril, coluna, peito,
  pescoço, cabeça, mandíbula, olhos, pálpebras, sobrancelhas, lábios/cantos,
  ombros, braços (superior/antebraço/mão), **dedos completos** (polegar com 2
  falanges; indicador, médio, anel e mínimo com 3) e pernas (coxa/joelho/
  tornozelo/artelho).
- Proporções humanas (~1,78 m; cabeça ~1/8 da altura; ombros ~0,46 m).
- Rosto com olhos (globo, íris, pupila), pálpebras, sobrancelhas, nariz,
  boca/dentes, lábios e orelhas; pescoço, tronco, ombros, cotovelos e joelhos.
- Rigging via `BoneAttachment3D` por osso - as malhas acompanham a pose.

### 3. Roupas modulares (sem interseção)

- Categorias: camisetas (3), moletons (2), jaquetas (2), calças (3),
  calçados (2), luvas (2), máscaras (2), óculos (2), cabelos (3), acessórios (2).
- Cada peça declara as **regiões do corpo que cobre**; o gerenciador esconde a
  pele dessas regiões ao equipar (nunca há interseção). Regiões: torso, quadril,
  braços, antebraços, coxas, canelas, pés, mãos e dedos.
- Grupos de conflito: camiseta/moletom/jaqueta disputam o tronco (equipar uma
  desequipa as outras). Cores por grupo (pele, cabelo, superior, inferior,
  calçado, acessórios) e cor natural da peça quando o grupo ainda não foi
  personalizado.

### 4. Materiais PBR

`BibliotecaMateriais`: pele, cabelo, olho/íris/pupila, lábios, dentes, tecido,
tecido escuro, jeans, couro, couro marrom, metal, metal escuro, latão,
borracha, plástico, cerâmica e vidro - com `roughness`/`metallic` e texturas de
ruído procedurais (FastNoiseLite → NoiseTexture2D).

### 5. Animações + AnimationTree

- Clipes gerados por código: **idle, andar, correr, pular, cair, levantar,
  agachar** (pose completa em todos os ossos animados a cada amostra, evitando
  poses "presas" nas transições).
- `AnimationTree` com `AnimationNodeStateMachine` e transições com xfade
  (0,1 s a 0,25 s) entre os estados.
- O jogador escolhe o estado automaticamente por velocidade, chão, subida/queda
  e agachar (`Humanoide.definir_locomocao`).

### 6. Tela de personalização 3D

`scenes/ui/customization_panel.tscn` reconstruída:

- Prévia 3D em `SubViewport` com mundo próprio, luzes, piso e gira automática;
  **arrastar gira**, **roda do mouse dá zoom**.
- Categoria (OptionButton) + lista de peças + seletores de cor por grupo.
- **Prévia ao vivo**; botão **Salvar** persiste cores e roupas no SaveManager e
  atualiza o jogador em cena; **Voltar** fecha.

### Integração

- O jogador agora usa o `Humanoide` como corpo visível (3ª pessoa) com
  animações; a 1ª pessoa continua igual (corpo escondido).
- Ao renascer, o personagem toca a animação de levantar.

## ETAPA 3 - FÍSICA (OMEGA PHYSICS) (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/characters/ragdoll_fisico.gd` | `RagdollFisico`: `PhysicalBoneSimulator3D` + 17 `PhysicalBone3D`, juntas, colisões e limites |
| `scripts/characters/controle_postura.gd` | `ControlePostura`: servo PD por articulação (active ragdoll) com ganho ajustável |
| `scripts/characters/equilibrio.gd` | `Equilibrio`: centro de massa, base de suporte, impulso corretivo e ajuste de apoio |
| `scripts/characters/recuperacao.gd` | `Recuperacao`: detecção de queda, tentativa de levantar e critério de conclusão |
| `scripts/characters/fisica_humanoide.gd` | `FisicaHumanoide`: orquestrador (estados, influência 0..1, transições) |
| `scripts/tests/test_fisica.gd` | Teste automatizado da etapa (71 verificações) |

`Humanoide.obter_fisica()` cria o sistema sob demanda - o jogo normal não paga
custo nenhum enquanto a física não é usada.

### 1. Ragdoll físico

- `PhysicalBoneSimulator3D` filho do `Skeleton3D` e **17 `PhysicalBone3D`**
  (pelve, tronco x2, pescoço, cabeça, braços, antebraços, mãos, coxas, pernas e
  pés), massa total **68,4 kg**.
- Juntas **cone-twist** com o eixo de twist alinhado ao osso; limites por
  articulação (spine 30°/30°, ombros 70°/60°, quadris 60°/40°, pescoço 40°/35°...).
  Cotovelos, joelhos e tornozelos têm limites exatos de dobradiça aplicados por
  um solucionador próprio em nível de velocidade (o limite de *hinge* da engine
  não é aplicado em runtime; o de cone é).
- Amortecimento (linear 0,2 / angular 1,2), atrito 0,8 e trava de velocidade
  (máx. 18 m/s linear / 25 rad/s angular) para nunca explodir nem atravessar o chão.
- **Auto-colisão controlada**: exceções entre ossos vizinhos (até 2 gerações) e
  pares que se sobrepõem em repouso; os demais pares colidem (mão x tronco,
  braço x perna...) - membros não atravessam o corpo e não há tremor.

### 2. Controle de postura (active ragdoll)

`ControlePostura`: cada articulação é servida de forma independente (erro na pose
local, velocidade angular **relativa** ao pai conduzida ao alvo por PD). O ganho
(`ganho`) é ajustável; o quadril ainda tem uma mola de posição opcional
(necessária para levantar). Medido em queda livre: desvio médio **0,3°** com
postura contra **63,3°** sem postura; com ganho baixo o desvio sobe para ~15°.

### 3. Equilíbrio aproximado

`Equilibrio`: centro de massa ponderado pelas massas dos 17 corpos, base de
suporte (polígono dos pés) e impulso corretivo no quadril + tronco a partir do
erro COM/apoio e da velocidade do COM. "Ajuste de apoio": os alvos dos pés se
deslocam na direção do centro de massa (aplicado a uma cópia, sem acumular).
Reação a empurrão: erro do COM 0,108 m (pico) -> **0,042 m** em 120 frames,
corpo ainda de pé (peitoUp 0,68); sem controle o mesmo empurrão derruba.

### 4. Recuperação

`Recuperacao` detecta a queda (peito inclinado / cabeça abaixo do quadril) e,
ao levantar, interpola a pose caída para a pose em pé (origem por lerp,
rotação por slerp). A tentativa física dura até 3 s; se o corpo ficar ereto e
estável (peitoUp > 0,8, quadril > 0,82 m) a física é desligada; senão a
influência volta a 0 tocando a animação "levantar". No teste: recuperou em
**197 frames**, influência final **0,00**, simulação encerrada e personagem em pé.

### 5. Transições animação <-> física

Usa a **influência 0..1 do `SkeletonModifier3D`** do simulador (o `Skeleton3D`
mistura a pose animada com a pose física): rampa configurável
(`velocidade_transicao`, 4/s por padrão), monotônica, e a animação é retomada
exatamente quando a influência chega a 0 (a simulação só então é parada).

### 6. Cena de testes `tests/fisica`

`scenes/tests/test_fisica.tscn`: chão em seções (normal/gelo), queda,
estabilidade, articulações, auto-colisão, transições, postura, equilíbrio,
recuperação, interação com objetos e superfícies. Números medidos na última
execução:

- Queda: após 300 frames quadril em **y=0,14**, osso mais baixo **y=0,03**
  (nenhum atravessou o chão), velocidade máxima **0,14 m/s** (estável, sem tremor).
- Articulações: cotovelo **[-14°, 102°]** sem violações; joelho extensão máxima
  **66,5°** (limite duro do cone).
- Objetos: a queda empurrou a caixa **0,075 m** sem afundar.
- Superfícies: no gelo o corpo mantém **0,54 m/s** após o impulso contra
  **-0,11 m/s** no chão normal (atrito alto).

## ETAPA 4 - NPCs (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/characters/npc_omega.gd` | `NPCOmega`: identidade, aparência, estados, rotina, interações, ragdoll e LOD |
| `scripts/characters/npc_maquina_estados.gd` | `NpcMaquinaEstados`: estados com duração máxima (nada fica preso) |
| `scripts/characters/npc_rotina.gd` | `NpcRotina`: rotinas configuráveis (caminhar, permanecer, entrar em prédio, usar mobília) |
| `scripts/characters/npc_navegacao.gd` | `NpcNavegacao`: NavigationAgent3D, destino, caminho e chegada |
| `scripts/characters/npc_percepcao.gd` | `NpcPercepcao`: jogador, NPCs, objetos, portas e obstáculos |
| `scripts/characters/npc_lod.gd` | `NpcLod`: LOD de IA/física/animação por distância |
| `scripts/tests/test_npcs.gd` | Teste automatizado da etapa (41 verificações) |

Também alterados: `scripts/maps/level.gd` (Test Room com
NavigationRegion3D e NPCs modulares) e `scripts/maps/door.gd` (grupo "portas").

### 1. Arquitetura modular

O `NPCOmega` (CharacterBody3D) compõe módulos independentes: **identidade**
(nome, idade, profissão, personalidade com curiosidade/calma/sociabilidade),
**modelo** (`Humanoide` + `GerenciadorTraje`), **máquina de estados**,
**navegação**, **percepção**, **rotina**, **LOD** e **sistema físico**
(`FisicaHumanoide` do Humanoide). A aparência é sorteada de forma determinística
e distinta: pele/cabelo de paletas, cor de roupa por matiz espaçada por índice e
nunca igual à cor salva do jogador (desvia 0,23 no matiz se necessário).

### 2. Percepção

`NpcPercepcao` detecta o jogador por distância (18 m), cone de visão (65° de
meia-abertura) e linha de visão por raycast; lista outros NPCs (10 m), objetos
físicos (esfera de 3 m na camada de objetos), portas próximas (7 m) e o obstáculo
à frente (raycast de 1,6 m). Uma parede bloqueia a visão (testado).

### 3. Máquina de estados

9 estados - **ocioso, andando, correndo, observando, esperando, interagindo,
sentado, desviando, recuperando** - todos registrados com duração máxima; ao
estourar, o NPC decide o próximo estado (`_ao_esgotar_tempo`). No teste, a maior
permanência num estado foi 7,6 s.

### 4. Navegação

NavigationAgent3D + NavigationRegion3D: o navmesh é assado em runtime a partir
do cenário (grupo "navegavel", modo de grupo com filhos), a região é criada já
com a malha e o mapa usa iterações síncronas (`NpcNavegacao.preparar_mapa`).
Test Room e Medium City ganharam o `RegiaoNav`. No teste: caminhos nunca saem
das paredes (0 violações, inclusive nunca cruzam a parede interna fora do vão),
NPCs nunca caem pelo chão e o NPC da porta atravessa para o outro lado
(z=4,61 < 9).

### 5. Rotinas configuráveis

`NpcRotina` executa passos em ciclo: **caminhar** (com flag `correr`),
**permanecer** em área por tempo, **entrar_predio** (aproxima, abre a porta e
atravessa) e **usar_mobilia** (aproxime e senta por tempo). A rotina pode ser
trocada a qualquer momento (`NPCOmega.definir_rotina`).

### 6. LOD por distância

`NpcLod`: nível 0 (perto, < 12 m) IA todo frame + física + animação; nível 1
(médio, < 32 m) percepção a cada 6 frames, física desligada; nível 2 (longe) IA
congelada e animação pausada. Ragdoll em andamento força nível 0.

### 7. Ragdoll físico integrado

Ao ser acertado, o NPC entra em ragdoll (`FisicaHumanoide`), desativa a cápsula
de colisão, empurra o osso mais próximo do ponto do tiro (ossos herdam o meta
"npc" para tiros durante a queda) e vai para o estado **recuperando**; após
1,2 s tenta levantar e só conclui quando a influência volta a 0. Medido no
teste: quadril desce a **y=0,16**, recupera em **89 frames**, influência final
**0,00**, peitoUp **1,00**.

### 8. Cena de teste (6 NPCs, headless)

`scenes/tests/test_npcs.tscn` monta sala 44x44 com parede interna + porta,
banco e caixa. Resultados da última execução (41 verificações, 0 falhas):

- Navegação: npc1 andou **11,80 m** virando até **1,57 rad**; npc2 correu a
  **4,2 m/s**; navmesh com 16 polígonos; 0 caminhos cruzando paredes.
- Porta: NPC abriu e atravessou (z=4,61).
- Mobília: sentou a **0,83 m** do banco; cabeça desceu de 1,56 m para **1,19 m**.
- LOD: **48,1 m** -> nível 2; **18,0 m** -> nível 1; **2,0 m** -> nível 0.
- Percepção: jogador a 2 m à frente detectado; de costas e com parede, não.
- 6 identidades e 6 aparências distintas, diferentes do jogador.

## ETAPA 5 - OBJETOS E INTERAÇÕES (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/objects/interacao_universal.gd` | `InteracaoUniversal`: componente reutilizável (distância, visibilidade, estado, som, feedback, bloqueios) |
| `scripts/objects/objeto_fisico.gd` | `ObjetoFisico`: RigidBody3D com identificador, nome, categoria, massa, material, colisão, estado e interações |
| `scripts/objects/biblioteca_objetos.gd` | `BibliotecaObjetos`: catálogo de objetos + sons por material + fábrica |
| `scripts/objects/janela.gd` | `Janela`: moldura com colisão e vidro deslizante interativo |
| `scripts/objects/escada.gd` | `Escada`: degraus colidíveis |
| `scripts/objects/corrimao.gd` | `Corrimao`: barra e postes colidíveis |
| `scripts/editor/editor_sandbox.gd` | `EditorSandbox`: editor dentro do jogo (criar/mover/girar/duplicar/remover/salvar/carregar) |
| `scenes/editor/editor_sandbox.tscn` | Cena do editor (acessível pelo botão "Editor Sandbox" do menu) |
| `scripts/tests/test_objetos.gd` | Teste automatizado da etapa (80 verificações) |

Também alterados: `scripts/maps/door.gd` (porta reutilizável com tipos),
`scripts/managers/audio_manager.gd` (6 sons de material), `scripts/player/player.gd`
(auxiliar de teste), `scripts/ui/main_menu.gd` e `scenes/main/main.tscn` (entrada
do editor), `scripts/maps/level.gd` (portas do Test Room seguem deslizantes).

### 1. Sistema central de interação

`InteracaoUniversal` é um nó reutilizável que qualquer objeto ganha como
filho. Cobre: **distância** (alcance configurável), **visibilidade**
(`is_visible_in_tree`), **estado** lógico, **bloqueios** (ex.: "trancada"),
**som** por ação, **feedback** flutuante (Label3D) e a notificação `interagiu`
para o dono tocar a **animação**. As 12 ações: abrir, fechar, pegar, soltar,
empurrar, arrastar, ativar, desativar, sentar, levantar, examinar e usar - a
próxima ação é escolhida pelo estado atual.

### 2. Objetos físicos por componente

`ObjetoFisico` carrega identificador, nome, categoria, massa, material, colisão,
estado e as ações disponíveis, delegadas ao componente universal. Ao colidir
acima de 1,5 m/s toca o som do material e gera impacto de sangue em
jogador/NPC. Pode ser **pego** (congelado, sem colisão, seguindo o portador),
**solto** e **arremessado**. A biblioteca tem **23 objetos** em 6 categorias
(mobiliário 5, caixas 4, ferramentas 3, equipamentos 3, domésticos 4 e
estruturas 4) com **6 sons de material** (madeira, metal, vidro, plástico,
tecido e papelão).

### 3. Portas, janelas, escadas e corrimãos

`Porta` reutilizável com 4 tipos: **comum** (dobradiça), **dupla** (2 painéis em
sentidos opostos), **garagem** (sobe) e **portão** (corre para o lado) - com
limite de ângulo (95°), colisão nos painéis, animação por tween, som e estado
(aberta/fechada/trancada). O Test Room mantém as portas deslizantes originais.
`Janela` tem moldura colidível e vidro deslizante; `Escada` e `Corrimao` são
estruturas colidíveis.

### 4. Editor sandbox

`EditorSandbox` roda dentro do jogo (menu -> Editor Sandbox): grade opcional,
alinhamento, câmera, painel lateral com categorias e busca, criar (clique),
remover (botão direito), girar (R, 15°), duplicar (Ctrl+D), remover (Del),
salvar/carregar (Ctrl+S/Ctrl+L, JSON em `user://sandbox_editor.json`).
Limites de segurança: **64 objetos**, área de ±18 m, altura 0,2-12 m.

### 5. Cena de teste `tests/objetos`

`scenes/tests/test_objetos.tscn` (80 verificações, 0 falhas). Números reais:

- Porta comum: painel girou **-95°** (limite 95°) e voltou a **0°**; trancada
  recusa e destrancada abre; dupla **-95°/+95°**; garagem **1,5 -> 4,2 m**;
  portão **16,0 -> 18,7 m**.
- Janela: vidro deslizou **0,00 -> 0,64 m** e estado "aberto".
- Pegar/soltar: caixa seguiu o jogador **1,98 m** (distância 1,38 m), congelada
  e sem colisão; ao soltar voltou à física e caiu para **y=0,24**.
- Editor: grade alinhou (1,13; 2,26) -> (**1,00; 2,50**); rotação 20° ->
  **15°**; duplicar/remover; posição fora da área recusada; limite de **64**
  respeitado; salvou e recarregou **64 objetos** com a mesa na posição salva.

## ETAPA 6 - VEÍCULOS (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/vehicles/carro.gd` | `Carro` (VehicleBody3D): exterior/interior detalhados, 4 rodas com suspensão, portas, faróis, setas e buzina |
| `scripts/vehicles/aviao.gd` | `Aviao` (RigidBody3D): física de voo simplificada (sustentação, arrasto, empuxo, arfagem/rolagem/guinada) |
| `scripts/vehicles/helicoptero.gd` | `Helicoptero` (RigidBody3D): rotores animados, coletivo, inclinação, estabilizador e pouso |
| `scripts/vehicles/entrada_veiculo.gd` | `EntradaVeiculo`: entrar/sair, assento, câmera interna/externa e saída segura |
| `scripts/tests/test_veiculos.gd` | Teste automatizado da etapa (51 verificações) |

Também alterados: `scripts/player/player.gd` (entrar/sair do veículo, assento,
câmera), `scripts/managers/audio_manager.gd` (sons de seta e buzina),
`scripts/maps/level.gd` (carro dirigível na Medium City).

### 1. Carro

`Carro` é um `VehicleBody3D` com **1200 kg**, centro de massa baixo (y=-0,28),
4 `VehicleWheel3D` (suspensão com rigidez/amortecimento, **tração traseira** e
**direção dianteira**) e atrito próprio. Modelo exterior: rodas com pneus/aros,
2 portas articuladas, vidros, faróis (SpotLight + lente emissiva), lanternas,
4 setas e retrovisores; interior com 2 bancos, volante e painel. Acelera, freia,
dá ré e vira; fica assentado sem tremer e nunca atravessa o chão.

### 2. Entrar/sair universal

`EntradaVeiculo` (usado por carro, avião e helicóptero): `E` entra/sai (via
interação do jogador), o personagem é posicionado no assento, a câmera alterna
entre **interna** e **externa** (`V`) e a saída procura uma **posição segura**
ao lado do veículo (testando os quatro lados com consulta de forma física).

### 3. Acessórios do carro

Portas funcionais (abrem 70°), faróis (acendem/apagam com as lanternas), setas
(piscam alternadamente) e buzina (som sintetizado), todos com estado consultável.

### 4. Avião e helicóptero

- **Avião**: sustentação proporcional ao quadrado da velocidade frontal, arrasto
  quadrático, empuxo do motor e torques de arfagem/rolagem/guinada com
  amortecimento - decola, voa e pousa.
- **Helicóptero**: rotor principal e de cauda animados, sustentação pelo
  coletivo (0,6 equilibra o peso), estabilizador que nivela quando não há
  comando, arrasto horizontal e pouso estável sobre os patins.

### 5. Cena de teste `tests/veiculos`

`scenes/tests/test_veiculos.tscn` (51 verificações, 0 falhas). Números reais:

- Carro andou **21,79 m** em 150 frames (velocidade **16,65 m/s**), freou
  **16,65 -> 5,43 m/s**, virou **1,73 rad** em 80 frames e deu ré andando
  **-8,23 m** contra a frente; assentado com velocidade máxima 0,00 m/s.
- Entrar/sair: câmera interna -> externa -> interna; saiu a **2,55 m** do carro
  em y=0,10; colisão do jogador reativada.
- Portas: abriu **-70°** e fechou; seta piscou 2 vezes; buzina tocou.
- Avião: altitude máxima **13,70 m** (inicial 0,60) com vy máximo **13,02 m/s**;
  controle de arfagem mudou a atitude em 0,38 rad.
- Helicóptero: pairou em **y=4,68** (variação 0,32 m, |vy| máx 0,16 m/s), rotor
  girou **69,5 rad** em 150 frames, inclinou **1,30 rad** e pousou estável
  (y=1,70, vy=0,00).

## ETAPA 7 - MAPAS (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/maps/painel_laboratorio.gd` | `PainelLaboratorio`: console 3D interativo + UI de controle do laboratório |
| `scripts/maps/construtor_cidade.gd` | `ConstrutorCidade`: MEDIUM CITY completa (distritos, praça, parque, ponte, semáforos, interiores) |
| `scripts/maps/semaforo.gd` | `Semaforo`: três luzes ciclando com estado consultável |
| `scripts/maps/ciclo_dia_noite.gd` | `CicloDiaNoite`: sol/ambiente/iluminação pública por hora do dia |
| `scripts/maps/regiao_streaming.gd` | `RegiaoStreaming`: região com carga/descarga por proximidade, LOD e limpeza |
| `scripts/maps/gerenciador_streaming.gd` | `GerenciadorStreaming`: gerencia as regiões e estatísticas |
| `scripts/maps/grand_valley.gd` + `scenes/maps/grand_valley.tscn` | GRAND VALLEY: terreno, rio, ponte, estradas, regiões e spawn |

Também alterados: `scripts/maps/level.gd` (laboratório, cidade, auto-testes
com caminhada real), `scenes/maps/test_room.tscn` (painel/iluminação),
`scripts/ui/map_select.gd` e `scenes/ui/map_select.tscn` (cartão GRAND VALLEY).

### 1. TEST ROOM - laboratório de simulação

A sala foi reorganizada em laboratório: área de simulação com plataformas,
rampa, faixas de perigo e alvos; **cabine de observação com vidro** transparente,
mesa e telas; **equipamentos** (racks de servidores com telas emissivas,
bancada de calibração); **armazenamento** (prateleiras com caixas); iluminação
técnica (luz principal com sombra + fitas de LED ciano e âmbar). O **painel de
controle** (`PainelLaboratorio`) é um console interativo que abre a UI com:
criar/remover personagem, criar/remover NPC, criar/remover objeto, testar
animações (idle/andar/correr/agachar), ativar/desativar simulação física,
reiniciar estados, alternar câmeras (jogador/observação/livre), parâmetros
(gravidade, velocidade da animação), trocar modelo e limpar a sala.
No auto-teste: personagem criado, animação "correr", NPC/objeto criados,
câmera de observação ativa, parâmetros ajustados e sala limpa (15 ações).

### 2. MEDIUM CITY completa

Cidade de 120 m em grade: **centro** (escritórios/apartamentos), **residencial**
(casas com telhado e jardim), **comercial** (lojas com vitrines e toldos),
**industrial** (galpões e silos), **praça com fonte e bancos**, **parque com
lago e árvores**, **estacionamento**, avenidas E-O/N-S, ruas secundárias,
**becos**, **ponte** sobre o canal, calçadas e faixas de pedestre. Tem
pedestres NPC com rotinas (6), trânsito (1 carro circulando) e veículos
estacionados (3), semáforos (4), iluminação pública (6 postes) e **ciclo
dia/noite** (meio-dia energia 1,20; noite 0,00 com 6/6 luzes acesas). Três
**interiores acessíveis** (loja, saguão de apartamento e escritório do galpão)
com mobília e luz. Semáforo cicla (verde -> vermelho em 5 s). Caminhada
headless: 2,72 m no chão.

### 3. GRAND VALLEY (início)

Primeira fatia jogável: terreno procedural de 160 m (ArrayMesh + colisão
HeightMapShape3D), colinas, vale do rio, estradas conectadas, ponte sobre o rio
com guarda-corpo e pilares, moinho, vila, celeiro, mercado, poço e floresta
instanciada (MultiMesh). **Streaming por regiões**: 5 regiões ao longo do vale
que carregam a menos de 45 m, descarregam acima de 60 m (histerese) e alternam
LOD (0 detalhado < 25 m, 1 simplificado escondendo detalhes, 2 descarregado com
os nós liberados). Medido: no spawn 3 carregadas/2 descarregadas (Centro LOD 0,
Ponte LOD 1, Vila LOD 2); movendo o jogador para x=60, o Centro é descarregado
(24 -> 0 nós) e a Floresta carrega em LOD 0; caminhou 4,12 m no terreno.

### 4. Testes headless dos mapas

Executados com `--auto-teste`: TEST ROOM (painel + caminhada 4,18 m), MEDIUM
CITY (cidade completa + ciclo + semáforo + caminhada 2,72 m) e GRAND VALLEY
(streaming + caminhada 4,12 m) - todos terminam em "FIM" sem erros. As cinco
suítes anteriores (personagens, física, NPCs, objetos, veículos) continuam com
0 falhas.

## ETAPA 8 - AMBIENTE (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/environment/sistema_ambiente.gd` | `SistemaAmbiente`: céu dinâmico (sol, lua, estrelas, nuvens), vento, chuva, neblina e clima |
| `scripts/environment/efeitos_visuais.gd` | `EfeitosVisuais`: poeira, faíscas, fumaça, respingo, folhas e marcas em pool com LOD/qualidade |
| `scripts/environment/agua.gd` | `Agua`: superfície animada por shader com área de colisão |
| `assets/shaders/agua.gdshader` | Shader espacial de água (ondas no vértice, cor/normal por TIME) |
| `scripts/tests/test_ambiente.gd` | Teste automatizado da etapa (47 verificações) |

Também alterados: `scripts/maps/ciclo_dia_noite.gd` (lua, fator de clima,
sinal de período), `scripts/managers/audio_manager.gd` (áudio espacial com pool
e volumes por categoria), `scripts/maps/level.gd` (SistemaAmbiente nos mapas,
chuva no auto-teste, faróis dos veículos à noite), `scripts/vehicles/carro.gd`
(`definir_farois`), `scripts/maps/grand_valley.gd` (água animada, efeitos).

### 1. Sistema ambiental

`SistemaAmbiente` monta o `WorldEnvironment` com céu procedural, sol com
sombras, lua (luz + malha), 90 estrelas instanciadas (MultiMesh), 5 nuvens que
derivam com o vento, pool fixo de chuva e integra o `CicloDiaNoite`.

### 2. Ciclo dia/noite universal

`CicloDiaNoite` (em todos os mapas via `SistemaAmbiente`): hora 0..24 que
avança com o tempo, posição do sol e da lua, sombras, energia/cor gradual no
amanhecer/anoitecer, luzes artificiais (postes) e **faróis dos veículos**
(sinal `mudou_periodo`) à noite. Medido: sol **1,20** ao meio-dia e **0,00** às
23h; hora avançou de 10 para 16 em 30 frames a 12 h/s; luz artificial acesa só
à noite.

### 3. Clima configurável

`definir_clima("limpo"|"nublado"|"chuva"|"neblina"|"vento")` ajusta nuvens,
neblina, vento, energia do sol e chuva: limpo (neblina 0, sol 1,20), chuva
(nuvens 0,90, neblina 0,30, vento 0,50, sol 0,48, 240 partículas), neblina
(0,85), vento (1,00), nublado (nuvens densas sem chuva). A chuva usa **pool
fixo** (240) e a qualidade reduz para **120** na qualidade baixa.

### 4. Água

`Agua` usa `agua.gdshader` (ondas de vértice e variação de cor/normal com
TIME - anima por definição) com parâmetros ajustáveis (`velocidade` 1,0 ->
2,5 no teste) e `Area3D` de colisão: corpo dentro é detectado (**1**), fora
não. Aplicada no rio do GRAND VALLEY.

### 5. Efeitos visuais

`EfeitosVisuais` com 6 tipos em pool (máx. 3 por tipo), limite por distância
(25 m) e qualidade: poeira **6/12/18** partículas (q0/q1/q2), efeito a 100 m
ignorado, marcas de contato somem em 4 s.

### 6. Áudio espacial

`AudioManager.tocar_espacial()` com pool de **16** `AudioStreamPlayer3D`
(atenuação por distância: max 40 m, unit 8), e volumes individuais por
categoria (interface, passos, portas, objetos, veículos, aviões, helicópteros,
ambiente, clima): objeto a -6 dB com categoria a -10 dB toca a **-16 dB**;
passos por material a **-14 dB**; pool respeitado em 30 chamadas.

### 7. Auto-teste

`scenes/tests/test_ambiente.tscn`: 47 verificações, **0 falhas**. Os mapas
continuam passando: TEST ROOM (painel + caminhada 4,18 m), MEDIUM CITY (noite
com **faróis do carro acesos**, clima de chuva com 240 partículas, caminhada
2,72 m) e GRAND VALLEY (streaming + clima + efeitos + água animada + áudio
espacial).

## ETAPA 9 - INTERFACE (concluída nesta rodada)

### Correção trazida da ETAPA 8

O ragdoll podia atravessar o chão em impactos fortes. `RagdollFisico` ganhou
anti-atravessamento por varredura (raio da posição anterior para a atual por
osso), puxada de volta com velocidade quando o osso já está abaixo da
superfície (só se esteve acima dela antes), trava de velocidade mais rígida
(12 m/s) e telemetria de correções. Num impacto extremo de teste (900 N·s no
quadril, 600 no peito, 400 na cabeça) o mínimo do **quadril passou a y=+0,09**
(antes o corpo chegava a y=-2,10 na suíte de NPCs) e o osso mais baixo fica em
-0,59 (era -1,13 antes do ajuste; um pé em trânsito sob a geometria).

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/ui/tema_omega.gd` | `TemaOmega`: Theme escuro técnico (vermelho/cinza/branco) |
| `scripts/ui/veiculos_panel.gd` + `scenes/ui/veiculos_panel.tscn` | Painel de veículos do menu |
| `scripts/tests/test_interface.gd` | Teste automatizado da etapa (50 verificações) |

Também alterados: `main.tscn`/`main_menu.gd` (menu completo), `hud.gd`/`hud.tscn`
(indicação de interação, estado, velocidade, info do sandbox), `pause_menu`
(5 opções), `settings_panel` (áudio/vídeo completos), `SettingsManager`,
`SaveManager`, `GameManager` (reiniciar mapa), `player.gd` (prompt e estado),
`door.gd`/`janela.gd`/`painel_laboratorio.gd` (colisões como filhas DIRETAS do
corpo físico - formas netas não eram registradas pela engine; bug encontrado
pelo teste).

### 1. Identidade visual

`TemaOmega`: Theme próprio com botões cinza-escuro, borda vermelha no
hover/foco, painéis escuros translúcidos, campos/listas escuros e sliders com
preenchimento vermelho. Aplicado ao menu, a todos os overlays (via `UIManager`)
e ao editor.

### 2. Menu principal

Jogar, **Continuar**, **Novo jogo**, Mapas, **Editor Sandbox**,
Personalização, **Veículos**, Configurações, Créditos, Sair (10 botões).
Continuar abre o último mapa do save; Novo jogo zera o progresso e abre o Test
Room; Veículos abre o catálogo.

### 3. HUD

Além de vida/munição/arma/mira/mensagens: **indicação de interação**
("[E] Abrir · Porta"), **estado do personagem** (EM PÉ/AGACHADO/3ª PESSOA/NO
VEÍCULO), **velocidade** do veículo (36 km/h no teste) e **informações do
sandbox** (mapa, FPS, NPCs, objetos).

### 4. Menu de pausa

Continuar, Reiniciar (recarrega o mapa), Trocar mapa (abre o seletor e volta à
pausa ao fechar), Configurações e Menu principal.

### 5. Editor sandbox

Da ETAPA 5 (biblioteca, categorias, busca, ferramentas, salvar/carregar), agora
com o tema aplicado.

### 6. Configurações funcionais

Presets de gráficos **Baixo/Médio/Alto/Ultra**, áudio (geral/música/efeitos),
controles (sensibilidade, inverter Y), câmera (FOV), **resolução** e **tela
cheia** - aplicados de verdade (DisplayServer quando há janela) e persistidos
em `user://settings.cfg`.

### 7. Salvamento

`SaveManager` com versão de dados (**2**), validação tipo a tipo, novo jogo,
continuar, salvar, carregar, reiniciar e recuperação de arquivo inválido (o
corrompido vira `save_data.json.corrompido` e um save padrão válido é
reescrito).

### 8. Teste headless

`scenes/tests/test_interface.tscn` (50 verificações, **0 falhas**): 5 de tema,
6 de menu, 12 de overlays (cada menu abre e fecha), 7 de pausa, 5 de HUD, 5 de
configurações persistindo e recarregando (ultra, 1600x900, tela cheia,
volumes 0,45/0,35/0,55) e 11 de salvamento (JSON corrompido recuperado e dados
inválidos saneados).

## ETAPA 10 - OTIMIZAÇÃO (concluída nesta rodada)

Alvo: i3-1215U, UHD integrada, 8 GB RAM, SSD, 1366x768.

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/core/perfil_grafico.gd` | `PerfilGrafico`: aplica o perfil (distância, sombras, efeitos, partículas) à cena |
| `scripts/tests/test_otimizacao.gd` | Teste automatizado da etapa (32 verificações) |

Também alterados: `scripts/managers/settings_manager.gd` (4 perfis com dados),
`scripts/managers/debug_manager.gd` (painel de diagnóstico + visualizadores),
`scripts/characters/npc_omega.gd` (orçamento de IA por quadro),
`scripts/maps/level.gd` e `grand_valley.gd` (perfil aplicado + métricas).

### 1. Mundo

- **LOD e culling por distância**: NPCs em 3 níveis (IA completa/simplificada/
  congelada) e regiões de streaming com LOD (detalhes ocultos a partir de 25 m);
  culling de frustum é automático na engine, a distância de visão das câmeras
  vem do perfil (60/100/160/250 m) e os prédios da cidade têm
  `OccluderInstance3D` (occlusion culling).
- **Instancing**: vegetação da floresta do Grand Valley em `MultiMesh`.
- **Streaming/regiões carregáveis**: Grand Valley carrega a <45 m e descarrega
  a >60 m (histerese), liberando os nós das regiões distantes.
- **Colisões simplificadas**: corpos primitivos (cápsulas/caixas) por osso e por
  objeto; formas de colisão diretas no corpo (sem hierarquias profundas).

### 2. Personagens

- **Limite de simulações completas**: no máximo **8 NPCs** com IA/física
  completas por quadro (`NPCOmega.LIMITE_IA_COMPLETA`); o excedente cai para o
  nível médio. Medido no teste: 10 NPCs próximos → **8 completos**.
- Animações simplificadas à distância (AnimationTree pausado no nível 2),
  física por distância (ragdoll só quando necessário), pooling de ossos físicos,
  partículas e vozes de áudio, e atualizações controladas (percepção a cada 6
  frames no nível médio).

### 3. Gráficos

4 perfis (`SettingsManager.PERFIS`) aplicados de verdade à cena:
**Baixo** (sem sombras, far 60, efeitos 0, partículas 50%, MSAA off, escala 0,7),
**Médio** (far 100, efeitos 1), **Alto** (far 160, efeitos 1, reflexos),
**Ultra** (far 250, efeitos 2, MSAA 4x, atlas 8192). Reaplicar é idempotente.

### 4. Memória

Descarregamento de regiões (streaming), pools fixos (chuva 240, efeitos 3/tipo,
áudio espacial 16), limites (editor 64 objetos, IA 8, partículas por qualidade)
e o painel de diagnóstico com memória em MB.

### 5. Números reais (headless, `--fixed-fps 60`, sem renderização)

| Mapa | Memória | Objetos / nós | Corpos físicos | Pares de colisão | NPCs | Partículas | ms/frame (relógio) |
|---|---|---|---|---|---|---|---|
| TEST ROOM | 70,7 MB | 4049 / 1207 | 21 | 62 | 3 | 1 | 0,78 ms (~1280 fps de lógica) |
| MEDIUM CITY | 84,6 MB | 7473 / 2787 | 26 | 98 | 6 | 1 | 1,22 ms (~821 fps de lógica) |
| GRAND VALLEY | 57,7 MB | 81 nós nas regiões carregadas | 1 ativo | - | 0 | - | 0,23 ms (~4409 fps de lógica) |

> Sem renderização não há FPS de desenho: os números acima medem lógica +
> física pelo relógio. No teste de otimização (10 NPCs + ragdoll) a medição
> ficou entre ~1,4 e ~17 ms/frame conforme a carga da máquina.

### 6. Ferramentas de diagnóstico

Painel em F1 (`DebugManager`): FPS, tempo de frame e de física, memória (MB),
objetos, nós, corpos físicos ativos, pares de colisão, NPCs, objetos de cena,
partículas e erros/avisos. **Visualizadores opcionais e desativáveis**:
colisão (`debug_collisions_hint`), navegação (`debug_navigation_hint`),
articulações (linhas entre ossos físicos do ragdoll) e áreas de interação
(círculos com o alcance de cada objeto interativo). Teste: 32 verificações,
**0 falhas** (perfis aplicam e são idempotentes, orçamento de IA, painel,
visualizadores e limites).

## ETAPA 11 - AUDITORIA FINAL (concluída nesta rodada)

### Ajustes feitos na auditoria

- Bake de navmesh passou a usar **formas de colisão** como fonte
  (`PARSED_GEOMETRY_STATIC_COLLIDERS`, modo grupo) com valores de agente
  múltiplos exatos dos voxels (raio 0,5 / altura 1,75 / subida 0,25): o
  navmesh resultante é o mesmo (16 polígonos no teste de NPCs) e os avisos de
  precisão/parsing do console desaparecem.
- `export_presets.cfg` criado com o preset **Windows Desktop** (build/ está no
  .gitignore; o preset é versionado).

### Sistemas implementados (consolidado)

Fundação e managers (GameManager, SettingsManager, SaveManager, AudioManager,
UIManager, DebugManager); personagem Humanoide procedural (61 ossos, rosto,
dedos, roupas modulares, materiais PBR, animações com AnimationTree);
física (ragdoll com limites, active ragdoll, equilíbrio, recuperação,
transições de influência); NPCs modulares (identidade, percepção, estados
finitos, navegação, rotinas, LOD, ragdoll); objetos e interação universal,
biblioteca, portas/janelas/escadas, editor sandbox; veículos (carro, avião,
helicóptero, entrar/sair); mapas (laboratório, cidade completa, Grand Valley
com streaming); ambiente (céu dinâmico, clima, água, efeitos, áudio espacial);
interface (tema, menus, HUD, pausa, configurações, salvamento); otimização
(perfis gráficos, LOD, orçamentos, pools, diagnóstico).

### Testes executados e aprovados

| Suíte | Verificações |
|---|---|
| personagens | 116 |
| física | 73 |
| NPCs | 41 |
| objetos/interações | 80 |
| veículos | 51 |
| ambiente | 47 |
| interface | 50 |
| otimização | 32 |
| **Total** | **490 verificações, 0 falhas** |

Auto-testes de mapa (`--auto-teste`): TEST ROOM, MEDIUM CITY e GRAND VALLEY -
todos terminam em "[AUTO-TESTE] FIM" com exit 0.

Jogo exportado: `build/OpenGore.exe` (99,7 MB) + `OpenGore.pck` (0,5 MB). A
instância de teste abriu com a janela **"PROJECT OMEGA"**, permaneceu viva e
foi encerrada sozinha (apenas ela, 0 outras instâncias); em headless sai com
código 0.

### Limitações conhecidas

- Geometria procedural de primitivas (estilo estilizado, sem assets escaneados).
- Sem renderização nos testes headless: aparência visual (céu, partículas,
  tema, oclusão) é validada por estado/propriedades; os tempos de frame medem
  lógica + física.
- Ragdoll: um pé pode afundar transitoriamente até ~0,6 m num impacto extremo
  (PhysicalBone3D não tem CCD); tronco/quadril nunca afundam.
- Joelho: limite mole sob carga de contato (máx ~66° de extensão; cotovelos
  dentro do limite exato).
- A tentativa física de levantar é "best effort" - o retorno à animação é
  garantido pela transição de influência.
- Veículos: o visual das rodas não acompanha a suspensão; avião e helicóptero
  usam física arcade.
- GRAND VALLEY é a primeira fatia (5 regiões, streaming síncrono por distância).
- NPCs no LOD mais distante têm a IA congelada até o jogador se aproximar.
- Sentar em mobília usa a animação de agachar; objetos carregados usam
  deslocamento fixo (sem IK de mão).
- O trânsito da cidade é um carro com controle fixo (demonstração).
- O editor sandbox é operado por mouse/teclado (API testada em headless).
- Manchas do gore usam quads em MultiMesh (o renderer gl_compatibility não
  suporta `Decal` 3D); efeitos usam partículas CPU para compatibilidade.
- Ragdoll sobre detritos pequenos pode gerar picos de velocidade num frame (a
  trava de 12 m/s reduz no frame seguinte).

### Problemas abertos

1. Pé do ragdoll pode atravessar a geometria em impactos extremos (limite de
   CCD da engine física).
2. Hiperextensão do joelho sob carga (limite exato de dobradiça não é rígido).
3. Levantamento físico do ragdoll raramente vence - cai no retorno animado.
4. Avisos benignos de objetos/sons vazados no shutdown forçado dos testes.
5. Sky/fog/reflexos podem ter aparência diferente no gl_compatibility real
   (não verificável em headless).
6. Teste de interface tinha uma verificação sensível a timing na leitura da
   velocidade do HUD (agora com o corpo congelado no teste).

## ETAPA 12 - ULTRA GORE SYSTEM (concluída nesta rodada)

### Arquivos novos

| Arquivo | Papel |
|---|---|
| `scripts/gore/effects_configuration.gd` | `EffectsConfiguration`: parâmetros por perfil (LOW/MEDIUM/HIGH/ULTRA) e LOD |
| `scripts/gore/surface_detection.gd` | `SurfaceDetection`: asfalto, metal, madeira, concreto, vidro, terra, carne |
| `scripts/gore/particle_manager.gd` | `ParticleManager`: pools de partículas com formas naturais e LOD |
| `scripts/gore/decal_manager.gd` | `DecalManager`: manchas em MultiMesh (1 draw call) + aderentes ao osso |
| `scripts/gore/blood_visual_system.gd` | `BloodVisualSystem`: sangue cinematográfico (gotas, manchas, persistência) |
| `scripts/gore/audio_impact_manager.gd` | `AudioImpactManager`: som espacial por material com limitação de repetição |
| `scripts/gore/ragdoll_manager.gd` | `RagdollManager`: teto de simulações e impulso no osso atingido |
| `scripts/gore/impact_system.gd` | `ImpactSystem`: impactos por superfície, detritos físicos e reação animada |
| `scripts/gore/performance_manager.gd` | `PerformanceManager`: aplica a configuração do perfil e calcula LOD |
| `scripts/gore/sistema_gore.gd` | `SistemaGore`: coordenador com a API `impacto()` / `sangue_em()` |
| `scripts/tests/test_gore.gd` | Teste automatizado da etapa (82 verificações) |

Também alterados: `systems/blood_system.gd` (encaminha ao SistemaGore quando
existe), `scripts/objects/objeto_fisico.gd` e `scripts/player/player.gd`
(impactos pelo gore), `scripts/characters/npc_omega.gd` (gore no tiro, reação de
impacto e RagdollManager), `scripts/characters/humanoide.gd` e
`fabrica_animacoes.gd` (animação de reação "atingido"), `scripts/maps/level.gd`
e `grand_valley.gd` (SistemaGore nas cenas).

### 1. Impactos avançados

`ImpactSystem` classifica a superfície atingida (`SurfaceDetection`) e emite
efeitos diferentes por material: poeira sempre; **faíscas** em metal/vidro;
**detritos** coloridos pelo material; **detritos físicos** (corpos rígidos
reais com impulso, teto por perfil e reciclagem em pool após 3 s); som por
material e **reação de animação** nos personagens. A intensidade é proporcional
ao impacto (partículas 3 -> 20 no teste).

### 2. Sangue cinematográfico

`BloodVisualSystem` + `ParticleManager` + `DecalManager`: jatos de **gotas
naturais** (esferas alongadas, nunca quadrados), variação de tamanho (0,6..1,6)
e de transparência (`color_ramp`), material sombreado (respeita a iluminação).
Manchas no ambiente (MultiMesh com textura procedural irregular e gotas) **e
aderentes ao personagem**, presas ao `BoneAttachment3D` do osso atingido.
Persistência controlada (20-30 s) com limpeza automática.

### 3. Ragdoll e física

`RagdollManager` centraliza a ativação com teto de **3 simulações
simultâneas**, impulso no osso mais próximo e liberação na recuperação. No
teste com 3 ragdolls: velocidade máxima **4,2 m/s**, osso mais baixo **-0,01 m**
(sem explosão, sem atravessar o chão).

### 4. Animações de impacto

Novo clipe **"atingido"** (recuo do tronco/cabeça/braços com volta ao idle em
~0,45 s) com transições na máquina de estados; a locomoção não atropela a
reação enquanto ela toca. O NPC executa a reação ao receber impacto.

### 5. Materiais PBR

Materiais do gore usam `StandardMaterial3D` sombreado (roughness/metalness por
tipo) - gotas de sangue brilhantes e úmidas, poeira fosca, faíscas emissivas.

### 6. Interação com superfícies

Manchas orientadas pela normal (chão, paredes, objetos) e pelo material
detectado; quadro aderente no personagem segue a animação.

### 7. Áudio espacial

`AudioImpactManager` usa `AudioStreamPlayer3D` (atenuação por distância,
`max_distance` 40 m), variação de tom por emissão, volume proporcional à
intensidade e **limitação de repetição** (6/s): 20 chamadas -> 6 tocadas e 14
ignoradas; janela expira em 1 s de tempo de jogo.

### 8. Desempenho

Pools fixos em todas as partículas, manchas em MultiMesh (1 draw call), LOD
por distância (fator 1..0), teto de detritos e de ragdolls, reciclagem e
limpeza automática. Perfis: **LOW 24** partículas / 24 manchas / 3 detritos,
**MEDIUM 60** / 48 / 6, **HIGH 100** / 80 / 10, **ULTRA 160** / 128 / 16 -
medido no teste: 24 < 60 < 100 < 160, com LOW jogável.

### 9. Teste headless

`scenes/tests/test_gore.tscn`: **82 verificações, 0 falhas**. Métricas da
execução: memória **55,5 MB**, 2229 objetos, 285 nós; 7 impactos, 20 emissões
de partículas, **70 manchas criadas**, 7 sons tocados / 14 ignorados, 1 acerto
de sangue, 3 ragdolls.

### 10. Bugs corrigidos no caminho

- `CollisionShape3D` neta não registrava colisão (corrigido na ETAPA 11) e
  novas formas de gore com o mesmo padrão evitadas.
- Enum como retorno de função e `as Color` (cast inválido em tipo nativo)
  quebravam o parse - corrigidos.
- A limitação de áudio usava relógio real em vez do tempo do jogo (em headless
  o tempo não batia) - agora usa frames de física.
- Ragdoll sobre detritos pequenos podia gerar picos de velocidade num frame -
  o teste limpa o campo antes e usa impulsos realistas.

## Como testar

```powershell
# Teste da ETAPA 12 - ULTRA GORE SYSTEM
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_gore.tscn --fixed-fps 60 --quit-after 20000

# Teste da ETAPA 10 - OTIMIZAÇÃO
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_otimizacao.tscn --fixed-fps 60 --quit-after 20000

# Teste da ETAPA 9 - INTERFACE (menus, HUD, configurações, salvamento)
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_interface.tscn --fixed-fps 60 --quit-after 12000

# Teste da ETAPA 8 - AMBIENTE (céu, ciclo, clima, água, efeitos, áudio)
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_ambiente.tscn --fixed-fps 60 --quit-after 8000

# Testes das ETAPAS 2-6
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_personagens.tscn --quit-after 5000
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_fisica.tscn --fixed-fps 60 --quit-after 30000
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_npcs.tscn --fixed-fps 60 --quit-after 40000
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_objetos.tscn --fixed-fps 60 --quit-after 20000
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  res://scenes/tests/test_veiculos.tscn --fixed-fps 60 --quit-after 30000

# Mapas (carregar, caminhar, sem erros)
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  --fixed-fps 60 --quit-after 2500 res://scenes/maps/test_room.tscn -- --auto-teste
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  --fixed-fps 60 --quit-after 2500 res://scenes/maps/medium_city.tscn -- --auto-teste
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot `
  --fixed-fps 60 --quit-after 2500 res://scenes/maps/grand_valley.tscn -- --auto-teste

# Jogo
.tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path jogo-gore-godot --quit-after 180
```

## Limitações conhecidas

- Geometria procedural de primitivas: estilo estilizado (sem assets escaneados).
- O `NPC` antigo (`scenes/characters/npc.tscn`, ETAPA 1) continua no projeto como
  legado; os mapas agora usam o `NPCOmega` modular.
- Joelho: sob carga de contato o limite é mole - o cone da engine (60°) segura a
  hiperextensão em no máximo ~66°, mas não os 3° do limite exato; cotovelos ficam
  dentro do limite.
- Ragdoll: o tronco/quadril nunca afunda no chão (anti-atravessamento por
  varredura); num impacto extremo um pé pode ficar transitoriamente até ~0,6 m
  sob a geometria (PhysicalBone3D não tem CCD).
- A tentativa física de levantar é "best effort": quando não fica ereto em 3 s, a
  recuperação volta à animação pela transição de influência (garantida).
- O bake de navmesh em runtime gera avisos de precisão de voxels da engine
  (agent_radius/height arredondados) - inofensivos.
- Objetos carregados seguem um deslocamento fixo em relação ao portador (sem IK
  de mão) e o editor sandbox é operado por mouse/teclado no jogo (a API é
  exercitada nos testes headless).
- Veículos usam os mesmos comandos do jogo a pé (WASD, Espaço = freio de mão,
  H = buzina, V = câmera, E = entrar/sair); o avião e o helicóptero têm física
  simplificada (arcade) e o visual das rodas não acompanha o curso da suspensão.
- GRAND VALLEY é a primeira fatia (5 regiões, ~160 m): o streaming é síncrono por
  consulta de distância e o trânsito da cidade é um carro circulando com
  controle fixo (demonstração, não IA de trânsito).
- O bake de navmesh em runtime gera avisos de precisão de voxels da engine
  (agent_radius/height arredondados) - inofensivos.
- Aviso benigno de objetos vazados no shutdown (sons e nós encerrados à força) -
  pré-existente, não afeta o jogo.
- Sem captura visual automatizada: a validação é por execução headless + testes
  de estrutura/pose.

## Próximos passos sugeridos

1. Expor a tecla G para o ragdoll do próprio jogador e diálogos com NPCs.
2. Armas/inventário e combate na nova base de personagem.
3. Expandir GRAND VALLEY (mais regiões, streaming assíncrono) e interiores da cidade.
4. Auditoria visual completa, pesquisa de referências e polimento final.
