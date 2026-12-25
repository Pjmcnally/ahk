/*
Purpose:
    Verifies that Logger performs exactly one cleanup operation when a script exits.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Tests
class LoggerExitTest {
    CleansUpOnceOnExit() {
        fixture := A_LineFile "\..\Fixtures\LoggerExit.ahk"
        exitCode := RunWait('"' A_AhkPath '" /ErrorStdOut "' fixture '"', , "Hide")
        if (exitCode != 0)
            throw Error("Logger exit cleanup failed with exit code " exitCode ".")
    }
}
;@endregion Tests
