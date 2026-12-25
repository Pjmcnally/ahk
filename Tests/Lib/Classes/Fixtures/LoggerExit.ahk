/*
Purpose:
    Runs Logger's exit cleanup in a child process for LoggerExit.test.ahk.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\..\Lib\Classes\Logger.ahk"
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
}

Logger.DefineProp("_CreateLogFile", {
    Call: SkipFileCreation
})
Logger.Init(LoggerSettings(true, "unused", "yyyy", "INFO"))
Logger.Init(LoggerSettings(true, "unused", "yyyy", "INFO"))
Logger.FileObject := FakeLogFile()
OnExit(CheckCleanup)
ExitApp()
