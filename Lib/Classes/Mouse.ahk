;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Time.ahk"
#include "%A_LineFile%\..\Timers.ahk"
#include "%A_LineFile%\..\Validate.ahk"
;@endregion Includes

;@region Class Mouse
class Mouse {
    ;@region Private Methods
    ; Tests override these wrappers to avoid mouse input and delays.
    static _GetPosition(&X, &Y) => MouseGetPos(&X, &Y)
    static _Move(X, Y) => MouseMove(X, Y, 0)
    static _Click(Options) => Click(Options)
    static _Sleep(Milliseconds) => Sleep(Milliseconds)

    /**
     * Internal method for performing fast clicks. Not intended to be called directly. Use `ToggleFastClick()` instead.
     * @param {TimeSpan} Wait The time to wait after performing the click as a {@link TimeSpan}. Must be at least 25ms.
     * @param {Boolean} DisableOnMove Whether to disable fast clicking when the mouse is moved.
     * @param {Number} AllowedPositionVariance The maximum allowed movement in pixels before terminating the process. Must be greater than 0. Only used when DisableOnMove is set to true.
     * @param {Number} StartX The initial x-coordinate of the mouse.
     * @param {Number} StartY The initial y-coordinate of the mouse.
     * @param {String} Window The window to check before clicking. If window is not active, the process will be terminated.
     */
    static _FastClick(Wait, DisableOnMove, AllowedPositionVariance, StartX, StartY, Window) {
        ; Since this is a private function, we assume that the input parameters have already been validated by the public method that calls this function.

        ; Continue clicking only if the specified window is active
        continueClicking := WinActive(Window)

        ; If disableOnMove is enabled, check if the mouse is still within the allowed variance from the starting position.
        if (continueClicking && DisableOnMove) {
            MouseGetPos(&currentX, &currentY)
            continueClicking := (
                abs(currentX - StartX) <= AllowedPositionVariance &&
                abs(currentY - StartY) <= AllowedPositionVariance
            )
        }

        ; If continueClicking is still true after the checks, perform the click. Otherwise, toggle fast clicking off.
        if (continueClicking) {
            ToolTip("Clicking")

            ; Do 3 part click (Down, Sleep, Up) to ensure the click registers. A single Click command may not register in some applications.
            Click("Down")
            Timers.SleepTimeSpan(TimeSpan.FromMilliseconds(10))
            Click("Up")
        } else {
            this.ToggleFastClick(Wait, DisableOnMove, AllowedPositionVariance)
        }
    }
    ;@endregion Private Methods

    /**
     * Clicks at the specified coordinates and returns the pointer to its original position.
     * Coordinates use the current mouse coordinate mode.
     * @param {Integer} X Destination x-coordinate.
     * @param {Integer} Y Destination y-coordinate.
     * @param {Any} [Speed=0] Retained for V1 compatibility; movement is always immediate.
     */
    static ClickAndReturn(X, Y, Speed := 0) {
        Validate.RequireInteger(X, "X")
        Validate.RequireInteger(Y, "Y")
        this._GetPosition(&originalX, &originalY)
        try {
            this._Move(X, Y)
            this._Click("Down")
            try this._Sleep(10)
            finally this._Click("Up")
        } finally {
            this._Move(originalX, originalY)
        }
    }

    /**
     * Moves the mouse, clicks x times and waits for the specified amount of time.
     * @param {Number} X The x-coordinate to move the mouse to.
     * @param {Number} Y The y-coordinate to move the mouse to.
     * @param {Number} ClickCount The number of clicks to perform. 0 will move the mouse without clicking.
     * @param {TimeSpan} Wait The time to wait after performing the clicks, as a {@link TimeSpan} object. Must be at least 25ms.
     * @param {String} [Options=""] Additional options for the click, such as "Right" for a right-click. {@link https://www.autohotkey.com/docs/v2/commands/Click.htm|Click Options}
     * @example
     * Mouse.ClickWait(100, 200, 1, TimeSpan.FromMilliseconds(100)) ; Moves, clicks once, then waits 100ms.
     * Mouse.ClickWait(100, 200, 2, TimeSpan.FromMilliseconds(200), "Right") ; Moves, right-clicks twice, then waits 200ms.
     */
    static ClickWait(X, Y, ClickCount, Wait, Options := "") {
        ; Validate input types and values
        Validate.RequireInteger(X, "X")
        Validate.RequireInteger(Y, "Y")
        Validate.RequireInteger(ClickCount, "ClickCount")
        Validate.RequireNumberNonNegative(ClickCount, "ClickCount")
        Validate.RequireTimeSpan(Wait, "Wait")
        Validate.RequireNumberGreaterOrEqual(Wait.TotalMilliseconds, 25, "Wait")
        Validate.RequireString(Options, "Options")

        Click(X, Y, ClickCount, Options)
        Timers.SleepTimeSpan(Wait)
    }

    /**
     * Toggles fast clicking on or off.
     * @param {TimeSpan} [Wait=TimeSpan.FromMilliseconds(100)] The delay between clicks as a {@link TimeSpan}. Must be at least 25ms.
     * @param {Boolean} [DisableOnMove=false] Whether to disable fast clicking when the mouse is moved.
     * @param {Number} [AllowedPositionVariance=100] The maximum allowed movement in pixels before terminating the process. Must be greater than 0. Only used when DisableOnMove is set to true.
     * @example
     * Mouse.ToggleFastClick() ; Toggles fast clicking using the default 100ms interval.
     * Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(50)) ; Toggles fast clicking using a 50ms interval.
     * Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(50), true) ; Also disables clicking if the mouse moves.
     * Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(50), true, 50) ; Uses a 50px movement tolerance.
     */
    static ToggleFastClick(Wait := TimeSpan.FromMilliseconds(100), DisableOnMove := false, AllowedPositionVariance := 100) {
        ; Create static variables to track state and timer
        static active
        static fastClickTimer

        Validate.RequireTimeSpan(Wait, "Wait")
        Validate.RequireNumberGreaterOrEqual(Wait.TotalMilliseconds, 25, "Wait")
        Validate.RequireBoolean(DisableOnMove, "DisableOnMove")
        Validate.RequireNumberPositive(AllowedPositionVariance, "AllowedPositionVariance")

        ; Instantiate active only on first invocation of the method
        if (!IsSet(active)) {
            active := false
        }

        ; Toggle to new state
        active := !active

        ; Create effect of new state.
        if (active) {
            Click() ; Click immediately on activation to avoid initial delay
            MouseGetPos(&startX, &startY, &window)
            fastClickTimer := ObjBindMethod(this, "_FastClick", Wait, DisableOnMove, AllowedPositionVariance, startX, startY, window)
            SetTimer(fastClickTimer, Wait.TotalMilliseconds)
        } else {
            SetTimer(fastClickTimer, 0)
            ToolTip()
        }
    }
}
;@endregion Class Mouse
