;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Time.ahk"
#Include "%A_LineFile%\..\Validate.ahk"
;@endregion Includes

;@region Class CountdownClock
/**
 * Tracks active elapsed time and, optionally, the remaining time in a total duration.
 * Reuse one clock across countdowns to include time between steps.
 */
class CountdownClock {
    /**
     * Starts a clock with an optional total duration.
     * @param {TimeSpan|String} [TotalDuration=""] Non-negative total duration, or "" for elapsed time only.
     */
    __New(TotalDuration := "") {
        this.HasTotalDuration := TotalDuration != ""
        if (this.HasTotalDuration) {
            Validate.RequireTimeSpan(TotalDuration, "TotalDuration")
            Validate.RequireNumberNonNegative(TotalDuration.TotalMilliseconds, "TotalDuration")
            this.TotalMilliseconds := TotalDuration.TotalMilliseconds
        }
        this.StartTick := A_TickCount
        this.PausedMilliseconds := 0
        this.PausedAt := 0
        this.IsPaused := false
    }

    /**
     * Pauses or resumes the clock. Repeating the current state has no effect.
     * @param {Boolean} Paused True to pause; false to resume.
     */
    SetPaused(Paused) {
        Validate.RequireBoolean(Paused, "Paused")
        if (Paused = this.IsPaused)
            return
        now := A_TickCount
        if (Paused)
            this.PausedAt := now
        else
            this.PausedMilliseconds += now - this.PausedAt
        this.IsPaused := Paused
    }

    /**
     * Active time since the clock started, excluding paused time.
     * @type {Integer}
     */
    ElapsedMilliseconds => (this.IsPaused ? this.PausedAt : A_TickCount) - this.StartTick - this.PausedMilliseconds

    /**
     * Remaining total duration, clamped to zero. Throws if no total was supplied.
     * @type {TimeSpan}
     */
    TotalRemaining {
        get {
            if (!this.HasTotalDuration)
                throw Error("Countdown clock has no total duration.")
            return TimeSpan.FromMilliseconds(Max(0, this.TotalMilliseconds - this.ElapsedMilliseconds))
        }
    }
}
;@endregion Class CountdownClock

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

    ;@region Private Methods
    ; Tests override this wrapper to avoid opening a message box.
    static _ShowElapsed(Text) => MsgBox(Text)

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
    ;@endregion Private Methods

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
     * Calls a function and returns the elapsed duration.
     * @param {Callable} Callback Function to call.
     * @param {Any} Args* Arguments passed to the function.
     * @returns {TimeSpan} Elapsed duration.
     */
    static Measure(Callback, Args*) {
        Validate.RequireCallable(Callback, "Callback")
        start := A_TickCount
        Callback.Call(Args*)
        return TimeSpan.FromMilliseconds(A_TickCount - start)
    }

    /**
     * Calls a function with one argument and displays its elapsed time.
     * @param {Callable} Callback Function to call.
     * @param {Any} [Arg=""] Argument passed to the function.
     */
    static TimerWrapper(Callback, Arg := "") {
        duration := this.Measure(Callback, Arg)
        this._ShowElapsed(Format("{:02d}:{:02d}:{:02d}", Floor(duration.TotalHours), duration.Minutes, duration.Seconds))
    }

    /**
     * Displays a countdown timer inside a ToolTip.
     * @param {TimeSpan} Duration Total countdown duration as a {@link TimeSpan}.
     * @param {String|Callable} [Message="Time remaining: {}"] Tooltip template or callable returning one. The first {} is the step time; when Clock has a total, the second is the total time.
     * @param {TimeSpan} [UpdateFrequency=TimeSpan.FromMilliseconds(100)] Time between updates as a {@link TimeSpan}. Must be at least 25ms.
     * @param {Boolean} [Wait=false] Whether to wait until the countdown and callback finish.
     * @param {Callable} [Callback=(*) => ""] Callable invoked when the countdown completes or is cancelled.
     * @param {Integer} [ToolTip_x=0] Tooltip X-coordinate.
     * @param {Integer} [ToolTip_y=0] Tooltip Y-coordinate.
     * @param {Integer} [WhichToolTip=1] Tooltip slot from 1 to 20; use distinct slots for simultaneous tooltips.
     * @param {Callable} [CancelCheck=(*) => false] Callable that returns true if the countdown should be cancelled.
     * @param {Callable} [PauseCheck=(*) => false] Callable that returns true if the countdown should be paused.
     * @param {String} [TimeFormat=""] Optional TimeSpan format for the displayed remaining time; "" uses the default.
     * @param {Callable} [OnUpdate=(*) => ""] Callable receiving the displayed tooltip text after each update.
     * @param {CountdownClock|String} [Clock=""] Optional shared clock with a total duration. Set its pause state between countdowns and reuse it across steps.
     * The clock follows PauseCheck during each countdown; update it at pause/resume transitions for precise timing.
     * If `Wait` is true and the countdown is cancelled, throws an Error with message "CountdownCancelled".
     * If an update or callback fails, the countdown stops. With `Wait` true, the error is thrown to the caller.
     * @example
     * Timers.TooltipCountdown(TimeSpan.FromSeconds(3)) ; Shows a tooltip countdown for 3 seconds, then clears it.
     * clock := CountdownClock(TimeSpan.FromMinutes(10))
     * Timers.TooltipCountdown(TimeSpan.FromMinutes(1), "Step: {}, total: {}", , true, , , , , , , , , clock)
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
        PauseCheck := (*) => false,
        TimeFormat := "",
        OnUpdate := (*) => "",
        Clock := ""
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
        Validate.RequireString(TimeFormat, "TimeFormat")
        Validate.RequireCallable(OnUpdate, "OnUpdate")
        if (Clock = "")
            Clock := CountdownClock()
        else
            Validate.RequireType(Clock, CountdownClock, "Clock")

        endTime := Clock.ElapsedMilliseconds + Duration.TotalMilliseconds
        finished := false
        wasCancelled := false
        failure := ""

        UpdateTooltip() {
            try {
                ; Check for cancellation first
                if (CancelCheck()) {
                    wasCancelled := true
                    ToolTip(, , , WhichToolTip)
                    SetTimer(UpdateTooltip, 0)
                    try Callback()
                    finally finished := true
                    return
                }

                Clock.SetPaused(PauseCheck())
                if (Clock.IsPaused)
                    return

                remainingMs := endTime - Clock.ElapsedMilliseconds

                if (remainingMs > 0) {
                    remainingSpan := TimeSpan.FromMilliseconds(remainingMs)
                    ; Evaluate dynamically if Message is a function, otherwise use the string
                    currentTemplate := HasMethod(Message, "Call") ? Message() : Message
                    Validate.RequireString(currentTemplate, "Message()")
                    if (Clock.HasTotalDuration)
                        tooltipText := Format(currentTemplate, remainingSpan.ToString(TimeFormat), Clock.TotalRemaining.ToString(TimeFormat))
                    else
                        tooltipText := Format(currentTemplate, remainingSpan.ToString(TimeFormat))
                    ToolTip(tooltipText, ToolTip_x, ToolTip_y, WhichToolTip)
                    OnUpdate(tooltipText)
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
     * @param {TimeSpan} [Duration=TimeSpan.FromMilliseconds(0)] Maximum repeating timer runtime from the initial callback as a {@link TimeSpan}; 0 means no automatic stop. Must not exceed 4294967295ms. A callback already running is not interrupted.
     * @param {Boolean} [Wait=false] Whether to wait until the repeating timer stops or the one-shot callback finishes or is cancelled.
     * @param {Boolean} [ShowTooltip=true] Whether to show this timer's status; the starting setting also applies when stopping.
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
}
;@endregion Class Timers
