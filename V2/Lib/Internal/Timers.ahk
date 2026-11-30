; Directives
#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\"
#Include "Time.ahk"

class Timers {
    ; Stores active timer references keyed by Name so SetTimer(..., 0) always stops the exact object
    static ActiveTimers := Map()
    ; Stores active stop timer references (these are times to be cancelled after a specific duration) keyed by Name
    static ActiveStopTimers := Map()
    ; Stores active status tooltip timers keyed by slot number
    static StatusTooltipTimers := Map()

    ; Configurable slot and coordinates for the ToggleFunc status overlay (valid slots: 1–20)
    static StatusTooltipSlot := 20
    static StatusTooltipX := 0
    static StatusTooltipY := 0

    /**
     * Sleeps for the specified duration represented by a TimeSpan object.
     * @param {(TimeSpan)} Duration
     * The duration to sleep.
     */
    static SleepTimeSpan(Duration) {
        if !(Duration is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Duration'", -1, Duration)

        Sleep(Duration.TotalMilliseconds)
    }

    /**
     * Displays a countdown timer inside a ToolTip.
     * @param {(TimeSpan)} Duration
     * Total duration of the countdown as a TimeSpan.
     * @param {(String)} Message
     * Optional text to display alongside the timer. Default is "Time remaining: {}".
     * Make sure to include `{}` in the message where you want the remaining time to be displayed.
     * @param {(TimeSpan)} UpdateFrequency
     * The frequency at which the tooltip should be updated. Default is 1 second (1000ms).
     * @param {(Number)} ToolTip_x
     * The X-coordinate for the tooltip position. Default is 0.
     * @param {(Number)} ToolTip_y
     * The Y-coordinate for the tooltip position. Default is 0.
     * @param {(Function)} Callback
     * A function to call when the countdown reaches zero.
     * @param {(Number)} WhichToolTip
     * The specific tooltip number to display. Default is 1. Max value is 20,
     * If you are using two or more tooltips, make sure to assign different numbers to each.
     */
    static TooltipCountdown(
            Duration,
            Message := "Time remaining: {}",
            UpdateFrequency := TimeSpan.FromMilliseconds(1000),
            Wait := false,
            Callback := (*) => "",
            ToolTip_x := 0,
            ToolTip_y := 0,
            WhichToolTip := 1
    ) {
        if !(Duration is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Duration'", -1, Duration)
        if !(Message is String)
            throw TypeError("Expected a String for 'Message'", -1, Message)
        if !(UpdateFrequency is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'UpdateFrequency'", -1, UpdateFrequency)
        if (UpdateFrequency.TotalMilliseconds < 25)
            throw ValueError("Expected 'UpdateFrequency' to be at least 25ms", -1, UpdateFrequency)
        if !(Wait = true || Wait = false)
            throw TypeError("Expected a Boolean for 'Wait'", -1, Wait)
        if !(Callback is Func || Callback is Closure || Callback is BoundFunc)
            throw TypeError("Expected a Function for 'Callback'", -1, Callback)
        if (WhichToolTip < 1 || WhichToolTip > 20)
            throw ValueError("Expected 'WhichToolTip' to be between 1 and 20", -1, WhichToolTip)

        ; Calculate the exact target timestamp once
        endTime := A_TickCount + Duration.TotalMilliseconds
        finished := false

        UpdateTooltip() {
            remainingMs := endTime - A_TickCount

            if (remainingMs > 0) {
                remainingSpan := TimeSpan.FromMilliseconds(remainingMs)
                ToolTip(Format(Message, remainingSpan.ToString()), ToolTip_x, ToolTip_y, WhichToolTip)
            } else {
                ToolTip(, , , WhichToolTip)
                SetTimer(UpdateTooltip, 0)
                try Callback()
                finally finished := true
            }
        }

        SetTimer(UpdateTooltip, UpdateFrequency.TotalMilliseconds)
        UpdateTooltip()

        if Wait {
            while !finished
                Sleep(10)
        }
    }

    /**
     * Toggles a repeating timer on or off by name, or runs a one-shot timer if RepeatInterval is negative.
     * @param {(Function)} Function
     * Callable object (Func, Closure, BoundFunc, or object with Call).
     * @param {(String)} Name
     * Unique identifier for tracking and toggling the timer.
     * @param {(TimeSpan)} RepeatInterval
     * Repetition interval as a TimeSpan. Positive repeats every interval; negative runs once after a delay of the absolute value of the interval.
     * Default is 1000ms.
     * @param {(TimeSpan)} Duration
     * Optional maximum runtime as a TimeSpan. Automatically toggles when reached.
     * If omitted or TimeSpan.FromMilliseconds(0), the timer will run indefinitely until manually toggled.
     * @param {(Boolean)} Wait
     * If true, holds execution until the duration expires or the timer is manually toggled.
     * @param {(Boolean)} ShowTooltip
     * If false, omit this timer from the status tooltip. Default is true.
     * The setting applies when starting a timer; stopping it uses the original setting.
     * Example: Timers.ToggleFunc(MyFunction, "My timer", , , , false)
     */
    static ToggleFunc(Function, Name, RepeatInterval := TimeSpan.FromMilliseconds(1000), Duration := TimeSpan.FromMilliseconds(0), Wait := false, ShowTooltip := true) {
        if !HasMethod(Function, "Call")
            throw TypeError("Expected a callable object for 'Function'", -1, Function)
        if !(Name is String)
            throw TypeError("Expected a String for 'Name'", -1, Name)
        if !(RepeatInterval is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'RepeatInterval'", -1, RepeatInterval)
        if !(Duration is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Duration'", -1, Duration)
        if (Duration.TotalMilliseconds < 0)
            throw ValueError("Expected a non-negative 'Duration'", -1)
        if !(Wait = true || Wait = false)
            throw TypeError("Expected a Boolean for 'Wait'", -1, Wait)
        if !(ShowTooltip = true || ShowTooltip = false)
            throw TypeError("Expected a Boolean for 'ShowTooltip'", -1, ShowTooltip)

        ; If already running, stop both the main timer and any pending auto-stop timer
        if this.ActiveTimers.Has(Name) {
            this._StopTimer(Name)
            return
        }

        ; Repeating timer
        if (RepeatInterval.TotalMilliseconds > 0) {
            this.ActiveTimers[Name] := Function
            if ShowTooltip
                this.StatusTooltipTimers[Name] := true
            SetTimer(Function, RepeatInterval.TotalMilliseconds)
            SetTimer(() => Function(), -1) ; Run once immediately as a lambda function to prevent overriding the main timer

            ; Schedule automatic toggle if a positive Duration was provided
            if (Duration.TotalMilliseconds > 0) {
                stopFn := () => this._StopTimer(Name)
                this.ActiveStopTimers[Name] := stopFn
                SetTimer(stopFn, -Duration.TotalMilliseconds) ; SetTimer with a negative interval to run once after the specified duration
            }

            if ShowTooltip
                this._UpdateStatusTooltip()

            ; Block current thread while still allowing timers and hotkeys to interrupt
            if (Wait) {
                while this.ActiveTimers.Has(Name)
                    Sleep(10)
            }

        ; One-shot timer
        } else if (RepeatInterval.TotalMilliseconds < 0) {
            delay := Abs(RepeatInterval.TotalMilliseconds)
            SetTimer(Function, RepeatInterval.TotalMilliseconds)
            if ShowTooltip {
                ToolTip("Ran once: " . Name, this.StatusTooltipX, this.StatusTooltipY, this.StatusTooltipSlot)
                SetTimer(() => this._UpdateStatusTooltip(), -1500)
            }

            if (Wait)
                Sleep(delay)
        }
    }

    /**
     * Stops all active timers started via ToggleFunc and clears the status tooltip.
     */
    static StopAll() {
        for name, _ in this.ListAll()
            this._StopTimer(name)

        this._UpdateStatusTooltip()
    }

    /**
     * Returns a Map of names and types for all currently active timers.
     * @returns {(Map)}
     * Map of active timer names to their types ("Active", "ActiveStop").
     */
    static ListAll() {
        names := Map()
        for funcName in this.ActiveTimers
            names.Map(funcName, "Active")

        for funcName in this.ActiveStopTimers
            names.Map(funcName, "ActiveStop")

        return names
    }

    /**
     * Stops a specific timer by name.
     * @param {(String)} Name
     * The name of the timer to stop.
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
}
