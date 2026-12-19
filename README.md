# OPEN GORE

Sandbox 3D de gore com física, feito para PC (teclado + mouse) em HTML, CSS e JavaScript com Three.js local. Sem dependências externas além do `lib/three.min.js` (r149) - funciona offline depois de baixado.

## Como abrir

- **Aplicativo nativo:** `dist\OpenGore.exe` (janela própria, sem barra de navegador; F11 alterna tela cheia).
- **No navegador:** abra `index.html` no Edge/Chrome.

Para o mouse look, clique na tela para travar o cursor.

## Build do aplicativo (Windows)

```powershell
.\build_gore.ps1
```

O script gera o ícone (`desktop\icon.ico`), limpa `build/` e `dist/` e roda o PyInstaller com `--onefile --windowed --name OpenGore`, embutindo `index.html`, `style.css`, `game.js` e `lib\three.min.js`. O launcher é `desktop\launcher.py` (pywebview/WebView2). Resultado: `dist\OpenGore.exe`.

## Controles

| Tecla | Ação |
| --- | --- |
| WASD | andar (Shift corre) |
| Mouse | olhar |
| Clique esquerdo | atacar / atirar |
| 1-9 | trocar de arma (1ª faixa do arsenal) |
| Scroll | percorrer todas as armas |
| R | recarregar |
| V | alternar 1ª / 3ª pessoa |
| M | entrar / sair do modo cirurgia |
| T / G | spawnar alvo normal / zumbi |
| F | reiniciar arena |
| N | mudo |
| Esc | pausar / voltar ao menu |
| H | ajuda da cirurgia |

Na cirurgia: **1-5** selecionam ferramenta (bisturi, pinça, agulha, serra óssea, afastador) e **clique** usa. Para costurar, mantenha o clique com a mira dentro da ferida.

## Mapas

- **Room** - sala fechada de concreto cru, escura, com uma única luz de teto, cone de luz, névoa densa e granulação; 3 alvos.
- **Cidade** - cidade média/grande com ruas, calçadas, prédios, becos, carros e postes; 9 alvos espalhados.
- **Armazém** - galpão industrial com caixas, prateleiras e barris.
- **Beco Urbano** - beco de tijolos, dutos, lixo e grafite.
- **Deserto Abandonado** - areia, rochas, cactos e um barraco.
- **Laboratório** - câmara de testes branca e estéril.

Cada mapa tem iluminação, chão, paredes e objetos próprios, e já vem com alvos posicionados.

## Arsenal

**Fogo:** pistola, revólver, escopeta, escopeta serrada, Uzi/SMG, rifle de assalto, sniper, besta, lança-chamas, lança-granadas.

**Melee:** faca, adaga, machete, katana, espada longa, cutelo, taco, bastão, cano, pé de cabra, martelo, marreta, machado, foice, lança, motosserra, serra, picareta.

Cada arma tem viewmodel low-poly próprio, som sintetizado e comportamento de dano/corte distinto.

## Gore e física

- Sangue em partículas 3D (pool fixo) com gravidade, jatos na direção oposta ao golpe, névoa e pingos.
- Manchas persistentes em piso e paredes desenhadas em canvas (textura única por superfície), com poças viscosas que crescem.
- Corpos em pedaços com física própria (gravidade, quique, atrito, paredes), órgãos, ossos e dentes.
- Corte por plano na geometria: o pedaço removido voa e a seção exposta ganha tampa de carne/osso/cérebro.
- Ferimento deforma a malha no ponto exato, com sangramento contínuo de tocos e feridas.
- Dummies com reação de dor, medo, fuga, queda, ragdoll simples e levantar (zumbis).
- Zumbis verdes andam até o jogador e só caem de vez com a cabeça destruída.
- Alvos normais podem ser homem ou mulher (proporções, silhueta, cabelo e altura variados), civis ou soldados táticos com capacete e colete.

## HUD

Silhueta do corpo no canto inferior esquerdo com as regiões feridas acendendo em vermelho, volume de sangue ("5,0 L / 5,0 L"), contadores, arma e munição no canto inferior direito e FPS no topo.

## Modo cirurgia

Mesa de cirurgia com paciente, cavidade que abre, órgãos anatômicos low-poly (coração com aorta e ventrículos, pulmões com brônquios, intestinos em tubo enrolado, fígado lobado, rins, gordura), costelas, crânio e fêmur. Os órgãos têm textura procedural, brilho úmido e animação (coração pulsando, pulmões inflando, intestinos com movimentos leves). Sinais vitais (BPM, pressão, O₂, sangue) caem com ferimentos e se recuperam costurando/transplantando.

## Som

Tudo procedural via WebAudio: camadas de tiro por arma, impactos por material, gritos com formantes (normal / zumbi / estertor), passos, ambiente por mapa, pad do menu, compressor no master e botão de mudo (persistido).

## Parâmetros de debug (URL)

`?map=cidade&auto=1` inicia direto; `&lowfx=1` desliga sombras; `&nothumbs=1` não gera miniaturas; `&surgery=1&open=1&suture=0.5` entra no modo cirurgia com a cavidade aberta e a sutura no progresso indicado; `&chop=1` faz cortes parciais de demonstração; `&ragdoll=1` derruba um alvo; `&third=1` inicia em 3ª pessoa.

## Estrutura

```
index.html
style.css
game.js
lib/three.min.js
```

Three.js r149 (build UMD clássica) para funcionar via `file://` sem servidor e offline.

## Capturas (geradas na validação headless)

- `shot-menu.png` - menu principal
- `shot-weapons.png` - menu de armas
- `shot-room.png` - mapa Room em jogo (versão clara original)
- `shot-room-dark.png` - Room escuro com HUD de silhueta, soldado e corpos no chão
- `shot-city.png` - mapa Cidade
- `shot-surgery.png` - modo cirurgia com órgãos expostos e sutura
- `shot-chop.png` - boneco com cortes parciais
- `shot-third-ragdoll.png` - câmera em 3ª pessoa
- `shot-zombie.png` - dummy zumbi
- `shot-chainsaw.png` - motosserra ativa
- `shot-room-final.png` - Room na versão final clara

## Limitações conhecidas (honestas)

- O "ragdoll" dos NPCs é uma versão simplificada (mola de cambaleio, queda, membros moles e levantar) - não é um ragdoll Verlet completo com todos os limites anatômicos.
- O jogador em 3ª pessoa é um boneco simples com arma na mão; o ragdoll do jogador é reduzido a um atordoamento com recuperação.
- Os objetos do cenário não colidem com membros/partículas (colisão só com chão, paredes e AABBs de prédios para jogador/NPCs).
- A cirurgia é funcional e estilizada: ferramentas, órgãos, ossos, sutura e sinais vitais, com interações essenciais.

