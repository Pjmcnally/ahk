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

## Considering a Linux Migration

The current repository targets AutoHotkey v2 on Windows. A possible future setup is to keep the work system on Windows and AutoHotkey while running the personal system on Linux with [Keysharp](https://github.com/keysharp-org/Keysharp), a cross-platform AutoHotkey-compatible runtime. This is a migration investigation, not a claim that the repository currently runs on Linux. Keysharp's [platform support](https://keysharp-org.github.io/KeysharpDocs/Platforms.htm) is partial for desktop input, window automation, and screen capture; check its current [release status](https://github.com/keysharp-org/Keysharp) and platform documentation before relying on it.

### Recommended structure

- Keep `Work.ahk` and Windows-only behavior working under AutoHotkey on the work system.
- Prefer separate platform entry points, such as `Desktop.Windows.ahk` and `Desktop.Linux.ahk`. Have each entry point include the appropriate platform backend and shared, platform-neutral logic.
- Keep a stable API for callers and put substantial OS-specific implementations in separate files (for example, `Audio.Windows.ahk` and `Audio.Linux.ahk`). Select one backend at the entry point rather than scattering OS checks throughout calling scripts.
- A small, isolated OS difference can use a runtime branch. Keysharp also supports compile-time `#If WINDOWS` / `#ElIf LINUX` directives; these are Keysharp-specific, so do not put them in shared files that must continue to load in AutoHotkey. See [Keysharp conditional compilation](https://keysharp-org.github.io/KeysharpDocs/lib/KeysharpDirectives.htm).
- Retain the existing `#Requires AutoHotkey v2.0` directives unless compatibility testing shows a specific issue; Keysharp documents AutoHotkey version requirements. Do not replace all directives as a presumed migration step.

### Likely porting work

Audit or provide platform-specific backends for these shared classes:

- `Lib/Classes/Audio.ahk` uses Windows Core Audio COM and `Kernel32` process enumeration. For Linux, investigate a PipeWire/PulseAudio-compatible way to identify and measure per-process audio. Confirm that it can match the current “process is producing audio” behavior. If it cannot, report the feature as unsupported rather than silently returning `false`.
- `Lib/Classes/PowerShell.ahk` uses Windows DLLs and `pwsh.exe`; `Lib/Classes/AppController.ahk` uses DWM APIs, Windows PowerShell launch behavior, and Windows-style window snapping.
- `Lib/Classes/Time.ahk` calls `Kernel32` for local and UTC time.
- `Lib/Classes/System.ahk` reads the Windows registry and uses Windows path/file APIs. `Lib/Classes/Validate.ahk` validates Windows path rules; make path validation platform-aware if these helpers are to accept Linux paths.
- `Lib/Classes/SaveArchive.ahk` depends on `System`, Windows-oriented save paths and process names, and a Steam launch URI. Its current game consumers are `Hotkeys/Game/Hades.ahk`, `Hotkeys/Game/Hades2.ahk`, and `Hotkeys/Game/brotato.ahk`; confirm each game's Linux save location, process identity, and relaunch behavior.
- `Lib/Classes/Clipboard.ahk` calls the Windows `GetClipboardSequenceNumber` API to determine whether it is safe to restore a clipboard snapshot. Its paste helpers are used by `Hotkeys/Work/Jira.ahk` and `Hotkeys/Work/Sql.ahk`; check Keysharp's Linux clipboard behavior and replace the sequence check with an appropriate backend-specific mechanism.

Other known Windows-specific or desktop-dependent modules:

- `Hotkeys/Application/Pandora.ahk` targets the Windows Pandora UWP app and uses PowerShell, Windows audio APIs, and `AppController`; replace or omit it on Linux.
- `Hotkeys/Game/merchant_rpg.ahk` has a hardcoded `D:\` icon path and elevated PowerShell commands for changing system time and resynchronizing the Windows clock. Replace or omit those operations; reconsider whether changing the system clock is needed at all.
- `Hotkeys/Universal.ahk` launches Window Spy via `A_AhkPath`/`A_ProgramFiles`, `ms-settings`, Calculator, and Notepad. Replace those Windows-specific actions with Linux equivalents or disable them in the Linux entry point.
- `Desktop.ahk` and `SteamVm.ahk` describe Windows Startup-folder setup. Use the Linux desktop's login-autostart mechanism for the Linux entry point.
- `Work.ahk` groups Windows process names and includes Windows-oriented work modules. Since the work system remains Windows, keep that entry point Windows-specific rather than forcing it to be portable.
- `Hotkeys/Application/VLC.ahk`, `Hotkeys/Programming.ahk`, `Hotkeys/Work/Jira.ahk`, and `Hotkeys/Work/Sql.ahk` target named Windows processes. Confirm the Linux process/window names; VLC's mouse-control detection may also depend on child-control behavior that differs on Linux. `Hotkeys/Work/VisualStudio.ahk` currently contains only commented-out Windows build commands.

Every script in `Hotkeys/Game/` should be tested against its actual Linux game window and process. Do not assume `ahk_exe ...exe` matches the window Keysharp sees, especially for games run through Proton. Test hotkey capture, sending keys, clicks, window activation, and any image/pixel operations in the target desktop session. Retune fixed screen coordinates where needed; `Hotkeys/Game/Idle Wizard/IdleWizard.ahk` uses fixed click positions, and `Hotkeys/Game/RockyIdle/RockyIdle.ahk` uses image search. `Hotkeys/Game/RockyIdle/RockyIdleUIA.ahk` is already marked as nonworking; if revived, investigate Linux accessibility automation such as Keysharp's documented AT-SPI support.

### Linux runtime and path checks

- Follow the current [Keysharp Linux installation guide](https://keysharp-org.github.io/KeysharpDocs/howto/Install.htm). Keyboard/mouse input and window/screen operations use separate optional Linux components (`keysharp-input` and `keysharp-desktop`). Their availability and behavior depend on the display server and desktop environment; some Wayland desktops need a Keysharp desktop extension and permissions. Verify the active backend and grant only the capabilities the scripts need.
- Smoke-test the repository's `#Include` paths and filesystem paths under Keysharp before changing them wholesale. Many includes and path constructions use Windows backslashes and `%A_LineFile%`; normalize paths where Linux behavior requires it.
- Pure logic and text expansions are better portability candidates, but still test their imports, file paths, and input behavior. `Lib/Extensions/Array.ahk` and `Lib/Extensions/String.ahk` are examples of logic-focused modules; `Keyboard.ahk`, `Mouse.ahk`, and `Timers.ahk` depend on runtime input/timer behavior and need Linux smoke tests.

### Tests and migration checklist

1. Choose a Linux distribution and desktop session, install a specific Keysharp release, and verify the required input/desktop components and permissions.
2. Create the Linux entry point and platform backend selection without changing the Windows work entry point.
3. Port and test shared dependencies before enabling consumers: start with `Time`, paths/validation, clipboard, and any feature-specific backend such as audio or save archiving.
4. Update only the affected application/game modules, then test process matching and input on the real target applications. Treat screen capture and fixed-coordinate automation as separate validation items.
5. Run the tests that cover the ported behavior. Windows-specific tests also need platform handling, including `Tests/DesktopTestLock.ahk` (Windows mutex), `Tests/Lib/Classes/Audio.test.ahk`, `Tests/Lib/Classes/SaveArchive.test.ahk`, `Tests/Lib/Classes/ClipboardLive.test.ahk`, the Pandora tests, and `Tests/Hotkeys/Game/Idle Wizard/IdleWizardPlanDuration.test.ahk`.
6. Keep unsupported platform operations explicit; do not report success or a negative result when a backend cannot perform the requested operation.
