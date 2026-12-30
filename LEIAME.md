# Batalha Naval (Delphi)

Porte para Delphi 12 (VCL, Win32) do `BatalhaNaval.html` do site giovanipm.github.io.

## Como compilar

Abra `BatalhaNaval.dproj` no Delphi e pressione F9. Não há componentes de terceiros: o desenho usa GDI+
(que vem no Delphi) e o som usa `waveOut`. A Community Edition não compila pela linha de comando (`dcc32`).

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `uEngine.pas` | regras, frota, gerador de números e os três níveis do computador |
| `uGame.pas` | opções, estado da partida, agendador e preferências |
| `uMain.pas` | janela principal, turnos e posicionamento |
| `uBoard.pas`, `uBoardDraw.inc` | mar, navios, efeitos e naufrágios |
| `uDraw.pas`, `uControls.pas` | atalhos GDI+, temas e botões |
| `uDialogs.pas` | nova partida, regras e fim de jogo |
| `uSound.pas` | sons sintetizados |
| `uTexts.pas` | textos em pt, en, it e es (gerado a partir do HTML) |
| `Testes\` | comparação do motor com o JavaScript e teste das telas |

As preferências e o placar ficam em `%APPDATA%\BatalhaNaval\config.ini`.

## Diferenças em relação ao HTML

- Janela de tamanho mínimo 860 x 660, sempre com os tabuleiros lado a lado (não há layout de celular).
- Sem anúncios para leitor de tela (a região `aria-live` do original).
- O fogo é desenhado com transparência comum, sem a soma de luz (`lighter`) do canvas.
- O ruído e o estalo do casco são aproximações do WebAudio.
- A lista de frotas é desenhada junto do tabuleiro, e o diário não numera com marcadores HTML.

## Testes

`Testes\TesteMotor.dpr` grava 1.440 partidas do computador; `node Testes\motor.js <BatalhaNaval.html>`
repete os mesmos cenários no motor original e compara jogada a jogada.

`Testes\TesteTela.dpr` envia cliques e teclas à janela, joga uma partida e salva imagens em `Testes\telas`.
Ele grava opções e placar no `config.ini` do usuário.
