/*
Purpose:
    Checks process lookup and audio-session inspection without changing audio playback.

Usage:
    Run Audio.ahk with AutoHotkey v2.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes\Audio.ahk"
;@endregion Includes

try {
    processName := ProcessGetName()
    if !Audio._ProcessIds(processName).Has(DllCall("GetCurrentProcessId", "UInt"))
        throw Error("The current process was not found by executable name.")
    if Audio.IsProcessAudible("ahk-audio-test-process-that-does-not-exist.exe")
        throw Error("A nonexistent process cannot produce audio.")
    Audio.IsProcessAudible(processName)
    FileAppend("Audio checks passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
