/*
Purpose:
    Exercises live Windows clipboard operations such as copy, paste, selection,
    timeout, restoration, and external clipboard changes.

Usage:
    Run with AutoHotkey v2 and pass --allow-clipboard-test. This test changes the
    clipboard and restores it; it should not be run with important clipboard data.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes\Clipboard.ahk"
;@endregion Includes

;@region TestHelpers
Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

class ClipboardLiveTest extends Clipboard {
    static CopySucceeds := true
    static Pasted := ""
    static ExternalDuringDelay := false

    static _Send(Keys) {
        if (Keys = "^c" && this.CopySucceeds)
            A_Clipboard := "selected text"
        else if (Keys = "^v")
            this.Pasted := A_Clipboard
    }

    static _Sleep(Milliseconds) {
        if this.ExternalDuringDelay
            A_Clipboard := "newer clipboard content"
    }

    static _ActiveWindow() => 1
}
;@endregion TestHelpers

;@region Tests
if (A_Args.Length != 1 || A_Args[1] != "--allow-clipboard-test") {
    FileAppend("Clipboard live test skipped; pass --allow-clipboard-test to run it.`n", "*")
    ExitApp(0)
}

original := ClipboardAll()
exitCode := 0
try {
    ClipboardLiveTest.SetText("original test content")
    Assert(ClipboardLiveTest.GetText() = "original test content", "SetText and GetText must use the Windows clipboard")
    Assert(ClipboardLiveTest.GetSelectedText() = "selected text", "Selection must read clipboard text")
    Assert(ClipboardLiveTest.GetText() = "original test content", "Selection must restore clipboard text")
    ClipboardLiveTest.PasteText("replacement")
    Assert(ClipboardLiveTest.Pasted = "replacement", "Paste must supply its text")
    Assert(ClipboardLiveTest.GetText() = "original test content", "Paste must restore clipboard text")
    Assert(ClipboardLiveTest.TransformSelection(StrUpper) = "SELECTED TEXT", "Transformation must return replacement")
    Assert(ClipboardLiveTest.Pasted = "SELECTED TEXT" && ClipboardLiveTest.GetText() = "original test content",
        "Transformation must paste and restore clipboard text")

    ClipboardLiveTest.CopySucceeds := false
    Assert(!ClipboardLiveTest.TryGetSelectedText(&unused, true, TimeSpan.FromMilliseconds(50)), "Timeout must be reported")
    Assert(ClipboardLiveTest.GetText() = "original test content", "Timeout must restore clipboard text")
    ClipboardLiveTest.ExternalDuringDelay := true
    ClipboardLiveTest.PasteText("replacement")
    Assert(ClipboardLiveTest.GetText() = "newer clipboard content", "A later clipboard change must be preserved")
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    exitCode := 1
} finally {
    A_Clipboard := original
}
if (exitCode = 0)
    FileAppend("Clipboard live checks passed`n", "*")
ExitApp(exitCode)
;@endregion Tests
