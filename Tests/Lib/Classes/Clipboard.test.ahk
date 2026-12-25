; cspell: disable
/*
Purpose:
    Tests simulated clipboard copy, paste, transform,
    wrapping, timeout, restoration, and window-change behavior.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Clipboard.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region TestHelpers

ChangeWindow(Text) {
    FakeClipboard.Window := 2
    return Text
}

FailTransform(Text) {
    throw Error("Simulated transformation failure")
}

;@ahkunit-ignore
class FakeClipboard extends Clipboard {
    static Text := ""
    static Rich := ""
    static Sequence := 1
    static Selection := "selected"
    static CopySucceeds := true
    static FailSend := false
    static ExternalDuringWait := false
    static ExternalDuringDelay := false
    static Window := 1
    static Pasted := ""
    static Sends := []
    static TextSends := []
    static Sleeps := []

    static Reset() {
        this.Text := "original"
        this.Rich := "format"
        this.Sequence := 1
        this.Selection := "selected"
        this.CopySucceeds := true
        this.FailSend := false
        this.ExternalDuringWait := false
        this.ExternalDuringDelay := false
        this.Window := 1
        this.Pasted := ""
        this.Sends := []
        this.TextSends := []
        this.Sleeps := []
    }

    static _Snapshot() => {
        Text: this.Text,
        Rich: this.Rich
    }
    static _ReadText() => this.Text
    static _SequenceNumber() => this.Sequence
    static _ActiveWindow() => this.Window

    static _WriteClipboard(Value) {
        if (Value is Object) {
            this.Text := Value.Text
            this.Rich := Value.Rich
        } else {
            this.Text := Value
            this.Rich := ""
        }
        this.Sequence += 1
    }

    static _Send(Keys) {
        this.Sends.Push(Keys)
        if this.FailSend
            throw Error("Simulated send failure")
        if (Keys = "^c" && this.CopySucceeds)
            this._WriteClipboard(this.Selection)
        if (Keys = "^v")
            this.Pasted := this.Text
    }

    static _SendText(Text) => this.TextSends.Push(Text)

    static _WaitForText(Seconds) {
        if this.ExternalDuringWait
            this._WriteClipboard("external update")
        return this.CopySucceeds
    }

    static _Sleep(Milliseconds) {
        this.Sleeps.Push(Milliseconds)
        if this.ExternalDuringDelay
            this._WriteClipboard("external update")
    }
}
;@endregion TestHelpers

;@region Tests
class ClipboardTest {
    RunChecks() {
        FakeClipboard.Reset()
        TestAssert.That(FakeClipboard.GetSelectedText() = "selected", "Selection must be returned")
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Selection must restore clipboard formats")
        TestAssert.That(FakeClipboard.Sends.Length = 1 && FakeClipboard.Sends[1] = "^c", "Selection must send Ctrl+C")
        FakeClipboard.Reset()
        TestAssert.That(FakeClipboard.GetSelectedText(false) = "selected" && FakeClipboard.Text = "selected",
            "Clipboard preservation must be optional")
        FakeClipboard.Reset()
        FakeClipboard.CopySucceeds := false
        TestAssert.That(!FakeClipboard.TryGetSelectedText(&selected) && selected = "", "TryGet must report timeout")
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Timeout must restore the clipboard")
        TestAssert.Throws(() => FakeClipboard.GetSelectedText(), TimeoutError)
        FakeClipboard.ExternalDuringWait := true
        TestAssert.That(!FakeClipboard.TryGetSelectedText(&selected) && FakeClipboard.Text = "external update",
            "Timeout must not overwrite a later clipboard change")
        FakeClipboard.Reset()
        FakeClipboard.FailSend := true
        TestAssert.Throws(() => FakeClipboard.GetSelectedText(), Error)
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Copy failure must restore the clipboard")
        FakeClipboard.FailSend := false
        TestAssert.That(FakeClipboard.GetSelectedText() = "selected", "Failure must release the operation lock")
        TestAssert.Throws(() => FakeClipboard.GetSelectedText(true, TimeSpan.Zero), ValueError)

        FakeClipboard.Reset()
        FakeClipboard.PasteText("replacement")
        TestAssert.That(FakeClipboard.Pasted = "replacement", "Paste must send the requested text")
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Paste must restore clipboard formats")
        FakeClipboard.Reset()
        FakeClipboard.ExternalDuringDelay := true
        FakeClipboard.PasteText("replacement")
        TestAssert.That(FakeClipboard.Text = "external update", "Paste must not overwrite a later clipboard change")
        FakeClipboard.Reset()
        FakeClipboard.FailSend := true
        TestAssert.Throws(() => FakeClipboard.PasteText("replacement"), Error)
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Paste failure must restore the clipboard")

        FakeClipboard.Reset()
        TestAssert.That(FakeClipboard.TransformSelection(StrUpper) = "SELECTED", "Transform must return the replacement")
        TestAssert.That(FakeClipboard.Pasted = "SELECTED" && FakeClipboard.Text = "original", "Transform must paste and preserve the clipboard")
        FakeClipboard.Reset()
        TestAssert.Throws(() => FakeClipboard.TransformSelection(ChangeWindow), Error)
        TestAssert.That(FakeClipboard.Sends.Length = 1, "Transform must not paste into a different window")
        FakeClipboard.Reset()
        TestAssert.Throws(() => FakeClipboard.TransformSelection((Text) => 1), TypeError)
        TestAssert.That(FakeClipboard.Sends.Length = 1, "Transform must not paste a non-string result")
        FakeClipboard.Reset()
        TestAssert.Throws(() => FakeClipboard.TransformSelection(FailTransform), Error)
        TestAssert.That(FakeClipboard.Text = "original" && FakeClipboard.Sends.Length = 1,
            "A failed transformation must not paste or lose clipboard contents")
        FakeClipboard.Reset()
        TestAssert.Throws(() => FakeClipboard.TransformSelection(StrUpper, , TimeSpan.FromMilliseconds(-1)), ValueError)
        TestAssert.That(FakeClipboard.Sends.Length = 0, "Invalid paste delay must fail before copying")
        TestAssert.Throws(() => FakeClipboard.PasteText(1), TypeError)
        TestAssert.Throws(() => FakeClipboard.PasteText("x", TimeSpan.FromMilliseconds(-1)), ValueError)

        FakeClipboard.Reset()
        FakeClipboard.Text := "`r`n`t  selected text `t`n"
        FakeClipboard.WrapText("From error log:", "code")
        TestAssert.That(FakeClipboard.Text = "selected text" && FakeClipboard.Pasted = "selected text" && FakeClipboard.Rich = "",
            "Wrapping must trim, replace, and paste the clipboard text")
        TestAssert.That(FakeClipboard.Sends.Length = 2 && FakeClipboard.Sends[1] = "From error log:{Enter}"
            && FakeClipboard.Sends[2] = "^v" && FakeClipboard.TextSends.Length = 1
            && FakeClipboard.TextSends[1] = "``````",
            "Wrapping must send the prefix, code marker, and paste")
        TestAssert.That(FakeClipboard.Sleeps.Length = 2 && FakeClipboard.Sleeps[1] = 100 && FakeClipboard.Sleeps[2] = 100,
            "Wrapping must wait before and after pasting")
        FakeClipboard.Reset()
        FakeClipboard.WrapText(, "quote")
        TestAssert.That(FakeClipboard.TextSends.Length = 1 && FakeClipboard.TextSends[1] = "> "
            && FakeClipboard.Sends.Length = 1 && FakeClipboard.Sends[1] = "^v",
            "Quote mode must send its marker without a prefix")
        FakeClipboard.Reset()
        FakeClipboard.WrapText()
        TestAssert.That(FakeClipboard.TextSends.Length = 0 && FakeClipboard.Sends.Length = 1
            && FakeClipboard.Pasted = "original", "Default wrapping must paste without a marker")
    }
}
;@endregion Tests
