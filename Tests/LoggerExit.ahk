/*
Purpose:
    Verifies that Logger performs exactly one cleanup operation when the script
    exits.

Usage:
    Run LoggerExit.ahk with AutoHotkey v2. It prints its success or failure result
    and exits through the OnExit cleanup check.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes\Logger.ahk"
;@endregion Includes

global cleanupCount := 0

class FakeLogFile {
    Close() {
        global cleanupCount
        cleanupCount += 1
    }
}

SkipFileCreation(This) {
}

CheckCleanup(*) {
    global cleanupCount
    if (cleanupCount != 1) {
        FileAppend("Expected one exit cleanup; got " cleanupCount "`n", "**")
        ExitApp(1)
    }
    FileAppend("Logger exit cleanup passed`n", "*")
}

Logger.DefineProp("_CreateLogFile", {
    Call: SkipFileCreation
})
Logger.Init(LoggerSettings(true, "unused", "yyyy", "INFO"))
Logger.Init(LoggerSettings(true, "unused", "yyyy", "INFO"))
Logger.FileObject := FakeLogFile()
OnExit(CheckCleanup)
ExitApp()
