English · [Português (Brasil)](README.pt-BR.md)

<p align="center"><img src="docs/img/mcsplitkit-logo.svg" alt="MC SplitKit logo" width="128"></p>

# MC SplitKit

Play Minecraft Java Edition with 2 players on one Windows PC: split screen on one monitor, or one game per monitor. The kit uses [Fabric](https://fabricmc.net/) and [Controlify](https://modrinth.com/mod/controlify) for controllers, and a small panel to set everything up.

![MC SplitKit panel, Players tab](docs/img/splitkit-players-en.png)

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [The panel](#the-panel)
- [Play together in one world](#play-together-in-one-world)
- [Updates](#updates)
- [Troubleshooting](#troubleshooting)
- [Legal and license](#legal-and-license)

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
- Minecraft Java Edition with [Fabric](https://fabricmc.net/use/installer/) (`Fabric 26.3` by default). Works with the official launcher and with other launchers that use the standard game folder.
- One or two controllers supported by [Controlify](https://modrinth.com/mod/controlify). Player 1 can use keyboard and mouse.

## Installation

1. Download the latest zip from [Releases](https://github.com/murilomattioli/mc-splitkit/releases/latest) and [extract it](https://support.microsoft.com/en-us/windows/zip-and-unzip-files-8d28fa72-f2f9-712f-67df-f80cf89fd4e5). Or clone the repository:

   ```powershell
   git clone https://github.com/murilomattioli/mc-splitkit.git
   ```

2. Run `Instalar.cmd`. It:
   - installs [Fabric API](https://modrinth.com/mod/fabric-api), [YetAnotherConfigLib](https://modrinth.com/mod/yacl) and [Controlify](https://modrinth.com/mod/controlify) in your `mods` folder;
   - stops the game from pausing or lowering FPS when its window loses focus;
   - creates the **MC SplitKit** shortcut on the Desktop and in the Start menu.
3. Open Minecraft with Fabric once, with the controllers connected, so Controlify detects them.

## Usage

1. Open the **MC SplitKit** shortcut (or `Jogar Splitscreen.cmd`).
2. In **Players**, choose the profile and the controller of each player.
3. In **Setup**, choose the version, the screen mode and the monitors.
4. Click **Start 2 players**.
5. Press `F8` at any time to show or hide the panel.

> The panel follows the Windows language (English or Portuguese). To switch, click the language button (**EN** or **PT**) at the top right of the panel and choose **English** or **Português (Brasil)**. The same menu is in the tray icon, under **Idioma · Language**. The panel reopens in the chosen language.

## The panel

### Players

Each player has a profile, a controller and a skin preview. **Keyboard** gives that player the keyboard and mouse. **Open** starts only that player, without closing the other one.

![Players tab](docs/img/splitkit-players-en.png)

### Profiles

Offline profiles, each with its own `saves` folder. Add a profile with the **+** button. **Remove** takes it off the list and keeps its saves.

![Profiles tab](docs/img/splitkit-profiles-en.png)

### Setup

| Option | What it does |
| --- | --- |
| **Version** | Fabric version to open. |
| **Screen mode** | Vertical, Horizontal or One game per monitor. |
| **Monitor P1 / P2** | Monitor of each player. |
| **FPS** | FPS limit, based on the monitor's refresh rate. |
| **Borderless fullscreen** | Fullscreen without window borders, over the taskbar. |
| **Lock mouse** | Keeps the mouse inside Player 1's window. |
| **Controllers** | Looks for controllers and monitors again. |
| **Windows** | Places the game windows side by side again. |
| **Update** | Checks for a new version. |

![Setup tab](docs/img/splitkit-game-screen-en.png)

### Saves

Moves the saves of all profiles to another disk. Choose the folders on the left and the destination on the right. The panel checks the disk, the free space and whether Minecraft is closed before it starts. The old folders stay under **Old copies** until you delete them.

![Saves tab](docs/img/splitkit-saves-en.png)

### Bottom bar

| Button | What it does |
| --- | --- |
| Folder | Opens the Minecraft folder. |
| Sun | Installs or turns off shaders. |
| Disk | Saves the settings. |
| **Start 2 players** | Opens both players from scratch. |

## Play together in one world

1. In Player 1, open the world and type `/publish` in the chat (or **Esc → Open to LAN**). The chat shows the port.
2. In Player 2, open **Multiplayer → Direct Connection** and enter:

   ```text
   localhost:<port>
   ```

No VPN or virtual LAN program is needed.

## Updates

When a new version exists, an **Update** button appears at the top of the panel. You can also click **Update** in **Setup**. Your profiles and settings are kept.

## Troubleshooting

<details>
<summary>The controller does not appear in the list</summary>

1. Connect the controller before you open the game.
2. Open Minecraft with Fabric once, so Controlify saves the controller.
3. In **Setup**, click **Controllers**.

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

## Legal and license

The kit's code is under the [MIT License](LICENSE). You can use, change and share it, as long as you keep the license notice.

> NOT AN OFFICIAL MINECRAFT PRODUCT. NOT APPROVED BY OR ASSOCIATED WITH MOJANG OR MICROSOFT.

Minecraft is a trademark of Mojang Synergies AB. "MC" is used only to describe what the kit works with.

### The game and the accounts

- The kit does not include, download or unlock Minecraft. It only opens the game that is already installed on the PC.
- Each player needs their own [Minecraft Java Edition](https://www.minecraft.net/store/minecraft-java-bedrock-edition-pc) license. This follows the [Minecraft EULA](https://www.minecraft.net/eula).
- The profiles in the panel are a launch option of the game, the same one the game uses for local play. The kit does not create, check or manage accounts.
- You are responsible for the accounts used in each profile and for following the [Minecraft EULA](https://www.minecraft.net/eula) and the [Minecraft Usage Guidelines](https://www.minecraft.net/usage-guidelines).

### Third-party software

The kit does not ship mods or shaders inside the zip. The installer downloads each file from its official page on Modrinth, on your PC. Each project keeps its own license.

<details>
<summary>List of third-party projects</summary>

| Project | How the kit uses it | License |
| --- | --- | --- |
| [Fabric API](https://modrinth.com/mod/fabric-api) | Downloaded from Modrinth | Apache-2.0 |
| [YetAnotherConfigLib](https://modrinth.com/mod/yacl) | Downloaded from Modrinth | LGPL-3.0-or-later |
| [Controlify](https://modrinth.com/mod/controlify) | Downloaded from Modrinth | LGPL-3.0-or-later |
| [Sodium](https://modrinth.com/mod/sodium) | Downloaded from Modrinth when you install a shader | PolyForm Shield 1.0.0 |
| [Iris](https://modrinth.com/mod/iris) | Downloaded from Modrinth when you install a shader | LGPL-3.0 |
| [BSL Shaders](https://modrinth.com/shader/bsl-shaders) | Downloaded from Modrinth if you choose it | All rights reserved by the author (downloaded, not shared) |
| [MakeUp - Ultra Fast](https://modrinth.com/shader/makeup-ultra-fast-shaders) | Downloaded from Modrinth if you choose it | LGPL-3.0-or-later |
| [Monocraft](https://github.com/IdreesInc/Monocraft) | Font of the panel, included in `assets/fonts` | SIL Open Font License 1.1 ([text](assets/fonts/Monocraft-OFL.txt)) |

</details>
