[English](README.md) · Português (Brasil)

<p align="center"><img src="docs/img/mcsplitkit-logo.svg" alt="Logo do MC SplitKit" width="128"></p>

# MC SplitKit

Jogue Minecraft Java Edition com 2 jogadores no mesmo PC com Windows: tela dividida em um monitor ou um jogo por monitor. O kit usa o [Fabric](https://fabricmc.net/) e o [Controlify](https://modrinth.com/mod/controlify) para os controles, e um painel pequeno para configurar tudo.

![Painel do MC SplitKit, aba Jogadores](docs/img/splitkit-players.png)

## Índice

- [Recursos](#recursos)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Como usar](#como-usar)
- [O painel](#o-painel)
- [Jogar juntos no mesmo mundo](#jogar-juntos-no-mesmo-mundo)
- [Atualizações](#atualizações)
- [Solução de problemas](#solução-de-problemas)

## Recursos

- Abre duas instâncias offline do Minecraft ao mesmo tempo, cada uma com perfil, skin e controle próprios.
- Três modos de tela: **Vertical**, **Horizontal** e **Um jogo por monitor**.
- Tela cheia sem bordas por cima da barra de tarefas, liberada com `Alt+Tab`.
- Mouse travado na janela de quem usa o teclado, para os menus não roubarem o foco do outro jogador.
- Limite de FPS por jogador, pela taxa de atualização de cada monitor.
- Perfis offline com pastas `saves` separadas.
- Instalação de shader com um clique ([BSL](https://modrinth.com/shader/bsl-shaders) ou [MakeUp - Ultra Fast](https://modrinth.com/shader/makeup-ultra-fast-shaders)), com Iris e Sodium.
- Move todos os saves para outro disco, confere cada arquivo e guarda a pasta antiga até você apagar.
- Procura novas versões no GitHub e se atualiza sozinho.
- O painel fica na bandeja do sistema. `F8` mostra ou oculta.

## Requisitos

- Windows 10 ou 11.
- Minecraft Java Edition com [Fabric](https://fabricmc.net/use/installer/) (`Fabric 26.3` por padrão). Funciona com o launcher oficial e com o TLauncher.
- Um ou dois controles compatíveis com o [Controlify](https://modrinth.com/mod/controlify). O Jogador 1 pode usar teclado e mouse.

## Instalação

1. Baixe o zip mais recente em [Releases](https://github.com/murilomattioli/mc-splitkit/releases/latest) e [extraia](https://support.microsoft.com/pt-br/windows/compactar-e-descompactar-arquivos-8d28fa72-f2f9-712f-67df-f80cf89fd4e5). Ou clone o repositório:

   ```powershell
   git clone https://github.com/murilomattioli/mc-splitkit.git
   ```

2. Rode o `Instalar.cmd`. Ele:
   - instala [Fabric API](https://modrinth.com/mod/fabric-api), [YetAnotherConfigLib](https://modrinth.com/mod/yacl) e [Controlify](https://modrinth.com/mod/controlify) na pasta `mods`;
   - impede que o jogo pause ou reduza o FPS quando a janela perde o foco;
   - cria o atalho **MC Splitscreen** na Área de Trabalho e no Menu Iniciar.
3. Abra o Minecraft com o Fabric uma vez, com os controles ligados, para o Controlify reconhecê-los.

## Como usar

1. Abra o atalho **MC Splitscreen** (ou o `Jogar Splitscreen.cmd`).
2. Em **Jogadores**, escolha o perfil e o controle de cada jogador.
3. Em **Jogo e Tela**, escolha a versão, o modo de tela e os monitores.
4. Clique em **Iniciar 2 jogadores**.
5. Aperte `F8` a qualquer momento para mostrar ou ocultar o painel.

## O painel

### Jogadores

Cada jogador tem perfil, controle e prévia da skin. **Teclado** dá o teclado e o mouse para aquele jogador. **Abrir** abre só aquele jogador, sem fechar o outro.

![Aba Jogadores](docs/img/splitkit-players.png)

### Perfis

Perfis offline, cada um com a própria pasta `saves`. Adicione um perfil com o botão **+**. **Remover** tira o perfil da lista e mantém os saves.

![Aba Perfis](docs/img/splitkit-profiles.png)

### Jogo e Tela

| Opção | O que faz |
| --- | --- |
| **Versão** | Versão do Fabric que vai abrir. |
| **Modo de tela** | Vertical, Horizontal ou Um jogo por monitor. |
| **Monitor J1 / J2** | Monitor de cada jogador. |
| **FPS** | Limite de FPS, pela taxa de atualização do monitor. |
| **Tela cheia sem bordas** | Tela cheia sem bordas. |
| **Travar mouse** | Mantém o mouse dentro da janela do Jogador 1. |
| **Controles** | Procura controles e monitores de novo. |
| **Janelas** | Coloca as janelas do jogo lado a lado de novo. |
| **Atualização** | Procura uma versão nova. |

![Aba Jogo e Tela](docs/img/splitkit-game-screen.png)

### Saves

Move os saves de todos os perfis para outro disco. Escolha as pastas à esquerda e o destino à direita. Antes de começar, o painel confere o disco, o espaço livre e se o Minecraft está fechado. As pastas antigas ficam em **Cópias antigas** até você apagar.

![Aba Saves](docs/img/splitkit-saves.png)

### Barra de baixo

| Botão | O que faz |
| --- | --- |
| Pasta | Abre a pasta do Minecraft. |
| Sol | Instala ou desliga shaders. |
| Disquete | Salva as configurações. |
| **Iniciar 2 jogadores** | Abre os dois jogadores do zero. |

## Jogar juntos no mesmo mundo

1. No Jogador 1, abra o mundo e digite `/publish` no chat (ou **Esc → Abrir para LAN**). O chat mostra a porta.
2. No Jogador 2, abra **Multijogador → Conexão direta** e digite:

   ```text
   localhost:<porta>
   ```

Não precisa de VPN nem de programa de LAN virtual.

## Atualizações

Quando existe uma versão nova, aparece o botão **Atualizar** no topo do painel. Você também pode clicar em **Atualização** em **Jogo e Tela**. Seus perfis e configurações continuam iguais.

## Solução de problemas

<details>
<summary>O controle não aparece na lista</summary>

1. Ligue o controle antes de abrir o jogo.
2. Abra o Minecraft com o Fabric uma vez, para o Controlify salvar o controle.
3. Em **Jogo e Tela**, clique em **Controles**.

</details>

<details>
<summary>Mexer no controle move o mouse ou rouba o foco</summary>

Feche a Steam ou desligue o layout de área de trabalho do Steam Input. A Steam transforma o controle em mouse e teclado no Windows.

</details>

<details>
<summary>O Jogador 2 não encontra o mundo na LAN</summary>

No Jogador 1, digite `/publish` no chat para ver a porta. No Jogador 2, use **Multijogador → Conexão direta** com `localhost:<porta>`.

</details>

<details>
<summary>O Windows bloqueia os scripts do PowerShell</summary>

Use os arquivos `.cmd` (`Instalar.cmd`, `Abrir painel.cmd`, `Jogar Splitscreen.cmd`). Eles rodam o PowerShell com `-ExecutionPolicy Bypass`.

Se você baixou o zip, clique nele com o botão direito, abra **Propriedades**, marque **Desbloquear** e extraia de novo.

</details>

<details>
<summary>A mudança dos saves parou no meio</summary>

Nada muda até todos os arquivos serem copiados e conferidos. Seus mundos continuam no lugar antigo. Veja o motivo na aba **Saves** e tente de novo.

</details>
