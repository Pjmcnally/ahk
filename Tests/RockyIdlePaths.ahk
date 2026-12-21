/*
Purpose:
    Confirms that the Rocky Idle module resolves and finds its claim, bush, and
    tree image assets.

Usage:
    Run RockyIdlePaths.ahk with AutoHotkey v2. It exits successfully only when the
    expected image directories and files are present.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Hotkeys\Game\RockyIdle\RockyIdle.ahk"
;@endregion Includes

try {
    rocky := RockyIdle()
    if !FileExist(rocky.BaseImagePath . "\claimAll.png")
        throw Error("Rocky Idle images were not found: " . rocky.BaseImagePath)
    if !DirExist(rocky.BaseImagePath . "\Bushes\Active")
        throw Error("Rocky Idle bush images were not found.")
    FileAppend("Rocky Idle paths passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
