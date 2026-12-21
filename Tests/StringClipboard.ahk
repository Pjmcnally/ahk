; cspell: disable
/*
Purpose:
    Tests string extensions and simulated clipboard copy, paste, transform,
    wrapping, timeout, restoration, and window-change behavior.

Usage:
    Run StringClipboard.ahk with AutoHotkey v2. Its fake clipboard implementation
    keeps the test independent from the live Windows clipboard.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Extensions\String.ahk"
#Include "%A_LineFile%\..\..\Lib\Classes\Clipboard.ahk"
;@endregion Includes

;@region TestHelpers
Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

AssertThrows(Callback, ExpectedType) {
    try Callback()
    catch as err {
        if !(err is ExpectedType)
            throw err
        return
    }
    throw Error("Expected " ExpectedType.Prototype.__Class)
}

ChangeWindow(Text) {
    FakeClipboard.Window := 2
    return Text
}

FailTransform(Text) {
    throw Error("Simulated transformation failure")
}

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
try {
    Assert("Straße".ToUpper() = StrUpper("Straße"), "Uppercase must use AHK casing")
    Assert("HeLLo".ToLower() = "hello", "Lowercase must use AHK casing")
    Assert("a  b`t c".Hyphenate() = "a--b`t-c", "Hyphenate must replace spaces only")
    Assert("a  b`t c".Underscore() = "a__b`t_c", "Underscore must replace spaces only")
    Assert("  one`r`n    two`n x`r`tthree".Dedent(2) = "one`r`n  two`n x`r`tthree",
        "Dedent must preserve line endings and insufficient indentation")
    Assert("  x".Dedent(0) = "  x" && " x".Dedent(2) = " x", "Dedent must leave unqualified lines unchanged")
    manySpaces := Format("{:70000}", "")
    Assert((manySpaces "x").Dedent(70000) = "x", "Dedent must support large indentation counts")
    AssertThrows(() => "x".Dedent(-1), ValueError)
    AssertThrows(() => "x".Dedent(1.5), TypeError)
    Assert("Hello".StartsWith("he") && !"Hello".StartsWith("he", true), "StartsWith must honor case sensitivity")
    Assert("Hello".EndsWith("LO") && !"Hello".EndsWith("LO", true), "EndsWith must honor case sensitivity")
    Assert("".StartsWith("") && "".EndsWith("") && !"a".EndsWith("long"), "Prefix and suffix edge cases must work")
    Assert("hello".Capitalize() = "Hello" && String.FromBool(true) = "true", "Existing extensions must remain available")

    FakeClipboard.Reset()
    Assert(FakeClipboard.GetSelectedText() = "selected", "Selection must be returned")
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Selection must restore clipboard formats")
    Assert(FakeClipboard.Sends.Length = 1 && FakeClipboard.Sends[1] = "^c", "Selection must send Ctrl+C")
    FakeClipboard.Reset()
    Assert(FakeClipboard.GetSelectedText(false) = "selected" && FakeClipboard.Text = "selected",
        "Clipboard preservation must be optional")
    FakeClipboard.Reset()
    FakeClipboard.CopySucceeds := false
    Assert(!FakeClipboard.TryGetSelectedText(&selected) && selected = "", "TryGet must report timeout")
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Timeout must restore the clipboard")
    AssertThrows(() => FakeClipboard.GetSelectedText(), TimeoutError)
    FakeClipboard.ExternalDuringWait := true
    Assert(!FakeClipboard.TryGetSelectedText(&selected) && FakeClipboard.Text = "external update",
        "Timeout must not overwrite a later clipboard change")
    FakeClipboard.Reset()
    FakeClipboard.FailSend := true
    AssertThrows(() => FakeClipboard.GetSelectedText(), Error)
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Copy failure must restore the clipboard")
    FakeClipboard.FailSend := false
    Assert(FakeClipboard.GetSelectedText() = "selected", "Failure must release the operation lock")
    AssertThrows(() => FakeClipboard.GetSelectedText(true, TimeSpan.Zero), ValueError)

    FakeClipboard.Reset()
    FakeClipboard.PasteText("replacement")
    Assert(FakeClipboard.Pasted = "replacement", "Paste must send the requested text")
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Paste must restore clipboard formats")
    FakeClipboard.Reset()
    FakeClipboard.ExternalDuringDelay := true
    FakeClipboard.PasteText("replacement")
    Assert(FakeClipboard.Text = "external update", "Paste must not overwrite a later clipboard change")
    FakeClipboard.Reset()
    FakeClipboard.FailSend := true
    AssertThrows(() => FakeClipboard.PasteText("replacement"), Error)
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Rich = "format", "Paste failure must restore the clipboard")

    FakeClipboard.Reset()
    Assert(FakeClipboard.TransformSelection(StrUpper) = "SELECTED", "Transform must return the replacement")
    Assert(FakeClipboard.Pasted = "SELECTED" && FakeClipboard.Text = "original", "Transform must paste and preserve the clipboard")
    FakeClipboard.Reset()
    AssertThrows(() => FakeClipboard.TransformSelection(ChangeWindow), Error)
    Assert(FakeClipboard.Sends.Length = 1, "Transform must not paste into a different window")
    FakeClipboard.Reset()
    AssertThrows(() => FakeClipboard.TransformSelection((Text) => 1), TypeError)
    Assert(FakeClipboard.Sends.Length = 1, "Transform must not paste a non-string result")
    FakeClipboard.Reset()
    AssertThrows(() => FakeClipboard.TransformSelection(FailTransform), Error)
    Assert(FakeClipboard.Text = "original" && FakeClipboard.Sends.Length = 1,
        "A failed transformation must not paste or lose clipboard contents")
    FakeClipboard.Reset()
    AssertThrows(() => FakeClipboard.TransformSelection(StrUpper, , TimeSpan.FromMilliseconds(-1)), ValueError)
    Assert(FakeClipboard.Sends.Length = 0, "Invalid paste delay must fail before copying")
    AssertThrows(() => FakeClipboard.PasteText(1), TypeError)
    AssertThrows(() => FakeClipboard.PasteText("x", TimeSpan.FromMilliseconds(-1)), ValueError)

    FakeClipboard.Reset()
    FakeClipboard.Text := "`r`n`t  selected text `t`n"
    FakeClipboard.WrapText("From error log:", "code")
    Assert(FakeClipboard.Text = "selected text" && FakeClipboard.Pasted = "selected text" && FakeClipboard.Rich = "",
        "Wrapping must trim, replace, and paste the clipboard text")
    Assert(FakeClipboard.Sends.Length = 2 && FakeClipboard.Sends[1] = "From error log:{Enter}"
        && FakeClipboard.Sends[2] = "^v" && FakeClipboard.TextSends.Length = 1
        && FakeClipboard.TextSends[1] = "``````",
        "Wrapping must send the prefix, code marker, and paste")
    Assert(FakeClipboard.Sleeps.Length = 2 && FakeClipboard.Sleeps[1] = 100 && FakeClipboard.Sleeps[2] = 100,
        "Wrapping must wait before and after pasting")
    FakeClipboard.Reset()
    FakeClipboard.WrapText(, "quote")
    Assert(FakeClipboard.TextSends.Length = 1 && FakeClipboard.TextSends[1] = "> "
        && FakeClipboard.Sends.Length = 1 && FakeClipboard.Sends[1] = "^v",
        "Quote mode must send its marker without a prefix")
    FakeClipboard.Reset()
    FakeClipboard.WrapText()
    Assert(FakeClipboard.TextSends.Length = 0 && FakeClipboard.Sends.Length = 1
        && FakeClipboard.Pasted = "original", "Default wrapping must paste without a marker")
    FileAppend("String and clipboard checks passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
;@endregion Tests
