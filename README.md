English · [Português (Brasil)](README.pt-BR.md)

# MC SplitKit

Windows launcher and HUD for playing Minecraft Java Edition in 2-player local splitscreen or dual-monitor mode using [Fabric](https://fabricmc.net/) and [Controlify](https://modrinth.com/mod/controlify).

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Troubleshooting](#troubleshooting)

## Features

- Launches two offline Minecraft instances simultaneously with dedicated controller profiles.
- Supports **Vertical**, **Horizontal**, and **One game per monitor** layouts.
- Optional borderless fullscreen over the taskbar and dock, with automatic release on `Alt+Tab`.
- Optional mouse confinement inside the keyboard player's window so menus do not steal focus from the other player (`F8` or `Alt+Tab` releases it).
- Background tray HUD toggled with `F8` to manage offline profiles (isolated `saves` folders), game version, controllers, and display settings.

## Requirements

- Windows 10 or 11 with PowerShell.
- Minecraft Java Edition with [Fabric](https://fabricmc.net/) (`Fabric 26.3` by default; compatible with TLauncher or the official launcher).
- One or two gamepads supported by [Controlify](https://modrinth.com/mod/controlify) (or keyboard + mouse for Player 1 and gamepad for Player 2).

## Installation

1. Clone this repository or download it as a ZIP:

```powershell
git clone https://github.com/murilomattioli/mc-splitkit.git
cd mc-splitkit
```

2. Run `Instalar.cmd` to download and install [Fabric API](https://modrinth.com/mod/fabric-api), [YetAnotherConfigLib](https://modrinth.com/mod/yacl), and [Controlify](https://modrinth.com/mod/controlify) into your `.minecraft\mods` folder, disable pause-on-lost-focus, and create the **MC Splitscreen** shortcut on your Desktop and Start Menu.
3. Open Minecraft once with your controllers connected so Controlify detects them.

## Usage

1. Open the **MC Splitscreen** shortcut on your Desktop or Start Menu (or run `Jogar Splitscreen.cmd`) to open the HUD.
2. In **1. Jogadores**, select the offline profile and input device (keyboard/mouse or controller) for each player.
3. In **2. Galeria de Perfis**, add or remove offline profiles and open each profile's `saves` folder.
4. In **3. Jogo e Tela**, choose the Minecraft version, screen mode (**Vertical**, **Horizontal**, or **Um jogo por monitor**), monitor assignment, borderless fullscreen, and mouse lock.
5. Click **Iniciar 2 jogadores**. Press `F8` at any time to show or hide the HUD.
6. To play together in a local world: in Player 1, open the world and run `/publish` in chat (or **Esc → Open to LAN**); in Player 2, go to **Multiplayer → Direct Connection** and enter `localhost:<port>`.

## Troubleshooting

<details>
<summary>Controller does not appear in the HUD list</summary>

1. Connect the controller before launching the game.
2. Open Minecraft once with Fabric so Controlify writes the device to `config\controlify\controlify.json`.
3. In the HUD, open **3. Jogo e Tela** and click **Atualizar controles**.

</details>

<details>
<summary>Moving the controller steals focus or moves the mouse cursor</summary>

Close Steam (or disable Steam Input Desktop Layout), because it translates controller inputs into mouse and keyboard events on Windows.

</details>

<details>
<summary>Player 2 cannot find the LAN world</summary>

In Player 1, run `/publish` in chat to see the exact port number. In Player 2, use **Multiplayer → Direct Connection** with `localhost:<port>`. No VPN or virtual LAN software is required.

</details>

<details>
<summary>Windows blocks running PowerShell scripts</summary>

Use the `.cmd` launchers (`Instalar.cmd`, `Abrir painel.cmd`, `Jogar Splitscreen.cmd`), which invoke PowerShell with `-ExecutionPolicy Bypass`. If you downloaded a ZIP, right-click the ZIP file, open **Properties**, check **Unblock**, and extract again.

</details>
