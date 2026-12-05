;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Time.ahk"
#Include "Validate.ahk"
;@endregion Includes

;@region Class Timers
class Timers {
    ;@region TimerState
    ; Stores active timer references keyed by Name so SetTimer(..., 0) always stops the exact object
    static ActiveTimers := Map()
    ; Stores auto-stop timer references keyed by Name
    static ActiveStopTimers := Map()
    ; Stores names of active timers included in the status tooltip
    static StatusTooltipTimers := Map()

    ; Configurable slot and coordinates for the ToggleFunc status overlay (valid slots: 1–20)
    static StatusTooltipSlot := 20
    static StatusTooltipX := 0
    static StatusTooltipY := 0
    ;@endregion TimerState

    ;@region TimerFunctions
    /**
     * Sleeps for the specified duration represented by a TimeSpan object.
     * @param {TimeSpan} Duration The duration to sleep as a {@link TimeSpan}.
     */
    static SleepTimeSpan(Duration) {
        Validate.RequireTimeSpan(Duration, "Duration")

        Sleep(Duration.TotalMilliseconds)
    }

    /**
     * Displays a countdown timer inside a ToolTip.
     * @param {TimeSpan} Duration Total countdown duration as a {@link TimeSpan}.
     * @param {String|Callable} [Message] Tooltip template string or a callable returning the template string containing {} for the remaining time.
     * @param {TimeSpan} [UpdateFrequency] Time between updates as a {@link TimeSpan}. Must be at least 25ms. Default is 100ms.
     * @param {Boolean} [Wait] Whether to wait until the countdown and callback finish. Default is false.
     * @param {Callable} [Callback] Callable invoked when the countdown completes or is cancelled. Default is (*) => "".
     * @param {Integer} [ToolTip_x] Tooltip X-coordinate. Default is 0.
     * @param {Integer} [ToolTip_y] Tooltip Y-coordinate. Default is 0.
     * @param {Integer} [WhichToolTip] Tooltip slot from 1 to 20; use distinct slots for simultaneous tooltips. Default is 1.
     * @param {Callable} [CancelCheck] Callable that returns true if the countdown should be cancelled. Default is (*) => false.
     * @param {Callable} [PauseCheck] Callable that returns true if the countdown should be paused. Default is (*) => false.
     * If `Wait` is true and the countdown is cancelled, throws an Error with message "CountdownCancelled".
     * If an update or callback fails, the countdown stops. With `Wait` true, the error is thrown to the caller.
     * @example
     * Timers.TooltipCountdown(TimeSpan.FromSeconds(3)) ; Shows a tooltip countdown for 3 seconds, then clears it.
     */
        static TooltipCountdown(
            Duration,
            Message := "Time remaining: {}",
            UpdateFrequency := TimeSpan.FromMilliseconds(100),
            Wait := false,
            Callback := (*) => "",
            ToolTip_x := 0,
            ToolTip_y := 0,
            WhichToolTip := 1,
            CancelCheck := (*) => false,
            PauseCheck := (*) => false
    ) {
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireTypeOrCallable(Message, String, "Message")
        Validate.RequireTimeSpan(UpdateFrequency, "UpdateFrequency")
        Validate.RequireNumberGreaterOrEqual(UpdateFrequency.TotalMilliseconds, 25, "UpdateFrequency")
        Validate.RequireBoolean(Wait, "Wait")
        Validate.RequireCallable(Callback, "Callback")
        Validate.RequireInteger(ToolTip_x, "ToolTip_x")
        Validate.RequireInteger(ToolTip_y, "ToolTip_y")
        Validate.RequireInteger(WhichToolTip, "WhichToolTip")
        Validate.RequireNumberRange(WhichToolTip, 1, 20, "WhichToolTip")
        Validate.RequireCallable(CancelCheck, "CancelCheck")
        Validate.RequireCallable(PauseCheck, "PauseCheck")

        endTime := A_TickCount + Duration.TotalMilliseconds
        lastTick := A_TickCount
        finished := false
        wasCancelled := false
        failure := ""

        UpdateTooltip() {
            try {
                now := A_TickCount
                elapsedSinceLastTick := now - lastTick
                lastTick := now

                ; Check for cancellation first
                if (CancelCheck()) {
                    wasCancelled := true
                    ToolTip(, , , WhichToolTip)
                    SetTimer(UpdateTooltip, 0)
                    try Callback()
                    finally finished := true
                    return
                }

                ; If paused, push endTime forward by the elapsed time so the countdown freezes
                if (PauseCheck()) {
                    endTime += elapsedSinceLastTick
                    return
                }

                remainingMs := endTime - now

                if (remainingMs > 0) {
                    remainingSpan := TimeSpan.FromMilliseconds(remainingMs)
                    ; Evaluate dynamically if Message is a function, otherwise use the string
                    currentTemplate := HasMethod(Message, "Call") ? Message() : Message
                    Validate.RequireString(currentTemplate, "Message()")
                    ToolTip(Format(currentTemplate, remainingSpan.ToString()), ToolTip_x, ToolTip_y, WhichToolTip)
                } else {
                    ToolTip(, , , WhichToolTip)
                    SetTimer(UpdateTooltip, 0)
                    try Callback()
                    finally finished := true
                }
            } catch as err {
                failure := err
                SetTimer(UpdateTooltip, 0)
                ToolTip(, , , WhichToolTip)
                finished := true
                if !Wait
                    throw
            }
        }

        SetTimer(UpdateTooltip, UpdateFrequency.TotalMilliseconds)
        UpdateTooltip()

        if Wait {
            while !finished
                Sleep(10)
            if (failure)
                throw failure
            if (wasCancelled)
                throw Error("CountdownCancelled")
        }
    }

    /**
     * Toggles a repeating timer on or off by name, or runs a one-shot timer if RepeatInterval is negative.
     * Named one-shot timers remain tracked until they run and can be cancelled by calling this method with the same name or by using {@link Timers.StopAll}.
     * @param {Callable} Function Callable object (Func, Closure, BoundFunc, or object with Call).
     * @param {String} Name Unique identifier for tracking and toggling the timer.
     * @param {TimeSpan} RepeatInterval The repeat interval as a {@link TimeSpan}. Positive repeats. Negative runs once after the absolute delay. Its absolute value must not exceed 4294967295ms.
     * @param {TimeSpan} [Duration] Maximum repeating timer runtime from the initial callback as a {@link TimeSpan}; 0 means no automatic stop. Must not exceed 4294967295ms. A callback already running is not interrupted. Default is 0ms.
     * @param {Boolean} [Wait] Whether to wait until the repeating timer stops or the one-shot callback finishes or is cancelled. Default is false.
     * @param {Boolean} [ShowTooltip] Whether to show this timer's status; the starting setting also applies when stopping. Default is true.
     * @example
     * Timers.ToggleFunc(MyFunction, "My timer", TimeSpan.FromMilliseconds(100), , , false) ; Starts without showing the status tooltip.
     * Timers.ToggleFunc(MyFunction, "My timer", TimeSpan.FromMilliseconds(100), , , false) ; Calling again with the same name stops it.
     */
    static ToggleFunc(Function, Name, RepeatInterval, Duration := TimeSpan.FromMilliseconds(0), Wait := false, ShowTooltip := true) {
        Validate.RequireCallable(Function, "Function")
        Validate.RequireString(Name, "Name")
        Validate.RequireTimeSpan(RepeatInterval, "RepeatInterval")
        Validate.RequireNumberNonZero(RepeatInterval.TotalMilliseconds, "RepeatInterval")
        Validate.RequireNumberLessOrEqual(Abs(RepeatInterval.TotalMilliseconds), 4294967295, "RepeatInterval")
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireNumberNonNegative(Duration.TotalMilliseconds, "Duration")
        Validate.RequireNumberLessOrEqual(Duration.TotalMilliseconds, 4294967295, "Duration")
        Validate.RequireBoolean(Wait, "Wait")
        Validate.RequireBoolean(ShowTooltip, "ShowTooltip")

        ; If already running, stop both the main timer and any pending auto-stop timer
        if this.ActiveTimers.Has(Name) {
            this._StopTimer(Name)
            return
        }

        ; Repeating timer
        if (RepeatInterval.TotalMilliseconds > 0) {
            timerFn := (*) => Function()
            this.ActiveTimers[Name] := timerFn
            if ShowTooltip
                this.StatusTooltipTimers[Name] := true
            try {
                if (Duration.TotalMilliseconds > 0) {
                    stopFn := () => this._StopTimer(Name)
                    this.ActiveStopTimers[Name] := stopFn
                    SetTimer(stopFn, -Duration.TotalMilliseconds)
                }
                Function() ; Run once immediately
                if (this.ActiveTimers.Has(Name) && this.ActiveTimers[Name] = timerFn)
                    SetTimer(timerFn, RepeatInterval.TotalMilliseconds)
            } catch {
                if (this.ActiveTimers.Has(Name) && this.ActiveTimers[Name] = timerFn)
                    this._StopTimer(Name)
                throw
            }

            if (!this.ActiveTimers.Has(Name) || this.ActiveTimers[Name] != timerFn)
                return

            if ShowTooltip
                this._UpdateStatusTooltip()

            ; Block current thread while still allowing timers and hotkeys to interrupt
            if (Wait) {
                while (this.ActiveTimers.Has(Name) && this.ActiveTimers[Name] = timerFn)
                    Sleep(10)
            }

        ; One-shot timer
        } else if (RepeatInterval.TotalMilliseconds < 0) {
            started := false
            finished := false
            oneShotFn := (*) => this._RunOneShot(Function, Name, &started, &finished)
            this.ActiveTimers[Name] := oneShotFn
            try SetTimer(oneShotFn, RepeatInterval.TotalMilliseconds)
            catch {
                this.ActiveTimers.Delete(Name)
                throw
            }
            if ShowTooltip {
                ToolTip("Scheduled once: " . Name, this.StatusTooltipX, this.StatusTooltipY, this.StatusTooltipSlot)
                SetTimer(() => this._UpdateStatusTooltip(), -1500)
            }

            if (Wait) {
                while (!finished && (started || (this.ActiveTimers.Has(Name) && this.ActiveTimers[Name] = oneShotFn)))
                    Sleep(10)
            }
        }
    }

    /**
     * Stops all active timers started via ToggleFunc and clears the status tooltip.
     */
    static StopAll() {
        for name, _ in this.ListAll()
            this._StopTimer(name)
    }

    /**
     * Returns a Map of names and types for all currently active timers.
     * @returns {Map} A map from timer names to their status: "Active", "Active (Auto-Stop)", or "ActiveStop".
     * @example Timers.ListAll() ; -> Map("Example timer", "Active")
     */
    static ListAll() {
        names := Map()
        for funcName in this.ActiveTimers
            names[funcName] := this.ActiveStopTimers.Has(funcName) ? "Active (Auto-Stop)" : "Active"

        for funcName in this.ActiveStopTimers {
            if !names.Has(funcName)
                names[funcName] := "ActiveStop"
        }

        return names
    }

    ;@endregion TimerFunctions

    ;@region InternalHelpers
    /**
     * Removes a one-shot timer from tracking before running its callback.
     * @param {Callable} Function The callback to run.
     * @param {String} Name The timer name to remove from tracking.
     * @param {VarRef} Started Receives true when the callback starts.
     * @param {VarRef} Finished Receives true when the callback finishes.
     */
    static _RunOneShot(Function, Name, &Started, &Finished) {
        Started := true
        this._StopTimer(Name)
        try Function()
        finally Finished := true
    }

    /**
     * Stops a specific timer by name.
     * @param {String} Name The name of the timer to stop.
     */
    static _StopTimer(Name) {
        showTooltip := this.StatusTooltipTimers.Has(Name)
        if this.ActiveTimers.Has(Name) {
            SetTimer(this.ActiveTimers[Name], 0)
            this.ActiveTimers.Delete(Name)
        }
        if showTooltip
            this.StatusTooltipTimers.Delete(Name)
        if this.ActiveStopTimers.Has(Name) {
            SetTimer(this.ActiveStopTimers[Name], 0)
            this.ActiveStopTimers.Delete(Name)
        }
        if showTooltip
            this._UpdateStatusTooltip()
    }

    /**
     * Updates or clears the status tooltip based on visible active timers.
     */
    static _UpdateStatusTooltip() {
        if (this.StatusTooltipTimers.Count = 0) {
            ToolTip(, , , this.StatusTooltipSlot)
            return
        }

        runningList := ""
        for funcName in this.StatusTooltipTimers
            runningList .= (runningList ? "`n" : "") . "Running: " . funcName

        ToolTip(runningList, this.StatusTooltipX, this.StatusTooltipY, this.StatusTooltipSlot)
    }
    ;@endregion InternalHelpers
}
;@endregion Class Timers
