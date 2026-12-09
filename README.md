English · [Português (Brasil)](README.pt-BR.md)

# MC SplitKit

Play Minecraft Java Edition with 2 players on one Windows PC: split screen on one monitor, or one game per monitor. The kit uses [Fabric](https://fabricmc.net/) and [Controlify](https://modrinth.com/mod/controlify) for controllers, and a small panel to set everything up.

![MC SplitKit panel, Players tab](docs/img/splitkit-players.png)

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [The panel](#the-panel)
- [Play together in one world](#play-together-in-one-world)
- [Updates](#updates)
- [Troubleshooting](#troubleshooting)

## Features

- Opens two offline Minecraft instances at once, each with its own profile, skin and controller.
- Three screen modes: **Vertical**, **Horizontal** and **One game per monitor**.
- Borderless fullscreen over the taskbar, released with `Alt+Tab`.
- Mouse lock inside the keyboard player's window, so menus do not take focus from the other player.
- FPS limit per player, based on each monitor's refresh rate.
- Offline profiles with separate `saves` folders.
- One click to install a shader ([BSL](https://modrinth.com/shader/bsl-shaders) or [MakeUp - Ultra Fast](https://modrinth.com/shader/makeup-ultra-fast-shaders)) with Iris and Sodium.
- Moves all saves to another disk, checks every file and keeps the old folder until you delete it.
- Checks GitHub for new versions and updates itself.
- The panel stays in the system tray. `F8` shows or hides it.

## Requirements

- Windows 10 or 11.
- Minecraft Java Edition with [Fabric](https://fabricmc.net/use/installer/) (`Fabric 26.3` by default). Works with the official launcher and TLauncher.
- One or two controllers supported by [Controlify](https://modrinth.com/mod/controlify). Player 1 can use keyboard and mouse.

## Installation

1. Download the latest zip from [Releases](https://github.com/murilomattioli/mc-splitkit/releases/latest) and [extract it](https://support.microsoft.com/en-us/windows/zip-and-unzip-files-8d28fa72-f2f9-712f-67df-f80cf89fd4e5). Or clone the repository:

   ```powershell
   git clone https://github.com/murilomattioli/mc-splitkit.git
   ```

2. Run `Instalar.cmd`. It:
   - installs [Fabric API](https://modrinth.com/mod/fabric-api), [YetAnotherConfigLib](https://modrinth.com/mod/yacl) and [Controlify](https://modrinth.com/mod/controlify) in your `mods` folder;
   - stops the game from pausing or lowering FPS when its window loses focus;
   - creates the **MC Splitscreen** shortcut on the Desktop and in the Start menu.
3. Open Minecraft with Fabric once, with the controllers connected, so Controlify detects them.

## Usage

1. Open the **MC Splitscreen** shortcut (or `Jogar Splitscreen.cmd`).
2. In **Jogadores** (Players), choose the profile and the controller of each player.
3. In **Jogo e Tela** (Game and Screen), choose the version, the screen mode and the monitors.
4. Click **Iniciar 2 jogadores** (Start 2 players).
5. Press `F8` at any time to show or hide the panel.

> The panel is in Portuguese. This README shows each label in bold, with the English meaning in parentheses.

## The panel

### Jogadores (Players)

Each player has a profile, a controller and a skin preview. **Teclado** (Keyboard) gives that player the keyboard and mouse. **Abrir** (Open) starts only that player, without closing the other one.

![Players tab](docs/img/splitkit-players.png)

### Perfis (Profiles)

Offline profiles, each with its own `saves` folder. Add a profile with the **+** button. **Remover** (Remove) takes it off the list and keeps its saves.

![Profiles tab](docs/img/splitkit-profiles.png)

### Jogo e Tela (Game and Screen)

| Option | What it does |
| --- | --- |
| **Versão** (Version) | Fabric version to open. |
| **Modo de tela** (Screen mode) | Vertical, Horizontal or One game per monitor. |
| **Monitor J1 / J2** | Monitor of each player. |
| **FPS** | FPS limit, based on the monitor's refresh rate. |
| **Tela cheia sem bordas** | Borderless fullscreen. |
| **Travar mouse** | Keeps the mouse inside Player 1's window. |
| **Controles** | Looks for controllers and monitors again. |
| **Janelas** | Places the game windows side by side again. |
| **Atualização** | Checks for a new version. |

![Game and Screen tab](docs/img/splitkit-game-screen.png)

### Saves

Moves the saves of all profiles to another disk. Choose the folders on the left and the destination on the right. The panel checks the disk, the free space and whether Minecraft is closed before it starts. The old folders stay under **Cópias antigas** (Old copies) until you delete them.

![Saves tab](docs/img/splitkit-saves.png)

### Bottom bar

| Button | What it does |
| --- | --- |
| Folder | Opens the Minecraft folder. |
| Sun | Installs or turns off shaders. |
| Disk | Saves the settings. |
| **Iniciar 2 jogadores** | Opens both players from scratch. |

## Play together in one world

1. In Player 1, open the world and type `/publish` in the chat (or **Esc → Open to LAN**). The chat shows the port.
2. In Player 2, open **Multiplayer → Direct Connection** and enter:

   ```text
   localhost:<port>
   ```

No VPN or virtual LAN program is needed.

## Updates

When a new version exists, an **Atualizar** (Update) button appears at the top of the panel. You can also click **Atualização** in **Jogo e Tela**. Your profiles and settings are kept.

## Troubleshooting

<details>
<summary>The controller does not appear in the list</summary>

1. Connect the controller before you open the game.
2. Open Minecraft with Fabric once, so Controlify saves the controller.
3. In **Jogo e Tela**, click **Controles**.

</details>

<details>
<summary>Moving the controller moves the mouse or steals focus</summary>

Close Steam, or turn off the Steam Input desktop layout. Steam turns controller input into mouse and keyboard input on Windows.

</details>

<details>
<summary>Player 2 cannot find the LAN world</summary>

In Player 1, type `/publish` in the chat to see the port. In Player 2, use **Multiplayer → Direct Connection** with `localhost:<port>`.

</details>

<details>
<summary>Windows blocks the PowerShell scripts</summary>

Use the `.cmd` files (`Instalar.cmd`, `Abrir painel.cmd`, `Jogar Splitscreen.cmd`). They run PowerShell with `-ExecutionPolicy Bypass`.

If you downloaded the zip, right-click it, open **Properties**, check **Unblock** and extract it again.

</details>

<details>
<summary>Moving the saves stopped in the middle</summary>

Nothing changes until all files are copied and checked. Your worlds stay in the old place. Check the reason shown in the **Saves** tab and try again.

</details>
