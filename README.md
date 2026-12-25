# AHK Scripts

Personal AutoHotkey scripts for desktop, work, Steam VM, application, game, and utility automation.

> [!IMPORTANT]
> AutoHotkey v2 is required for every active script in this repository. AutoHotkey v1 is no longer supported. Legacy v1 files are kept only in `Archive/V1.zip` for historical reference and are not maintained or intended to run in the active repository.

## Requirements

- [AutoHotkey v2.0](https://www.autohotkey.com/)
- Windows
- VS Code with the recommended AutoHotkey v2 extension configuration is optional, but useful for debugging

## Entry Points

Run the entry point for the environment you want to automate:

| File          | Purpose                                                    |
| ------------- | ---------------------------------------------------------- |
| `Desktop.ahk` | Personal desktop hotkeys, applications, and games          |
| `Work.ahk`    | Work, development, and professional application automation |
| `SteamVm.ahk` | Steam VM configuration                                     |

Each entry point sets v2 directives and includes the shared modules needed for that environment.

To run a script at Windows startup, create a shortcut to its `.ahk` file in the Windows Startup folder.

## Repository Structure

| Path                                     | Purpose                                           |
| ---------------------------------------- | ------------------------------------------------- |
| `Desktop.ahk`, `Work.ahk`, `SteamVm.ahk` | Environment-specific entry points                 |
| `Hotkeys/Universal.ahk`                  | Hotkeys shared across environments                |
| `Hotkeys/Application/`                   | Application-specific hotkeys and controls         |
| `Hotkeys/Game/`                          | Game-specific automation and image assets         |
| `Hotkeys/Work/`                          | Work and development automation                   |
| `Hotkeys/Programming.ahk`                | Development and console hotstrings                |
| `Lib/Classes/`                           | Reusable v2 classes                               |
| `Lib/Extensions/`                        | Reusable array, string, and base extensions       |
| `Tests/`                                 | AHKUnit tests organized by the code they exercise |
| `Archive/V1.zip`                         | Archived legacy v1 code; not supported            |
| `.vscode/`                               | VS Code workspace and debug configurations        |

## Adding or Organizing Scripts

- Start active modules with `#Requires AutoHotkey v2.0`.
- Use a full `#Include "%A_LineFile%\..."` path for each included file instead of setting an include directory. A directory include changes how later relative includes are resolved, making their targets dependent on include order and harder to debug. This can even impact includes in other files.
- Reusable behavior belongs in `Lib/Classes/`; reusable collection or string behavior belongs in `Lib/Extensions/`.
- Application, game, work, and cross-environment hotkeys belong under `Hotkeys/`.
- Follow the existing region organization (`Directives`, `Includes`, `Functions`, `Hotkeys`, `Hotstrings`, or `Tests`) where appropriate.
- Put machine-specific or private files in local paths ignored by Git, such as `local/`, `local*`, or `External/`.
- Add focused AHKUnit tests under `Tests/`, following the source directory structure.

## Running Tests

Install the [AHKUnit VS Code extension](https://marketplace.visualstudio.com/items?itemName=holy-tao.ahkunit) and run `*.test.ahk` files from the Testing view.

Tests can include `Lib/Classes/TestAssert.ahk` for shared condition, equality, and exception assertions.

The live clipboard test temporarily replaces and restores the Windows clipboard. Some tests also create and activate temporary windows, so run them in an interactive desktop session.
