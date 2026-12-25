;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Time.ahk"
#Include "%A_LineFile%\..\Timers.ahk"
#Include "%A_LineFile%\..\Validate.ahk"
;@endregion Includes

;@region Class Keyboard
class Keyboard {
    ;@region Private Methods
    ; Tests override these wrappers to avoid sending keys and waiting.
    static _Send(Keys, Literal) {
        if Literal
            SendText(Keys)
        else
            Send(Keys)
    }

    static _Sleep(Wait) => Timers.SleepTimeSpan(Wait)
    ;@endregion Private Methods

    /**
     * Transmits keystrokes to the system using defined SendMode (SendInput by default).
     * Keys can either be transmitted in normal or literal mode.
     * @param {String} Keys The keystrokes to send.
     * @param {TimeSpan} Wait The time to wait after sending the keystrokes as a {@link TimeSpan}. Must be at least 25ms.
     * @param {Boolean} Literal Whether to send the keystrokes literally. If `true`, the keystrokes will be sent as raw text.
     * If `false`, the keystrokes will be sent as normal. Some symbols have special meanings in normal mode and will be interpreted as such.
     * For example, `!` will be interpreted as the Alt key, `^` will be interpreted as the Control key, and `+` will be interpreted as the Shift key.
     * @example
     * Keyboard.SendWait("Hello World", TimeSpan.FromMilliseconds(100)) ; Sends the keystrokes, then waits 100ms.
     * Keyboard.SendWait("!^+{Enter}", TimeSpan.FromMilliseconds(50), true) ; Sends the characters literally, then waits 50ms.
     */
    static SendWait(Keys, Wait, Literal := false) {
        Validate.RequireString(Keys, "Keys")
        Validate.RequireTimeSpan(Wait, "Wait")
        Validate.RequireNumberGreaterOrEqual(Wait.TotalMilliseconds, 25, "Wait")
        Validate.RequireBoolean(Literal, "Literal")

        this._Send(Keys, Literal)
        this._Sleep(Wait)
    }

    /**
     * Sends each line followed by Enter, waiting after each send.
     * @param {Object} Lines Enumerable containing strings to send in order.
     * @param {TimeSpan} [Wait=TimeSpan.Zero] Non-negative delay after each send.
     * @param {Boolean} [Literal=false] Whether to send each line as literal text.
     */
    static SendLines(Lines, Wait := TimeSpan.Zero, Literal := false) {
        Validate.RequireTimeSpan(Wait, "Wait")
        Validate.RequireNumberNonNegative(Wait.TotalMilliseconds, "Wait")
        Validate.RequireBoolean(Literal, "Literal")
        for index, line in Lines {
            Validate.RequireString(line, "line")
            this._Send(line, Literal)
            this._Sleep(Wait)
            this._Send("{Enter}", false)
            this._Sleep(Wait)
        }
    }
}
;@endregion Class Keyboard
