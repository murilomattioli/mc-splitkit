[English](README.md) · Português (Brasil)

# MC SplitKit

Launcher e HUD para Windows para jogar Minecraft Java Edition em tela dividida ou com um jogo em cada monitor usando [Fabric](https://fabricmc.net/) e [Controlify](https://modrinth.com/mod/controlify).

## Índice

- [Recursos](#recursos)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Como usar](#como-usar)
- [Solução de problemas](#solução-de-problemas)

## Recursos

- Inicia duas instâncias offline do Minecraft ao mesmo tempo, cada uma com seu perfil de controle.
- Suporta os modos **Vertical (lado a lado)**, **Horizontal (em cima / embaixo)** e **Um jogo por monitor**.
- Modo tela cheia sem bordas opcional por cima da barra de tarefas e do dock, liberando automaticamente no `Alt+Tab`.
- Trava opcional do mouse na janela do jogador de teclado para evitar que o cursor passe para a outra janela em menus (`F8` ou `Alt+Tab` libera).
- HUD em segundo plano na bandeja do sistema (atalho `F8`) para gerenciar perfis offline com pastas `saves` separadas, versão do jogo, controles e monitores.

## Requisitos

- Windows 10 ou 11 com PowerShell.
- Minecraft Java Edition com [Fabric](https://fabricmc.net/) (`Fabric 26.3` por padrão; compatível com TLauncher ou launcher oficial).
- Um ou dois controles compatíveis com o [Controlify](https://modrinth.com/mod/controlify) (ou teclado e mouse no Jogador 1 e controle no Jogador 2).

## Instalação

1. Clone o repositório ou baixe como ZIP:

```powershell
git clone https://github.com/murilomattioli/mc-splitkit.git
cd mc-splitkit
```

2. Execute `Instalar.cmd` para baixar e instalar [Fabric API](https://modrinth.com/mod/fabric-api), [YetAnotherConfigLib](https://modrinth.com/mod/yacl) e [Controlify](https://modrinth.com/mod/controlify) na pasta `.minecraft\mods`, desativar a pausa fora de foco e criar o atalho **MC Splitscreen** na Área de Trabalho e no Menu Iniciar.
3. Abra o Minecraft uma vez com os controles conectados para o Controlify detectá-los.

## Como usar

1. Abra o atalho **MC Splitscreen** na Área de Trabalho ou no Menu Iniciar (ou execute `Jogar Splitscreen.cmd`) para abrir o HUD.
2. Em **1. Jogadores**, escolha o perfil offline e o controle (ou teclado e mouse) de cada jogador.
3. Em **2. Galeria de Perfis**, adicione ou remova perfis offline e abra a pasta `saves` de cada um.
4. Em **3. Jogo e Tela**, escolha a versão do Minecraft, o modo de tela (**Vertical**, **Horizontal** ou **Um jogo por monitor**), os monitores, tela cheia sem bordas e a trava do mouse.
5. Clique em **Iniciar 2 jogadores**. Aperte `F8` a qualquer momento para abrir ou ocultar o HUD.
6. Para jogar juntos em um mundo local: no Jogador 1, entre no mundo e digite `/publish` no chat (ou **Esc → Abrir para LAN**); no Jogador 2, vá em **Multijogador → Conexão Direta** e digite `localhost:<porta>`.

## Solução de problemas

<details>
<summary>O controle não aparece na lista do HUD</summary>

1. Conecte o controle antes de abrir o jogo.
2. Abra o Minecraft uma vez com o Fabric para o Controlify registrar o dispositivo em `config\controlify\controlify.json`.
3. No HUD, abra **3. Jogo e Tela** e clique em **Atualizar controles**.

</details>

<details>
<summary>Mexer no controle tira o foco ou move o mouse</summary>

Feche a Steam (ou desative o layout de área de trabalho do Steam Input), pois ele converte comandos do controle em cliques e movimentos do mouse no Windows.

</details>

<details>
<summary>O Jogador 2 não encontra o mundo na LAN</summary>

No Jogador 1, digite `/publish` no chat para ver o número da porta. No Jogador 2, use **Multijogador → Conexão Direta** com `localhost:<porta>`. Não é necessário Radmin nem VPN.

</details>

<details>
<summary>O Windows bloqueia a execução dos scripts</summary>

Use os atalhos `.cmd` (`Instalar.cmd`, `Abrir painel.cmd`, `Jogar Splitscreen.cmd`), que já iniciam o PowerShell com `-ExecutionPolicy Bypass`. Se baixou em ZIP, clique com o botão direito no ZIP, abra **Propriedades**, marque **Desbloquear** e extraia novamente.

</details>
