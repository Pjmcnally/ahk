; Directives
#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\"
#Include "Time.ahk"

class Timers {
     ; Stores active timer references keyed by Name so SetTimer(..., 0) always stops the exact object
    static ActiveTimers := Map()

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
    static TooltipCountdown(Duration, Message := "Time remaining: {}", UpdateFrequency := TimeSpan.FromMilliseconds(1000), ToolTip_x := 0, ToolTip_y := 0, Callback := (*) => "", WhichToolTip := 1) {
        if !(Duration is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Duration'", -1, Duration)
        if !(UpdateFrequency is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'UpdateFrequency'", -1, UpdateFrequency)
        if (UpdateFrequency.TotalMilliseconds < 25)
            throw ValueError("Expected 'UpdateFrequency' to be at least 25ms", -1, UpdateFrequency)
        if (WhichToolTip < 1 || WhichToolTip > 20)
            throw ValueError("Expected 'WhichToolTip' to be between 1 and 20", -1, WhichToolTip)

        ; Calculate the exact target timestamp once
        endTime := A_TickCount + Duration.TotalMilliseconds

        UpdateTooltip() {
            remainingMs := endTime - A_TickCount

            if (remainingMs > 0) {
                ; Construct a fresh TimeSpan from the true remaining milliseconds
                remainingSpan := TimeSpan.FromMilliseconds(remainingMs)
                ToolTip(Format(Message, remainingSpan.ToString()), ToolTip_x, ToolTip_y, WhichToolTip)
            } else {
                ToolTip(, , , WhichToolTip)
                SetTimer(UpdateTooltip, 0)
                Callback()
            }
        }

        UpdateTooltip()
        SetTimer(UpdateTooltip, UpdateFrequency.TotalMilliseconds)
    }

    /**
     * Toggles a repeating timer on or off by name, or runs a one-shot timer if duration is negative.
     * @param {(Function)} Function
     * Callable object (Func, Closure, BoundFunc, or object with Call).
     * @param {(String)} Name
     * Unique identifier for tracking and toggling the timer.
     * @param {(TimeSpan)} Timer
     * Interval as a TimeSpan. Positive repeats; negative runs once. Default is 1000ms.
     * @param {(Number)} priority
     * Timer thread priority. Default is 0.
     */
    static ToggleFunc(Function, Name, Timer := TimeSpan.FromMilliseconds(1000), priority := 0) {
        if !HasMethod(Function, "Call")
            throw TypeError("Expected a callable object for 'Function'", -1, Function)
        if !(Timer is TimeSpan)
            throw TypeError("Expected a TimeSpan for 'Timer'", -1, Timer)

        ; If already running, stop using the stored function reference
        if this.ActiveTimers.Has(Name) {
            SetTimer(this.ActiveTimers[Name], 0)
            this.ActiveTimers.Delete(Name)
            this._UpdateStatusTooltip()
            return
        }

        ; SetTimer with a positive duration will repeat the function at the specified interval (ms).
        if (Timer.TotalMilliseconds > 0) {
            this.ActiveTimers[Name] := Function
            SetTimer(Function, Timer.TotalMilliseconds, priority)
            this._UpdateStatusTooltip()
            SetTimer(() => Function(), -1, priority) ; Distinct object -> runs once immediately without overwriting the repeating timer
        ; SetTimer with a negative duration will run the function once after the specified interval (ms).
        } else if (Timer.TotalMilliseconds < 0) {
            SetTimer(Function, Timer.TotalMilliseconds, priority)
            ToolTip("Ran once: " . Name, this.StatusTooltipX, this.StatusTooltipY, this.StatusTooltipSlot)
            SetTimer(() => this._UpdateStatusTooltip(), -1500)
        }
    }

    /**
     * Stops all active timers started via ToggleFunc and clears the status tooltip.
     * @returns {(Number)} The number of timers that were stopped.
     */
    static StopAll() {
        stoppedCount := this.ActiveTimers.Count
        if (stoppedCount = 0)
            return 0

        for _, funcRef in this.ActiveTimers
            SetTimer(funcRef, 0)

        this.ActiveTimers.Clear()
        this._UpdateStatusTooltip()
        return stoppedCount
    }

    /**
     * Returns an Array of names for all currently active timers.
     * @returns {(Array)} List of active timer names.
     */
    static ListAll() {
        names := []
        for funcName in this.ActiveTimers
            names.Push(funcName)
        return names
    }

    static _UpdateStatusTooltip() {
        if (this.ActiveTimers.Count = 0) {
            ToolTip(, , , this.StatusTooltipSlot)
            return
        }

        runningList := ""
        for funcName in this.ActiveTimers
            runningList .= (runningList ? "`n" : "") . "Running: " . funcName

        ToolTip(runningList, this.StatusTooltipX, this.StatusTooltipY, this.StatusTooltipSlot)
    }
}
