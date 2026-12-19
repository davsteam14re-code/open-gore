# ADVANCED PHYSICS SANDBOX

Sandbox 3D de física, ragdoll, gore e experimentação corporal para PC, feito em **Godot 4.8**.
Todos os modelos, texturas, materiais, animações e sons são **gerados por código** - nenhum asset externo.

![Menu principal](assets/icons/shot_menu.png)

## Como abrir

1. Godot 4.8 (build padrão ou .NET): abra `project.godot`.
2. **Renderer:** o projeto usa **Compatibility (OpenGL)** porque a GPU Intel UHD do alvo crasha com Forward+ no editor.
   Se o editor ainda crashar, abra com:
   ```
   godot --path . --rendering-method gl_compatibility --rendering-driver opengl3
   ```
3. Execute a cena principal (`scenes/menus/main_menu.tscn`) ou pressione F5.

## Controles

| Ação | Tecla |
|---|---|
| Mover | W A S D |
| Correr | Shift |
| Pular | Espaço |
| Interagir / pegar objeto | E |
| Atirar / golpear / arremessar | Botão esquerdo |
| Mirar | Botão direito |
| Recarregar | R |
| Desequilibrar / levantar (ragdoll) | G |
| Câmera 1ª/3ª pessoa | V |
| Câmera livre | C |
| Lanterna | F |
| Inventário | Tab |
| Pausa | Esc |
| Trocar arma | Scroll / 1-8 |
| Avançar 2h (Medium City) | T |

## Mapas

- **TEST ROOM** (`scenes/environments/test_room.tscn`): laboratório industrial com zonas de simulação, observação, armazenamento, personagens, teste de colisão, equipamentos e personalização. Portas funcionais, interruptores de luz, objetos físicos e **painel de controle funcional** (criar/remover personagens, animações, expressões, ragdoll, câmera, gravidade, spawn de objetos, estatísticas).
- **MEDIUM CITY** (`scenes/environments/medium_city.tscn`): cidade média explorável com avenida principal, rua transversal, anel viário, quarteirões residencial/comercial/industrial, praça, estacionamento, prédios com interiores acessíveis e portas funcionais, calçadas, faixas de pedestre, semáforos, postes, árvores, carros e **ciclo dia/noite** (T avança 2 horas).

## Personagem e NPCs

- Esqueleto humanoide com 60+ ossos: tronco, mãos com dedos individuais, rosto com ossos de olhos, pálpebras, sobrancelhas, mandíbula e lábios.
- Expressões: neutro, medo, dor, raiva, surpresa + piscar e olhar procedural.
- Animações geradas: idle, andar, correr, hit, sentar, ajoelhar, deitar, agachar, pular.
- **Roupas modulares** por categoria (cabeça, parte superior, inferior, mãos, pés, acessórios) com cores independentes, favoritos e persistência em `user://outfits.cfg`.
- **Ragdoll** com `PhysicalBoneSimulator3D` + `PhysicalBone3D`, e **controlador de equilíbrio híbrido**: desequilíbrio → influência física gradual → ragdoll → recuperação → animação.
- **NPCs** com estados independentes (idle, walk, run, sit, kneel, lie, ragdoll, recover), comportamento reativo e otimização por distância.

## Arsenal

6 armas iniciais com modelos próprios: pistola V-9, escopeta Breacher 12, SMG Vector, facão M-7, pé de cabra e bastão. Munição, recarga, recuo, flash, trilha, cápsulas ejetadas, melee com swing e impactos. Inventário com categorias, ícones, descrição, stats e equipar.

## Arquitetura

```
autoload/            GameState, AudioManager, GoreManager, Settings
scenes/
  characters/        player.tscn
  environments/      test_room.tscn, medium_city.tscn
  interfaces/        hud.tscn
  menus/             main_menu.tscn
scripts/
  characters/        humanoid, player, npc, expression, balance, outfit, clothing
  animations/        animation_factory (clipes procedurais)
  physics/           door, light_switch, prop, control_panel
  ragdoll/           ragdoll_controller
  inventory/         inventory, item_database
  weapons/           weapon_factory, weapon_manager
  interactions/      interactable, interactor
  cameras/           camera_controller
  audio/             sfx_synth (sons procedurais)
  ui/                main_menu, character_screen, hud, inventory_panel, pause_menu, control_panel_ui, crosshair
  environments/      test_room, medium_city, city_interiors, day_night_cycle
  core/              material_library, mesh_kit, ui_factory, loc
systems/             pastas reservadas para subsistemas (physics, effects, inventory, settings)
assets/              models, textures, materials, animations, audio, icons - gerados por código
```

## Configurações

Todas persistem em `user://settings.cfg`: qualidade gráfica, resolução, tela cheia, limite de FPS, volume geral/música/efeitos, sensibilidade, inverter Y, qualidade de sombras, distância de renderização e idioma (PT-BR / EN).
Perfis gráficos Baixo/Médio/Alto/Ultra alteram MSAA, atlas de sombras, TAA (quando suportado), partículas e duração de decais.

## Otimização (Intel UHD / 8 GB)

- Occlusion culling com `BoxOccluder3D` nos prédios + LOD por `visibility_range`.
- `MultiMeshInstance3D` para árvores e marcações de rua.
- Culling de luzes e detalhes por distância; `freeze` de props distantes.
- Sombras direcionais apenas no sol; luzes internas sem sombra.
- Limites de NPCs, partículas e decais por perfil.

## Exportar

```
godot --headless --path . --export-release "Windows Desktop" build/OpenGore.exe
```
O preset usa PCK embutido. O EXE de teste é `build/OpenGore.exe`.

## Addon MCP (editor)

`addons/godot_mcp` (Godot-MCP 0.46.0) está instalado e habilitado. Ele exige a **build .NET do Godot 4.8** e o **.NET 10 SDK**; a solução C# está em `AdvancedPhysicsSandbox.csproj` e compila no SDK 10. A configuração do cliente MCP (ex.: `opencode.json`) é pendente e deve ser feita no ambiente do agente.

## Limitações conhecidas

- Geometria procedural baseada em primitivas: estilo estilizado, não fotorrealista.
- Sem assets escaneados/PBR de alta resolução (nenhum asset externo foi usado).
- Alguns subsistemas do documento final (fisiologia por órgãos, raio-X, waves, editor de mapa, IA de feridos) não foram implementados nesta rodada.
- O ragdoll é estável em testes (sem explosão), mas a recuperação é uma transição de influência, não um get-up com IK.
- Aviso benigno de 2 objetos no shutdown do Godot; não afeta o jogo.
