;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Time.ahk"
#Include "%A_LineFile%\..\Validate.ahk"
;@endregion Includes

;@region Class Clipboard
/**
 * Provides text clipboard and selected-text operations.
 * Temporary operations preserve available clipboard formats unless another change is detected.
 * ClipboardAll may omit formats that Windows cannot retrieve.
 * @example Clipboard.TransformSelection(StrUpper)
 */
class Clipboard {
    static _Busy := false

    ;@region Private Methods
    ; Tests override these wrappers to avoid changing the clipboard or sending keys.
    static _Snapshot() => ClipboardAll()
    static _ReadText() => A_Clipboard
    static _WriteClipboard(Value) => A_Clipboard := Value
    static _Send(Keys) => Send(Keys)
    static _SendText(Text) => SendText(Text)
    static _WaitForText(Seconds) => ClipWait(Seconds)
    static _Sleep(Milliseconds) => Sleep(Milliseconds)
    static _ActiveWindow() => WinExist("A")

    static _SequenceNumber() {
        sequenceNumber := DllCall("User32\GetClipboardSequenceNumber", "UInt")
        if !sequenceNumber
            throw Error("Could not read the clipboard sequence number.")
        return sequenceNumber
    }

    static _BeginOperation() {
        previousCritical := Critical(true)
        try {
            if this._Busy
                throw Error("Another temporary clipboard operation is already in progress.")
            this._Busy := true
        } finally {
            Critical(previousCritical)
        }
    }

    static _EndOperation() {
        this._Busy := false
    }
    ;@endregion Private Methods

    /**
     * Gets clipboard contents as text. Windows may convert copied files to paths.
     * @returns {String} Clipboard text, or "" if it cannot be expressed as text.
     */
    static GetText() => this._ReadText()

    /**
     * Replaces the clipboard with plain text.
     * @param {String} Text Text to place on the clipboard.
     */
    static SetText(Text) {
        Validate.RequireString(Text, "Text")
        this._WriteClipboard(Text)
    }

    /**
     * Clears the clipboard.
     */
    static Clear() => this._WriteClipboard("")

    /**
     * Copies the active selection and returns it as text.
     * Throws TimeoutError if no text arrives before the timeout.
     * @param {Boolean} [PreserveClipboard=true] Restore previous clipboard contents when safe.
     * @param {TimeSpan} [Timeout=TimeSpan.FromSeconds(2)] Maximum time to wait for text; must be positive.
     * @returns {String} The copied text.
     */
    static GetSelectedText(PreserveClipboard := true, Timeout := TimeSpan.FromSeconds(2)) {
        if !this.TryGetSelectedText(&text, PreserveClipboard, Timeout)
            throw TimeoutError("No selected text was copied before the clipboard timeout.")
        return text
    }

    /**
     * Attempts to copy the active selection as text.
     * If another clipboard change is detected after copying, it is not overwritten.
     * @param {VarRef} Text Receives copied text, or "" on timeout.
     * @param {Boolean} [PreserveClipboard=true] Restore previous clipboard contents when safe.
     * @param {TimeSpan} [Timeout=TimeSpan.FromSeconds(2)] Maximum time to wait for text; must be positive.
     * @returns {Boolean} True if text arrived; false on timeout.
     */
    static TryGetSelectedText(&Text, PreserveClipboard := true, Timeout := TimeSpan.FromSeconds(2)) {
        Validate.RequireBoolean(PreserveClipboard, "PreserveClipboard")
        Validate.RequireTimeSpan(Timeout, "Timeout")
        Validate.RequireNumberPositive(Timeout.TotalMilliseconds, "Timeout.TotalMilliseconds")
        Text := ""
        this._BeginOperation()
        try {
            saved := PreserveClipboard ? this._Snapshot() : ""
            changed := false
            sequence := 0
            try {
                this._WriteClipboard("")
                changed := true
                if PreserveClipboard
                    sequence := this._SequenceNumber()
                this._Send("^c")
                if !this._WaitForText(Timeout.TotalSeconds)
                    return false
                Text := this._ReadText()
                if PreserveClipboard
                    sequence := this._SequenceNumber()
                return true
            } finally {
                if (PreserveClipboard && changed && this._SequenceNumber() = sequence)
                    this._WriteClipboard(saved)
            }
        } finally {
            this._EndOperation()
        }
    }

    /**
     * Pastes text into the active window and restores the previous clipboard when safe.
     * The delay gives the target application time to read the clipboard; it cannot confirm a paste.
     * @param {String} Text Text to paste.
     * @param {TimeSpan} [Delay=TimeSpan.FromMilliseconds(100)] Wait after sending Ctrl+V; must be non-negative.
     */
    static PasteText(Text, Delay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireString(Text, "Text")
        Validate.RequireTimeSpan(Delay, "Delay")
        Validate.RequireNumberNonNegative(Delay.TotalMilliseconds, "Delay.TotalMilliseconds")
        this._BeginOperation()
        try {
            saved := this._Snapshot()
            changed := false
            sequence := 0
            try {
                this._WriteClipboard(Text)
                changed := true
                sequence := this._SequenceNumber()
                this._Send("^v")
                this._Sleep(Delay.TotalMilliseconds)
            } finally {
                if (changed && this._SequenceNumber() = sequence)
                    this._WriteClipboard(saved)
            }
        } finally {
            this._EndOperation()
        }
    }

    /**
     * Optionally sends a prefix, then trims and pastes clipboard text.
     * The trimmed text replaces the clipboard contents.
     * @param {String} [Pretext=""] Keys to send before the clipboard, followed by Enter.
     * @param {String} [Mode=""] Set to "code" or "quote" to insert a marker.
     */
    static WrapText(Pretext := "", Mode := "") {
        if Pretext
            this._Send(Pretext "{Enter}")
        if (Mode = "code")
            this._SendText("``````")
        else if (Mode = "quote")
            this._SendText("> ")

        this.SetText(Trim(this.GetText(), "`r`n`t "))
        this._Sleep(100)
        this._Send("^v")
        this._Sleep(100)
    }

    /**
     * Transforms the active selection with a callable and pastes its string result.
     * Refuses to paste if the active window changes during the transformation.
     * @param {Function} Transform Callable accepting selected text and returning a string.
     * @param {TimeSpan} [Timeout=TimeSpan.FromSeconds(2)] Maximum time to wait for copied text.
     * @param {TimeSpan} [PasteDelay=TimeSpan.FromMilliseconds(100)] Wait after sending Ctrl+V.
     * @returns {String} The text sent for pasting.
     */
    static TransformSelection(Transform, Timeout := TimeSpan.FromSeconds(2), PasteDelay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireCallable(Transform, "Transform")
        Validate.RequireTimeSpan(Timeout, "Timeout")
        Validate.RequireNumberPositive(Timeout.TotalMilliseconds, "Timeout.TotalMilliseconds")
        Validate.RequireTimeSpan(PasteDelay, "PasteDelay")
        Validate.RequireNumberNonNegative(PasteDelay.TotalMilliseconds, "PasteDelay.TotalMilliseconds")
        window := this._ActiveWindow()
        if !window
            throw Error("There is no active window for the selected text.")
        text := this.GetSelectedText(true, Timeout)
        result := Transform.Call(text)
        Validate.RequireString(result, "Transform result")
        if (this._ActiveWindow() != window)
            throw Error("The active window changed before the transformed text could be pasted.")
        this.PasteText(result, PasteDelay)
        return result
    }
}
;@endregion Class Clipboard
