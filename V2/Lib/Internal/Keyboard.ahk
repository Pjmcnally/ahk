; Directives
#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\"
#Include "Time.ahk"
#Include "Timers.ahk"

class Keyboard {
    /**
     * @description `SendWait()`
     * Transmits keystrokes to the system using defined SendMode (SendInput by default).
     * Keys can either be transmitted in normal or literal mode.
     * @param {(String)} Keys
     * The keystrokes to send.
     * @param {(TimeSpan)} Wait
     * The time to wait after sending the keystrokes, as a TimeSpan object. Must be at least 25ms.
     * @param {(Boolean)} Literal
     * Whether to send the keystrokes literally. If `true`, the keystrokes will be sent as raw text.
     * If `false`, the keystrokes will be sent as normal. Some symbols have special meanings in normal mode and will be interpreted as such.
     * For example, `!` will be interpreted as the Alt key, `^` will be interpreted as the Control key, and `+` will be interpreted as the Shift key.
     */
    static SendWait(Keys, Wait, Literal := false) {
        if !(Keys is String)
            throw TypeError("Expected a String for 'Keys'", -1, Keys)
        if !(Wait is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Wait'", -1, Wait)
        if (Wait.TotalMilliseconds < 25)
            throw ValueError("Expected 'Wait' to be at least 25ms", -1, Wait)
        if !(Literal = true || Literal = false)
            throw TypeError("Expected a Boolean for 'Literal'", -1, Literal)

        if Literal {
            SendText(Keys)
        } else {
            Send(Keys)
        }

        Timers.SleepTimeSpan(Wait)
    }
}
