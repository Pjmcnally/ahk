/*
Purpose:
    Checks process lookup and audio-session inspection without changing audio playback.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
#Warn All, StdOut
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Audio.ahk"
;@endregion Includes

;@region Tests
class AudioTest {
    RunChecks() {
        processName := ProcessGetName()
        if !Audio._ProcessIds(processName).Has(DllCall("GetCurrentProcessId", "UInt"))
            throw Error("The current process was not found by executable name.")
        if Audio.IsProcessAudible("ahk-audio-test-process-that-does-not-exist.exe")
            throw Error("A nonexistent process cannot produce audio.")
        Audio.IsProcessAudible(processName)
    }
}
class AudioProcessLookupTest {
    FindsCurrentProcessRegardlessOfCase() {
        processName := ProcessGetName()
        processId := DllCall("GetCurrentProcessId", "UInt")
        for name in [StrLower(processName), StrUpper(processName)] {
            if !Audio._ProcessIds(name).Has(processId)
                throw Error("Process lookup did not find the current process as '" name "'.")
        }
    }
}
;@endregion Tests
