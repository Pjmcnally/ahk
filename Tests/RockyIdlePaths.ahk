#Requires AutoHotkey v2.0
#SingleInstance Off
#Include "%A_LineFile%\..\..\Hotkeys\Game\RockyIdle\RockyIdle.ahk"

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
