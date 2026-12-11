# Bomb Esponja

Duelo local para duas pessoas em Godot 4.7.2. Protótipo 0.2, com arte provisória desenhada em GDScript. Cada rodada dura até 150 segundos. Explosões simultâneas podem causar empate. O placar dura até fechar o jogo.

## Jogar

No Windows, extraia a pasta e abra BombEsponja.exe junto de BombEsponja.pck. No editor Godot, importe project.godot e pressione F5. Inicie com Enter ou Start.

| Ação | Bob | Patrick | Controle |
| --- | --- | --- | --- |
| Andar | WASD | Setas | Direcional ou analógico esquerdo |
| Bomba | Espaço | Enter | A |
| Arremessar com luva | E | Shift | X |

O primeiro controle conectado comanda Bob e o segundo comanda Patrick. Se um controle desconectar, o jogo pausa e o outro mantém seu personagem. O teclado também funciona. Esc ou Start pausa, R pula a rodada, F11 alterna tela cheia.

Pegue o hambúrguer para correr e a luva vermelha para lançar uma bomba da sua casa ou da frente até três casas adiante. Com a bota, caminhe contra uma bomba para chutá-la. Bomba extra aumenta a capacidade e fogo aumenta o alcance. Os itens coletados acendem no painel e mostram uma mensagem. O arco branco em volta da bomba fica vermelho quando faltam menos de 0,7 segundo. Os poderes reiniciam a cada rodada.

## Desenvolvimento

O mapa tem 13 × 11 casas com caixas espelhadas. Os desenhos são provisórios, sem sprites externos. O arremesso reserva o destino marcado em vermelho e mantém o tempo restante do pavio. Se o tempo for curto, a distância diminui ou a bomba fica no chão. Sem bots ou modo online.

- Importar com `godot --headless --import`
- Testar com `godot --headless --script tests/check.gd`
- Com os modelos de exportação instalados, crie a pasta Windows ao lado da pasta do projeto e rode `godot --headless --export-release Windows`.

O jogo usa [Godot](https://godotengine.org/license/) e seus [componentes de terceiros](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt). Projeto de fã sem vínculo oficial com os titulares dos personagens. Código próprio, sem ROM ou código do jogo de referência.
