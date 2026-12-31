;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Keyboard.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Mouse.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Time.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Timers.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Validate.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Extensions\Array.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Extensions\String.ahk"
;@endregion Includes

; TODO: Move hotkeys near the GameData section of the file

;@region Scaling & Steps
class Scale {
    ; Takes (BaseMs, Mult) and returns ScaledMs
    static None := (ms, mult) => ms
    static Mult := (ms, mult) => ms * mult
    static Root := (ms, mult) => ms * Sqrt(mult)
    static Log := (ms, mult) => ms * (1 + Log(mult))
    static Exp := (ms, mult) => ms * (mult ** 2)
}

class AutomationStep {
    /**
     * Wraps an action with duration scaling and optional upper bounds.
     * @param {Function} Action Callable taking (Duration: TimeSpan) as its parameter.
     * @param {TimeSpan} BaseDuration Base duration before scaling.
     * @param {Function} [ScalingFunc=Scale.None] Scaling formula taking (ms, mult).
     * @param {TimeSpan|String} [DurationMax=""] Optional hard upper limit as a TimeSpan.
     * @param {String} [Name=""] Optional label for debugging/estimation.
     */
    __New(Action, BaseDuration, ScalingFunc := Scale.None, DurationMax := "", Name := "") {
        Validate.RequireCallable(Action, "Action")
        Validate.RequireTimeSpan(BaseDuration, "BaseDuration")
        Validate.RequireNumberGreaterOrEqual(BaseDuration.TotalMilliseconds, 0, "BaseDuration")
        Validate.RequireCallable(ScalingFunc, "ScalingFunc")
        if (DurationMax != "") {
            Validate.RequireTimeSpan(DurationMax, "DurationMax")
            Validate.RequireNumberGreaterOrEqual(DurationMax.TotalMilliseconds, BaseDuration.TotalMilliseconds, "DurationMax")
        }

        this.Action := Action
        this.BaseDuration := BaseDuration
        this.ScalingFunc := ScalingFunc
        this.DurationMax := DurationMax
        this.Name := Name
    }

    /**
     * Calculates the final TimeSpan using the provided DurationMult.
     * @param {Number} DurationMult Multiplier (must be >= 1).
     * @returns {TimeSpan}
     */
    GetScaledDuration(DurationMult) {
        Validate.RequireNumberGreaterOrEqual(DurationMult, 1, "DurationMult")

        scaledMs := (this.ScalingFunc)(this.BaseDuration.TotalMilliseconds, DurationMult)

        if (this.DurationMax != "")
            scaledMs := Min(scaledMs, this.DurationMax.TotalMilliseconds)

        return TimeSpan.FromMilliseconds(Round(scaledMs))
    }

    /**
     * Executes the action with its scaled duration.
     * @param {Number} DurationMult Multiplier (must be >= 1).
     */
    Execute(DurationMult) {
        finalDuration := this.GetScaledDuration(DurationMult)
        (this.Action)(finalDuration)
    }
}
;@endregion Scaling & Steps

;@region Class IdleWizard
class IdleWizard {
    static WindowTitle := "ahk_exe IdleWizard.exe"
    static IsRunning := false
    static IsCancelled := false
    static IsPaused => this.PlanClock != "" && this.PlanClock.IsPaused
    static ClearPopups := false
    static DurationMult := 1
    static TooltipTimeFormat := "d'd' hh:mm:ss"
    static PlanClock := ""
    static PlanTooltip := ""
    static LastTooltip := ""
    static IsCountdownActive := false
    static InputLockCount := 0 ; AutoBuyAndUpgrade sends nothing while this is above 0
    static PopupClickInterval := TimeSpan.FromSeconds(1)
    static PopupSettleDelay := TimeSpan.FromMilliseconds(250) ; Time for the game to process a popup click
    static LastPopupClickTick := 0
    static SaveFolder := EnvGet("USERPROFILE") "\AppData\LocalLow\TwoWizards\IdleWizard" ; Has one subfolder per user
    static SaveReaderScript := A_LineFile "\..\Read-IdleWizardSave.ps1"

    ;@region GameData
    /**
     * Game data organized by class.
     * Phases map names to an AutomationStep or an Array of AutomationSteps.
     * Plans map names to ordered arrays of phase names.
     */
    static GameData := {
        Archon: {
            Phases: {
                Exile: AutomationStep((dur) => this.Exile(dur), TimeSpan.FromMilliseconds(250), Scale.None, , "Exile"),
                SelectCharacter: AutomationStep((dur) => this.SelectCharacter(1400, 215, dur, , 16), TimeSpan.FromSeconds(10), Scale.None, , "Select Character"), ; Hero 16 = Archon
                SelectPsychicCacophony: AutomationStep((dur) => this.SelectPet(1850, 400, dur), TimeSpan.FromSeconds(1), Scale.None, , "Select Pet"),
                GatherVoidMana: AutomationStep((dur) => this.GatherVoidMana(dur), TimeSpan.FromSeconds(2), Scale.Log, TimeSpan.FromSeconds(30), "Gather Void Mana"),
                ActivateWeapon: AutomationStep((dur) => this.ActivateWeapon(dur), TimeSpan.FromMilliseconds(100), Scale.None, , "Activate Weapon"),
                ;@format array_style: collapse
                QuickRotation: this.BuildQuickRotation([1, 2, 3, 4, 5, 6, 7, 8], TimeSpan.FromSeconds(5), Scale.None, "Phase = [Quick cycle]"),
                ;@format array_style: expand
                BuildUp: [
                    AutomationStep((dur) => this.UseSet("1", dur, "Phase = [Startup]"), TimeSpan.FromMinutes(1), Scale.Log),
                    AutomationStep((dur) => this.UseSet("2", dur, "Phase = [Counterspell]"), TimeSpan.FromMinutes(1), Scale.Log),
                    AutomationStep((dur) => this.UseSet("3", dur, "Phase = [BuildUp w/SoulStealer]"), TimeSpan.FromMinutes(2), Scale.Mult),
                    AutomationStep((dur) => this.UseSet("4", dur, "Phase = [BuildUp w/Debilitate]"), TimeSpan.FromMinutes(8), Scale.Mult)
                ],
                PreBurst: [
                    AutomationStep((dur) => this.UseSet("6", dur, "Phase = [PreBurst - Charge Weapon]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => this.UseSet("7", dur, "Phase = [PreBurst - Void Mana]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => this.UseSet("8", dur, "Phase = [PreBurst - Burst]"), TimeSpan.FromSeconds(10), Scale.None)
                ],
                PetXp: [
                    AutomationStep((dur) => this.UseSet("5", dur, "Phase = [PetXp]"), TimeSpan.FromMinutes(4), Scale.Log)
                ],
                Burst: [
                    AutomationStep((dur) => this.UseSet("6", dur, "Phase = [Burst - Charge Weapon]"), TimeSpan.FromSeconds(10), Scale.None),
                    AutomationStep((dur) => this.UseSet("7", dur, "Phase = [Burst - Void Mana]"), TimeSpan.FromSeconds(30), Scale.None),
                    AutomationStep((dur) => this.UseSet("8", dur, "Phase = [Burst - Burst]"), TimeSpan.FromSeconds(30), Scale.None)
                ],
                FixMana: [
                    AutomationStep((dur) => this.UseSet("3", dur, "Phase = [Quick mana fix]"), TimeSpan.FromSeconds(10), Scale.None)
                ]
            },
            Plans: {
                FullWithSs: [
                    "Exile",
                    "SelectCharacter",
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullWithPc: [
                    "Exile",
                    "SelectCharacter",
                    "QuickRotation",
                    "SelectPsychicCacophony",
                    "FixMana",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullFracturedSs: [
                    "Exile",
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullFracturedPc: [
                    "Exile",
                    "QuickRotation",
                    "SelectPsychicCacophony",
                    "FixMana",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                FullNoExile: [
                    "QuickRotation",
                    "BuildUp",
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                BurstWithPetXp: [
                    "PreBurst",
                    "PetXp",
                    "Burst"
                ],
                Burst: [
                    "Burst"
                ]
            }
        }
    }
    ;@endregion GameData

    ;@region HelperFunctions
    ; Tests override these wrappers to avoid sending input.
    static _SendKey(Keys) => SendEvent(Keys)
    static _ClickPopup() => Click(1875, 1275) ; Arbitrary location to clear trial completion popups

    /**
     * Stops AutoBuyAndUpgrade from interfering with an input sequence until UnlockInput is called.
     * Calls may be nested. Always pair with UnlockInput in a try/finally block.
     */
    static LockInput() {
        this.InputLockCount += 1

        ; Don't start the sequence while the game may still be handling a popup click
        remaining := this.PopupSettleDelay.TotalMilliseconds - (A_TickCount - this.LastPopupClickTick)
        if (remaining > 0)
            Sleep(remaining)
    }

    /**
     * Releases one LockInput call.
     */
    static UnlockInput() {
        this.InputLockCount -= 1
    }

    /**
     * Clicks to clear a trial popup, unless a mouse button is physically held down.
     */
    static ClearPopup() {
        if (GetKeyState("LButton", "P") || GetKeyState("RButton", "P"))
            return

        this._ClickPopup()
        this.LastPopupClickTick := A_TickCount
    }

    /**
     * Toggles pausing the running plan and updates the tooltip.
     * @example IdleWizard.TogglePause()
     */
    static TogglePause() {
        if (!this.IsRunning || this.PlanClock = "")
            return

        this.PlanClock.SetPaused(!this.IsPaused)
        if (this.IsPaused) {
            ToolTip("IdleWizard: PAUSED (Press Ctrl+Alt+p to resume)`n" this.LastTooltip, 0, 0, 1)
        } else {
            ToolTip(this.LastTooltip, 0, 0, 1)
        }
    }

    /**
     * Toggles the ClearPopups flag.
     * While ClearPopups is true, the script will attempt to clear trial popups by clicking an arbitrary location.
     * @example IdleWizard.ToggleClearPopups()
     */
    static ToggleClearPopups() {
        this.ClearPopups := !this.ClearPopups
    }

    /**
     * Signals the running plan to abort immediately.
     * @example IdleWizard.StopPlan()
     */
    static StopPlan() {
        if (!this.IsRunning)
            return
        this.IsCancelled := true
    }

    /**
     * Builds a sequential list of AutomationStep objects for the specified sets.
     * @param {Integer[]} Sets Set numbers to include.
     * @param {TimeSpan} Duration Duration for each set as a {@link TimeSpan}.
     * @param {Function} ScalingFunc Scaling function. Modifies scaling of duration multiplier.
     * @param {String} [MessagePrefix=""] Optional message prefix.
     * @returns {AutomationStep[]}
     * @example IdleWizard.BuildQuickRotation([1, 2, 3], TimeSpan.FromSeconds(10), Scale.None, 'Phase = [Quick Rotation]')
     */
    static BuildQuickRotation(Sets, Duration, ScalingFunc := Scale.None, MessagePrefix := "") {
        Validate.RequireType(Sets, Array, "Sets")
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireCallable(ScalingFunc, "ScalingFunc")
        Validate.RequireString(MessagePrefix, "MessagePrefix")

        steps := []
        for _, value in Sets {
            value := String(value)
            action := ((k, prefix, dur) => this.UseSet(k, dur, prefix)).Bind(value, MessagePrefix)
            steps.Push(AutomationStep(action, Duration, ScalingFunc, , "QuickRotation Set " value))
        }
        return steps
    }

    /**
     * Calculates the total estimated runtime for a plan given a DurationMult.
     * @param {String} Class The class containing the plan.
     * @param {String} PlanName The name of the plan to estimate.
     * @param {Number} DurationMult Multiplier applied to each step.
     * @returns {TimeSpan}
     */
    static EstimatePlanDuration(Class, PlanName, DurationMult) {
        totalMs := 0
        for _, phaseName in this.GameData.%Class%.Plans.%PlanName% {
            phase := this.GameData.%Class%.Phases.%phaseName%
            if (phase is Array) {
                for _, step in phase
                    totalMs += step.GetScaledDuration(DurationMult).TotalMilliseconds
            } else if (phase is AutomationStep) {
                totalMs += phase.GetScaledDuration(DurationMult).TotalMilliseconds
            }
        }
        return TimeSpan.FromMilliseconds(totalMs)
    }

    /**
     * Adds the estimated time remaining in the current plan cycle to a tooltip.
     * The estimate excludes paused time and is reset for each repeat.
     * @param {String} Message Tooltip text to extend.
     * @returns {String} The message with plan time when a plan is running; otherwise the original message.
     */
    static GetPlanTooltip(Message) {
        if (!this.IsRunning)
            return Message

        return Message " , Plan time remaining: [" this.PlanClock.TotalRemaining.ToString(this.TooltipTimeFormat) "]"
    }

    /**
     * Updates the plan tooltip between step countdowns when the plan is running and unpaused.
     */
    static UpdatePlanTooltip() {
        if (this.IsRunning && !this.IsPaused && !this.IsCountdownActive) {
            this.LastTooltip := this.GetPlanTooltip(this.PlanTooltip)
            ToolTip(this.LastTooltip, 0, 0, 1)
        }
    }

    /**
     * Waits while the plan is paused, unless it is cancelled.
     */
    static WaitWhilePaused() {
        while (this.IsPaused && !this.IsCancelled)
            Sleep(50)
    }

    /**
     * Runs AutoBuyAndUpgrade on a timer for the specified duration while showing a tooltip countdown.
     * @param {TimeSpan} Duration How long to run the countdown as a {@link TimeSpan}.
     * @param {String} Message Tooltip message template containing {} for the remaining time.
     * @example IdleWizard.RunWithAutoBuy(TimeSpan.FromMinutes(5), 'Running AutoBuy for 5 minutes')
     */
    static RunWithAutoBuy(Duration, Message) {
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireString(Message, "Message")

        toggleAutoBuy := () => Timers.ToggleFunc(
            () => this.AutoBuyAndUpgrade(),
            "AutoBuyAndUpgrade",
            TimeSpan.FromMilliseconds(100),
            , , false
        )
        ; Leave AutoBuy alone if it was already started manually; toggling would switch it off
        startedHere := !Timers.ActiveTimers.Has("AutoBuyAndUpgrade")
        if (startedHere)
            toggleAutoBuy()
        stopAutoBuy := () => (startedHere && Timers.ActiveTimers.Has("AutoBuyAndUpgrade")) ? toggleAutoBuy() : ""

        ; Dynamic message supplier evaluated on every tooltip tick
        getMessage := () => (
            Message (this.IsRunning ? " , Plan time remaining: [{}]" : "")
            " , ClearPopups = [" String.FromBool(this.ClearPopups) "]"
        )

        this.IsCountdownActive := true
        try {
            Timers.TooltipCountdown(
                Duration,
                getMessage,
                ,
                true,
                stopAutoBuy,
                ,
                ,
                ,
                () => this.IsCancelled,
                () => this.IsPaused,
                this.TooltipTimeFormat,
                (text) => this.LastTooltip := text,
                this.IsRunning ? this.PlanClock : ""
            )
        } finally {
            this.IsCountdownActive := false
        }
    }
    ;@endregion HelperFunctions

    ;@region SaveFunctions
    /**
     * Returns the path of the most recently written save file.
     * @returns {String}
     */
    static FindSaveFile() {
        newestPath := ""
        newestTime := ""
        Loop Files, this.SaveFolder "\*", "D" {
            path := A_LoopFileFullPath "\save.dat"
            if FileExist(path) && (newestPath = "" || FileGetTime(path) > newestTime) {
                newestPath := path
                newestTime := FileGetTime(path)
            }
        }
        if (newestPath = "")
            throw TargetError("Idle Wizard save file not found.")
        return newestPath
    }

    /**
     * Presses Enter to make the game save, then waits for the save file to change.
     * @param {TimeSpan} [Timeout=TimeSpan.FromSeconds(5)] How long to wait for the save.
     * @throws {TargetError} If Idle Wizard is not the active window.
     * @throws {TimeoutError} If the save file does not change in time.
     */
    static ForceSave(Timeout := TimeSpan.FromSeconds(5)) {
        Validate.RequireTimeSpan(Timeout, "Timeout")
        if !WinActive(this.WindowTitle)
            throw TargetError("Idle Wizard must be active to save.")

        path := this.FindSaveFile()
        before := FileGetTime(path)
        ; File times have 1s resolution, so a second write within the same second would look unchanged
        while (before = A_Now)
            Sleep(50)

        this.LockInput()
        try this._SendKey("{Enter}")
        finally this.UnlockInput()

        startTick := A_TickCount
        while (FileGetTime(path) = before) {
            if (A_TickCount - startTick > Timeout.TotalMilliseconds)
                throw TimeoutError("Idle Wizard did not save.")
            Sleep(50)
        }
    }

    /**
     * Reads top-level fields from the save file without locking it. Call ForceSave first for current values.
     * Large numbers are returned as their exponent only and arrays as comma separated strings.
     * @param {String[]} Fields Field names, such as "Hero" or "Mana".
     * @param {String} [Path=""] Save file to read; defaults to the newest save.
     * @returns {Map} Field names mapped to values.
     * @example IdleWizard.ReadSave(["Hero", "Mana"])["Mana"] ; -> 1230
     */
    static ReadSave(Fields, Path := "") {
        Validate.RequireType(Fields, Array, "Fields")
        Validate.RequireString(Path, "Path")
        if (Path = "")
            Path := this.FindSaveFile()

        outFile := A_Temp "\IdleWizardSave_" A_ScriptHwnd ".txt"
        command := Format('powershell.exe -NoProfile -NonInteractive -File "{}" -Path "{}" -Fields "{}" -OutFile "{}"',
            this.SaveReaderScript, Path, Fields.Join(","), outFile)
        try {
            if RunWait(command, , "Hide")
                throw Error("Could not read the Idle Wizard save.", -1, Path)

            values := Map()
            Loop Parse, FileRead(outFile, "UTF-8"), "`n", "`r" {
                if (A_LoopField = "")
                    continue
                pair := StrSplit(A_LoopField, "=", , 2)
                values[pair[1]] := IsNumber(pair[2]) ? Number(pair[2]) : pair[2]
            }
            return values
        } finally {
            if FileExist(outFile)
                FileDelete(outFile)
        }
    }
    ;@endregion SaveFunctions

    ;@region GameFunctions
    /**
     * Alternates sending 'b' and '{Up}' while Idle Wizard is focused and unpaused.
     * While ClearPopups is true, also clicks to clear popups at most once per PopupClickInterval.
     * Does nothing while input is locked by another sequence.
     * @example IdleWizard.AutoBuyAndUpgrade()
     */
    static AutoBuyAndUpgrade() {
        static step := 0

        ; Pause sending if you Alt-Tab away from Idle Wizard or pause the script
        if (!WinActive(this.WindowTitle) || this.IsPaused || this.InputLockCount > 0)
            return

        ; If any keys are being held down (probably because I'm trying to enter a hotkey) don't type.
        if (GetKeyState("Shift", "P") || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P") || GetKeyState("q", "P"))
            return

        ; Keep hotkeys from starting halfway through; they are buffered until this finishes
        previousCritical := Critical("On")
        try {
            step := Mod(step + 1, 2)
            if (step = 0) {
                this._SendKey("b")
            } else {
                this._SendKey("{Up}")
                if (this.ClearPopups && A_TickCount - this.LastPopupClickTick >= this.PopupClickInterval.TotalMilliseconds)
                    this.ClearPopup()
            }
        } finally {
            Critical(previousCritical)
        }
    }


    /**
     * Clicks on the void entities to gather void mana.
     * @param {TimeSpan} duration The duration to gather void mana as a {@link TimeSpan}.
     * @param {TimeSpan} [Delay=TimeSpan.FromMilliseconds(100)] The delay between clicks as a {@link TimeSpan}.
     */
    static GatherVoidMana(Duration, Delay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireNumberGreaterOrEqual(Duration.TotalMilliseconds, 25, "Duration")
        Validate.RequireTimeSpan(Delay, "Delay")
        Validate.RequireNumberGreaterOrEqual(Delay.TotalMilliseconds, 25, "Delay")

        Timers.TooltipCountdown(Duration, "Phase = [Gather Void Mana], Time remaining: [{}]")

        this.LockInput()
        try {
            startTime := A_TickCount
            ; Click on void entities to gather void mana
            Loop {
                if (this.IsCancelled)
                    break
                Mouse.ClickWait(855, 605, 2, Delay) ; Double click the first one to clear trial popup.
                Mouse.ClickWait(1080, 460, 1, Delay)
                Mouse.ClickWait(1400, 460, 1, Delay)
                Mouse.ClickWait(1605, 660, 1, Delay)
            } until (A_TickCount - startTime > Duration.TotalMilliseconds)
        } finally {
            this.UnlockInput()
        }
    }

    /**
     * Double-clicks the weapon control.
     * @param {TimeSpan} [Delay=TimeSpan.FromMilliseconds(100)] Delay after the click; must be at least 25ms.
     */
    static ActivateWeapon(Delay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireTimeSpan(Delay, "Delay")
        Validate.RequireNumberGreaterOrEqual(Delay.TotalMilliseconds, 25, "Delay")

        this.LockInput()
        try Mouse.ClickWait(1695, 1275, 2, Delay)
        finally this.UnlockInput()
    }

    /**
     * Handles the Exile phase by sending the appropriate key and clicking the necessary buttons.
     * @param {TimeSpan} [Delay=TimeSpan.FromMilliseconds(250)] The delay between actions as a {@link TimeSpan}.
     * @example
     * IdleWizard.Exile(TimeSpan.FromMilliseconds(250))
     * IdleWizard.Exile()
     */
    static Exile(Delay := TimeSpan.FromMilliseconds(250)) {
        Validate.RequireTimeSpan(Delay, "Delay")

        this.LockInput()
        try {
            Keyboard.SendWait("e", Delay) ; Bring up "Exile" Screen
            Mouse.ClickWait(400, 900, 1, Delay) ; Click "Exile" button
            Mouse.ClickWait(985, 905, 1, Delay) ; Click "Accept" on bottom possible location
            Mouse.ClickWait(985, 890, 1, Delay) ; Click "Accept" on bottom possible location
            Mouse.ClickWait(985, 836, 1, Delay) ; Click "Accept" on top possible location
        } finally {
            this.UnlockInput()
        }
    }

    /**
     * Handles the selection of any actor. Called by SelectPet and SelectCharacter methods.
     * @param {Array<{X: Integer, Y: Integer, Option?: Any}>} Sequence An array of coordinate objects.
     * @param {TimeSpan} SelectDelay Delay to wait for character to level before selecting as a {@link TimeSpan}.
     * @param {TimeSpan} ClickDelay The delay between clicks as a {@link TimeSpan}.
     * @example
     * IdleWizard.SelectActor([{X: 100, Y: 200}], TimeSpan.FromSeconds(10), TimeSpan.FromMilliseconds(500))
     * IdleWizard.SelectActor([{X: 100, Y: 200, Option: "Right"}, {X: 150, Y: 250}], TimeSpan.FromSeconds(10), TimeSpan.FromMilliseconds(500))
     */
    static SelectActor(Sequence, SelectDelay, ClickDelay) {
        Validate.RequireType(Sequence, Array, "Sequence")
        Validate.RequireTimeSpan(SelectDelay, "SelectDelay")
        Validate.RequireTimeSpan(ClickDelay, "ClickDelay")

        this.RunWithAutoBuy(SelectDelay, "Phase = [Select Actor], Step time remaining: [{}]")
        this.ClickSequence(Sequence, ClickDelay)
    }

    /**
     * Clicks each entry of a sequence in order with input locked. See SelectActor for the parameters.
     */
    static ClickSequence(Sequence, ClickDelay) {
        this.LockInput()
        try {
            ; Clear any waiting popup now, since none can be cleared once the menu is open
            if (this.ClearPopups) {
                this.ClearPopup()
                Timers.SleepTimeSpan(this.PopupSettleDelay)
            }

            for _, coords in Sequence {
                ; TODO: Add a Validate.ObjectHasProperties method to check for required properties
                if !(coords.HasProp("X") && coords.HasProp("Y"))
                    throw ValueError("Each sequence object must have 'X' and 'Y' properties.")
                Validate.RequireInteger(coords.X, "coords.X")
                Validate.RequireInteger(coords.Y, "coords.Y")

                if (coords.HasProp("Option")) {
                    Mouse.ClickWait(coords.X, coords.Y, 1, ClickDelay, coords.Option)
                } else {
                    Mouse.ClickWait(coords.X, coords.Y, 1, ClickDelay)
                }
            }
        } finally {
            this.UnlockInput()
        }
    }

    /**
     * Handles the Character Select phase by clicking through a sequence of coordinates.
     * @param {Integer} X The X coordinate.
     * @param {Integer} Y The Y coordinate.
     * @param {TimeSpan} [SelectDelay=TimeSpan.FromSeconds(10)] Delay to wait for character to level before selecting as a {@link TimeSpan}.
     * @param {TimeSpan} [ClickDelay=TimeSpan.FromMilliseconds(500)] The delay between clicks as a {@link TimeSpan}.
     * @param {Integer|String} [HeroId=""] Save file `Hero` value to verify; "" skips the check.
     * If the check fails the clicks are retried once.
     * @throws {Error} If the wrong character is still selected after the retry.
     * @example
     * IdleWizard.SelectCharacter(100, 200, TimeSpan.FromSeconds(10), TimeSpan.FromMilliseconds(500))
     */
    static SelectCharacter(X, Y, SelectDelay := TimeSpan.FromSeconds(10), ClickDelay := TimeSpan.FromMilliseconds(500), HeroId := "") {
        Validate.RequireInteger(X, "X")
        Validate.RequireInteger(Y, "Y")
        Validate.RequireTimeSpan(SelectDelay, "SelectDelay")
        Validate.RequireTimeSpan(ClickDelay, "ClickDelay")

        ; TODO add Object for all character select coordinates so that only the name need be passed in.
        newSequence := [
            { ; Right Click Character portrait to bring up character select menu
                X: 1275,
                Y: 135,
                Option: "Right"
            },
            { ; Click the specified character coordinates
                X: X,
                Y: Y
            },
            { ; Click Confirm button to finalize character selection
                X: 750,
                Y: 1275
            }
        ]

        this.SelectActor(newSequence, SelectDelay, ClickDelay)
        if (HeroId = "" || this.IsHeroSelected(HeroId) || this.IsCancelled)
            return

        this.ClickSequence(newSequence, ClickDelay)
        if !this.IsHeroSelected(HeroId)
            throw Error("Character selection failed after a retry. Expected Hero " HeroId ".")
    }

    /**
     * Saves the game and checks which character is selected.
     * @param {Integer} HeroId Expected save file `Hero` value.
     * @returns {Boolean}
     */
    static IsHeroSelected(HeroId) {
        this.ForceSave()
        return this.ReadSave([
            "Hero"
        ])["Hero"] = HeroId
    }

    /**
     * Handles the Pet Select phase by clicking through a sequence of coordinates.
     * @param {Integer} X The X coordinate.
     * @param {Integer} Y The Y coordinate.
     * @param {TimeSpan} [SelectDelay=TimeSpan.FromSeconds(10)] Delay to wait for character to level before selecting as a {@link TimeSpan}.
     * @param {TimeSpan} [ClickDelay=TimeSpan.FromMilliseconds(500)] The delay between clicks as a {@link TimeSpan}.
     * @example
     * IdleWizard.SelectPet(100, 200, TimeSpan.FromSeconds(10), TimeSpan.FromMilliseconds(500))
     */
    static SelectPet(X, Y, SelectDelay := TimeSpan.FromSeconds(10), ClickDelay := TimeSpan.FromMilliseconds(500)) {
        Validate.RequireInteger(X, "X")
        Validate.RequireInteger(Y, "Y")
        Validate.RequireTimeSpan(SelectDelay, "SelectDelay")
        Validate.RequireTimeSpan(ClickDelay, "ClickDelay")

        ; TODO add Object for all pet select coordinates so that only the name need be passed in.
        newSequence := [
            { ; Right Click Pet portrait to bring up pet select menu
                X: 1500,
                Y: 95,
                Option: "Right"
            },
            { ; Select desired pet
                X: X,
                Y: Y
            },
            { ; Click Confirm button to finalize pet selection
                X: 1000,
                Y: 1212
            }
        ]

        this.SelectActor(newSequence, SelectDelay, ClickDelay)
    }

    /**
     * Selects a set of equipment and spells by sending the appropriate key combination.
     * @param {String} Key The key corresponding to the set.
     * @param {TimeSpan} [Wait=TimeSpan.FromMilliseconds(50)] Delay between key presses as a {@link TimeSpan}.
     * @example
     * IdleWizard.SelectSet("1", TimeSpan.FromMilliseconds(50))
     * IdleWizard.SelectSet("2")
     */
    static SelectSet(Key, Wait := TimeSpan.FromMilliseconds(50)) {
        Validate.RequireString(Key, "Key")
        Validate.RequireTimeSpan(Wait, "Wait")
        Validate.RequireNumberNonNegative(Wait.TotalMilliseconds, "Wait")

        this.LockInput()
        try {
            Keyboard.SendWait('{q down}', Wait)
            Keyboard.SendWait(Key, Wait)
            Keyboard.SendWait('{q up}', Wait)
        } finally {
            this.UnlockInput()
        }
    }

    /**
     * Uses a set of equipment and spells for a specified duration.
     * @param {String} Key The key corresponding to the set.
     * @param {TimeSpan} Duration The duration to use the set as a {@link TimeSpan}.
     * @param {String} [MessagePrefix=""] Message prefix to display while using the set.
     * @example
     * IdleWizard.UseSet("1", TimeSpan.FromMinutes(5), "Phase = [5m]")
     * IdleWizard.UseSet("2", TimeSpan.FromMinutes(10))
     */
    static UseSet(Key, Duration, MessagePrefix := "") {
        Validate.RequireString(Key, "Key")
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireString(MessagePrefix, "MessagePrefix")
        Validate.RequireNumberNonNegative(Duration.TotalMilliseconds, "Duration")

        parts := []
        if (MessagePrefix != "") {
            parts.Push(MessagePrefix)
        }
        parts.Push(Format("Set=[{}]", Key))
        parts.Push("Step time remaining: [{}]")
        message := parts.Join(", ")

        this.SelectSet(Key)
        this.RunWithAutoBuy(Duration, message)
    }

    /**
     * Executes a specified plan for a given class.
     * @param {String} Class The class to execute the plan for.
     * @param {String} PlanName The name of the plan to execute.
     * @param {Number} DurationMult Multiplier for the duration of each step in the plan.
     * @param {Boolean} [ClearPopups=false] Whether to click to clear popups during execution.
     * @param {Boolean} [Repeat=true] Whether to repeat the plan after it completes.
     * @example
     * IdleWizard.ExecutePlan("Mage", "QuickRotation", 1)
     * IdleWizard.ExecutePlan("Warrior", "FullRotation", 2, true)
     * IdleWizard.ExecutePlan("Rogue", "StealthRotation", 1, true, false)
     */
    static ExecutePlan(Class, PlanName, DurationMult, ClearPopups := false, Repeat := true) {
        Validate.RequireString(Class, "Class")
        Validate.RequireString(PlanName, "PlanName")
        Validate.RequireNumberGreaterOrEqual(DurationMult, 1, "DurationMult")
        Validate.RequireBoolean(ClearPopups, "ClearPopups")
        Validate.RequireBoolean(Repeat, "Repeat")
        if !(this.GameData.HasProp(Class))
            throw ValueError("Invalid Class specified.", -1, Class)
        if !(this.GameData.%Class%.Plans.HasProp(PlanName))
            throw ValueError("Invalid PlanName specified.", -1, PlanName)
        if !WinActive(this.WindowTitle) {
            if WinExist(this.WindowTitle)
                WinActivate(this.WindowTitle)
            else
                throw TargetError("Idle Wizard window not found.")
        }
        if (this.IsRunning) {
            ToolTip("A plan is already running!")
            SetTimer(() => ToolTip(), -2000)
            return
        }

        this.IsRunning := true
        this.IsCancelled := false
        this.DurationMult := DurationMult
        this.ClearPopups := ClearPopups
        this.LastTooltip := ""

        updatePlanTooltip := ObjBindMethod(this, "UpdatePlanTooltip")
        try {
            est := this.EstimatePlanDuration(Class, PlanName, DurationMult)
            this.PlanTooltip := Format("Plan = [{}], Class = [{}]", PlanName, Class)
            loop {
                this.WaitWhilePaused()
                if (this.IsCancelled)
                    break
                this.PlanClock := CountdownClock(est)
                SetTimer(updatePlanTooltip, 100)
                this.UpdatePlanTooltip()
                for _, phaseName in this.GameData.%Class%.Plans.%PlanName% {
                    this.WaitWhilePaused()
                    if (this.IsCancelled)
                        break 2

                    phase := this.GameData.%Class%.Phases.%phaseName%

                    if (phase is Array) {
                        for _, step in phase {
                            this.WaitWhilePaused()
                            if (this.IsCancelled)
                                break 3
                            step.Execute(this.DurationMult)
                        }
                    } else if (phase is AutomationStep) {
                        phase.Execute(this.DurationMult)
                    } else {
                        throw TypeError("Invalid phase entry in GameData for: " phaseName)
                    }
                }
            } until (!Repeat || this.IsCancelled)
        } catch Error as err {
            if (err.Message != "CountdownCancelled")
                throw err ; Re-throw real errors so real bugs are not silently swallowed
        } finally {
            SetTimer(updatePlanTooltip, 0)
            this.IsRunning := false
            this.IsCancelled := false
            this.IsCountdownActive := false
            this.PlanClock := ""
            this.LastTooltip := ""
            Timers.StopAll()
            ToolTip("IdleWizard: Plan stopped.")
            SetTimer(() => ToolTip(), -2000)
        }
    }
    ;@endregion GameFunctions
}
;@endregion Class IdleWizard

;@region Hotkeys
HotIfWinActive(IdleWizard.WindowTitle)
#HotIf WinActive(IdleWizard.WindowTitle)
^!p::IdleWizard.TogglePause()       ; Ctrl+Alt+p to pause/resume
^!e::IdleWizard.StopPlan()          ; Ctrl+Alt+e to break out of the current plan
^!u::IdleWizard.ToggleClearPopups() ; Ctrl+Alt+u to toggle clearing popups

; Create hotkeys for selecting sets (F1..F10)
Loop 10 {
    setKey := String(Mod(A_Index, 10)) ; Maps F1..F9 -> "1".."9", F10 -> "0"
    Hotkey("F" A_Index, ((k, *) => IdleWizard.SelectSet(k)).Bind(setKey))
}

; Regular hotkeys
`::Timers.ToggleFunc(() => IdleWizard.AutoBuyAndUpgrade(), "AutoBuyAndUpgrade", TimeSpan.FromMilliseconds(100))
F11::IdleWizard.ExecutePlan("Archon", "FullWithSs", 1, true, true)
F12::MsgBox IdleWizard.ReadSave([
    "Hero"
])["Hero"]
;IdleWizard.GatherVoidMana(TimeSpan.FromMinutes(1))

#HotIf
HotIf()
;@endregion Hotkeys
