/*
Purpose:
    Exercises live Windows clipboard operations such as copy, paste, selection,
    timeout, restoration, and external clipboard changes.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Clipboard.ahk"
#Include "%A_LineFile%\..\..\..\DesktopTestLock.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region TestHelpers
;@ahkunit-ignore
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
class ClipboardLiveChecks {
    RunChecks() {
        lock := DesktopTestLock()
        try {
            original := ClipboardAll()
            try {
                ClipboardLiveTest.SetText("original test content")
                TestAssert.That(ClipboardLiveTest.GetText() = "original test content", "SetText and GetText must use the Windows clipboard")
                TestAssert.That(ClipboardLiveTest.GetSelectedText() = "selected text", "Selection must read clipboard text")
                TestAssert.That(ClipboardLiveTest.GetText() = "original test content", "Selection must restore clipboard text")
                ClipboardLiveTest.PasteText("replacement")
                TestAssert.That(ClipboardLiveTest.Pasted = "replacement", "Paste must supply its text")
                TestAssert.That(ClipboardLiveTest.GetText() = "original test content", "Paste must restore clipboard text")
                TestAssert.That(ClipboardLiveTest.TransformSelection(StrUpper) = "SELECTED TEXT", "Transformation must return replacement")
                TestAssert.That(ClipboardLiveTest.Pasted = "SELECTED TEXT" && ClipboardLiveTest.GetText() = "original test content",
                    "Transformation must paste and restore clipboard text")

                ClipboardLiveTest.CopySucceeds := false
                TestAssert.That(!ClipboardLiveTest.TryGetSelectedText(&unused, true, TimeSpan.FromMilliseconds(50)), "Timeout must be reported")
                TestAssert.That(ClipboardLiveTest.GetText() = "original test content", "Timeout must restore clipboard text")
                ClipboardLiveTest.ExternalDuringDelay := true
                ClipboardLiveTest.PasteText("replacement")
                TestAssert.That(ClipboardLiveTest.GetText() = "newer clipboard content", "A later clipboard change must be preserved")
            } finally {
                A_Clipboard := original
            }
        } finally {
            lock.Release()
        }
    }
}
;@endregion Tests
