#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\..\Lib\Internal"
#Include "Array.ahk"
#Include "Keyboard.ahk"
#Include "Mouse.ahk"
#Include "Time.ahk"
#Include "Timers.ahk"
#Include "Validate.ahk"

class IdleWizard {
    static WindowTitle := "ahk_exe IdleWizard.exe"
    static IsRunning := false
    static IsCancelled := false
    static IsPaused := false


    ;@region GameData
    /**
     * Game data organized by class. Phases map names to action functions;
     * Plans map names to ordered arrays of phase names.
     */
    static GameData := {
        Archon: {
            Phases: {
                Exile: (Config) => this.Exile(Config),
                SelectCharacter: (Config) => this.SelectCharacter([
                    { X: 1275, Y: 135, Option: "Right" },
                    { X: 1400, Y: 215 },
                    { X: 750, Y: 1275 }
                ], Config),
                QuickRotation: (Config) => this.CycleSets(
                    this.BuildQuickRotation(8, TimeSpan.FromSeconds(10), (_) => 1, "Quick cycle of sets."),
                    Config
                ),
                BuildUp: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("1", TimeSpan.FromMinutes(1), Sqrt, 'Short "Startup" phase'),
                    IdleWizard.UseSetInfo("2", TimeSpan.FromMinutes(1), Sqrt, 'Short "Counterspell" phase'),
                    IdleWizard.UseSetInfo("3", TimeSpan.FromMinutes(2), (mult) => mult, 'Long "BuildUp" phase w/SoulStealer'),
                    IdleWizard.UseSetInfo("4", TimeSpan.FromMinutes(8), (mult) => mult, 'Long "BuildUp" phase w/Debilitate')
                ], Config),
                PreBurst: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), (_) => 1, "Pre-burst 'Charge Weapon'"),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(10), (_) => 1, "Pre-burst 'Void Mana'"),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(10), (_) => 1, "Pre-burst 'Burst'")
                ], Config),
                PetXp: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("5", TimeSpan.FromMinutes(5), Sqrt, "Pre-burst 'Pet Leveling'")
                ], Config),
                Burst: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), (_) => 1, "Burst 'Charge Weapon'"),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(30), (_) => 1, "Burst 'Void Mana'"),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(30), (_) => 1, "Burst 'Burst'")
                ], Config)
            },
            Plans: {
                Full: ["Exile", "SelectCharacter", "QuickRotation", "BuildUp", "PreBurst", "PetXp", "Burst"]
            }
        }
    }
    ;@endregion GameData

    ;@region InternalClasses
    /**
     * Configuration stored for a plan.
     * @property {Number} DurationMult Multiplier for the duration of the phase.
     * @property {Boolean} RunUnattended Whether to clear trial completion popups.
     */
    class PlanConfig {
        /**
         * Creates a plan configuration.
         * @param {Number} [DurationMult] Multiplier for the duration of the phase. Default is 1.
         * @param {Boolean} [RunUnattended] Whether to clear trial completion popups. Default is false.
         */
        __New(DurationMult := 1, RunUnattended := false) {
            Validate.RequireNumeric(DurationMult, "DurationMult")
            Validate.RequireNonNegativeNumber(DurationMult, "DurationMult")
            Validate.RequireBoolean(RunUnattended, "RunUnattended")

            this.DurationMult := DurationMult
            this.RunUnattended := RunUnattended
        }
    }

    /**
     * Describes a set to use and its duration.
     * @property {String} Set The set key.
     * @property {TimeSpan} Duration The base duration for using the set.
     * @property {Function} ScalingFunc Function applied to DurationMult.
     * @property {String} MessagePrefix The stored message prefix.
     */
    class UseSetInfo {
        /**
         * Creates a set description.
         * @param {String} Set The set key.
         * @param {TimeSpan} Duration The duration to use the set, with a TotalMilliseconds property.
         * @param {Function} ScalingFunc Scaling function to store:
         *  - Use `(_) => 1` for no scaling
         *  - Use `Log` for logarithmic scaling
         *  - Use `Sqrt` for square root scaling
         *  - Use `(mult) => mult` for linear scaling
         * @param {String} [MessagePrefix] Message prefix to store. Default is "".
         */
        __New(Set, Duration, ScalingFunc, MessagePrefix := "") {
            Validate.RequireType(Set, String, "Set")
            Validate.RequireType(Duration, TimeSpan, "Duration")
            Validate.RequireCallable(ScalingFunc, "ScalingFunc")
            Validate.RequireType(MessagePrefix, String, "MessagePrefix")

            this.Set := Set
            this.Duration := Duration
            this.ScalingFunc := ScalingFunc
            this.MessagePrefix := MessagePrefix
        }
    }
    ;@endregion InternalClasses

    ;@region HelperFunctions
        /**
     * Toggles pausing the running plan and updates the tooltip.
     */
    static TogglePause() {
        if (!this.IsRunning)
            return

        this.IsPaused := !this.IsPaused
        if (this.IsPaused) {
            ToolTip("IdleWizard: PAUSED (Press Ctrl+p to resume)", 0, 0, 1)
        } else {
            ToolTip(, , , 1) ; Next countdown tick will immediately restore the countdown text
        }
    }

    /**
     * Signals the running plan to abort immediately.
     */
    static StopPlan() {
        if (!this.IsRunning)
            return
        this.IsCancelled := true
        this.IsPaused := false
    }


    /**
     * Helper to build a sequential list of UseSetInfo objects for sets 1..Count.
     * @param {Integer} Count Number of sets to include (1-based).
     * @param {TimeSpan} Duration Duration for each set.
     * @param {Function} ScalingFunc Scaling function. Modifies scaling of duration multiplier.
     * @param {String} [MessagePrefix] Optional message prefix. Default is "".
     * @returns {IdleWizard.UseSetInfo[]}
     */
    static BuildQuickRotation(Count, Duration, ScalingFunc, MessagePrefix := "") {
        Validate.RequireType(Count, Integer, "Count")
        Validate.RequireNonNegativeNumber(Count, "Count")
        Validate.RequireType(Duration, TimeSpan, "Duration")
        Validate.RequireCallable(ScalingFunc, "ScalingFunc")
        Validate.RequireType(MessagePrefix, String, "MessagePrefix")

        sets := []
        Loop Count {
            sets.Push(IdleWizard.UseSetInfo(String(A_Index), Duration, ScalingFunc, MessagePrefix))
        }
        return sets
    }

    /**
     * Runs AutoBuyAndUpgrade on a timer for the specified duration while showing a tooltip countdown.
     * @param {TimeSpan} Duration How long to run the countdown.
     * @param {String} Message Tooltip message template containing {}.
     * @param {Boolean} [RunUnattended] Whether to click to clear trial popups. Default is false.
     */
    static RunWithAutoBuy(Duration, Message, RunUnattended := false) {
        Validate.RequireType(Duration, TimeSpan, "Duration")
        Validate.RequireType(Message, String, "Message")
        Validate.RequireBoolean(RunUnattended, "RunUnattended")

        autoBuyFunc := () => Timers.ToggleFunc(
            () => this.AutoBuyAndUpgrade(RunUnattended),
            "AutoBuyAndUpgrade",
            TimeSpan.FromMilliseconds(100),
            , , false
        )
        autoBuyFunc()
        Timers.TooltipCountdown(
            Duration,
            Message,
            ,
            true,
            autoBuyFunc,
            ,
            ,
            ,
            () => this.IsCancelled,
            () => this.IsPaused
        )
    }
    ;@endregion HelperFunctions

    ;@region GameFunctions
    /**
     * Alternates sending 'b' and '{Up}' while Idle Wizard is focused and unpaused.
     * @param {Boolean} [RunUnattended] Whether to run unattended (clicks to clear trial completion popups). Default is false.
     */
    static AutoBuyAndUpgrade(RunUnattended := false) {
        static step := 0
        Validate.RequireBoolean(RunUnattended, "RunUnattended")

        ; Pause sending if you Alt-Tab away from Idle Wizard or pause the script
        if (!WinActive(this.WindowTitle) || this.IsPaused)
            return

        step := Mod(step + 1, 2)
        if (step = 0) {
            SendEvent("b")
        } else {
            SendEvent("{Up}")
            if (RunUnattended) {
                Click(1875, 1275) ; Arbitrary location to clear trial completion popups
            }
        }
    }

    /**
     * Handles the Exile phase by sending the appropriate key and clicking the necessary buttons.
     * @param {IdleWizard.PlanConfig} Config The plan configuration object.
     * - `DurationMult` (`Integer`): Required duration multiplier.
     * - `RunUnattended` (`Boolean`): Required flag indicating if the plan should run unattended.
     * @param {TimeSpan} [Delay] The delay between actions. Default is 250ms.
     */
    static Exile(Config, Delay := TimeSpan.FromMilliseconds(250)) {
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config")
        Validate.RequireType(Delay, TimeSpan, "Delay")

        Keyboard.SendWait("e", Delay) ; Bring up "Exile" Screen
        Mouse.ClickWait(400, 900, 1, Delay) ; Click "Exile" button
        Mouse.ClickWait(985, 890, 1, Delay) ; Click "Accept" on bottom possible location
        Mouse.ClickWait(985, 836, 1, Delay) ; Click "Accept" on top possible location
    }

    /**
     * Handles the Character Select phase by clicking through a sequence of coordinates.
     * @param {Array<{X: Integer, Y: Integer, Option?: Any}>} Sequence An array of coordinate objects.
     * @param {IdleWizard.PlanConfig} Config The plan configuration object:
     * - `DurationMult` (`Integer`): Required duration multiplier.
     * - `RunUnattended` (`Boolean`): Required flag indicating if the plan should run unattended.
     * @param {TimeSpan} [SelectDelay] Delay to wait for character to level before selecting. Default is 10s.
     * @param {TimeSpan} [ClickDelay] The delay between clicks. Default is 250ms.
     */
    static SelectCharacter(Sequence, Config, SelectDelay := TimeSpan.FromSeconds(10), ClickDelay := TimeSpan.FromMilliseconds(250)) {
        Validate.RequireType(Sequence, Array, "Sequence")
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config")
        Validate.RequireType(SelectDelay, TimeSpan, "SelectDelay")
        Validate.RequireType(ClickDelay, TimeSpan, "ClickDelay")

        this.RunWithAutoBuy(SelectDelay, "Waiting for character to level. Time remaining: [{}]", Config.RunUnattended)

        for _, coords in Sequence {
            if !(coords.HasProp("X") && coords.HasProp("Y"))
                throw ValueError("Each sequence object must have 'X' and 'Y' properties.")
            Validate.RequireType(coords.X, Integer, "coords.X")
            Validate.RequireType(coords.Y, Integer, "coords.Y")

            if (coords.HasProp("Option")) {
                Mouse.ClickWait(coords.X, coords.Y, 1, ClickDelay, coords.Option)
            } else {
                Mouse.ClickWait(coords.X, coords.Y, 1, ClickDelay)
            }
        }
    }

    /**
     * Cycles through a sequence of equipment and spell sets.
     * @param {IdleWizard.UseSetInfo[]} Sequence An array of IdleWizard.UseSetInfo objects.
     * - `Set` (`String`): Required set identifier.
     * - `Duration` (`TimeSpan`): Required duration for which the set should be used.
     * - `ScalingFunc` (`Function`): Optional function to determine scaling for the set.
     * - `MessagePrefix` (`String`): Optional message prefix to display when using the set.
     * @param {IdleWizard.PlanConfig} Config The plan configuration object.
     * - `DurationMult` (`Integer`): Required duration multiplier.
     * - `RunUnattended` (`Boolean`): Required flag indicating if the plan should run unattended.
     */
    static CycleSets(Sequence, Config) {
        Validate.RequireType(Sequence, Array, "Sequence")
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config")

        for _, setInfo in Sequence {
            if !(setInfo is IdleWizard.UseSetInfo)
                throw TypeError("Each sequence item must be an IdleWizard.UseSetInfo object.")

            effectiveMult := setInfo.ScalingFunc.Call(Config.DurationMult)
            scaledDuration := setInfo.Duration.Multiply(effectiveMult)
            this.UseSet(setInfo.Set, scaledDuration, setInfo.MessagePrefix, Config.RunUnattended)
        }
    }

    /**
     * Selects a set of equipment and spells by sending the appropriate key combination.
     * @param {String} Key The key corresponding to the set.
     * @param {TimeSpan} [Wait] Delay between key presses as a TimeSpan. Default is 50ms.
     */
    static SelectSet(Key, Wait := TimeSpan.FromMilliseconds(50)) {
        Validate.RequireType(Key, String, "Key")
        Validate.RequireType(Wait, TimeSpan, "Wait")
        Validate.RequireNonNegativeNumber(Wait.TotalMilliseconds, "Wait")

        Keyboard.SendWait('{q down}', Wait)
        Keyboard.SendWait(Key, Wait)
        Keyboard.SendWait('{q up}', Wait)
    }

    /**
     * Uses a set of equipment and spells for a specified duration.
     * @param {String} Key The key corresponding to the set.
     * @param {TimeSpan} Duration The duration to use the set as a TimeSpan.
     * @param {String} [MessagePrefix] Message prefix to display while using the set. Default is "".
     * @param {Boolean} [RunUnattended] Whether to run unattended. Default is false.
     */
    static UseSet(Key, Duration, MessagePrefix := "", RunUnattended := false) {
        Validate.RequireType(Key, String, "Key")
        Validate.RequireType(Duration, TimeSpan, "Duration")
        Validate.RequireType(MessagePrefix, String, "MessagePrefix")
        Validate.RequireBoolean(RunUnattended, "RunUnattended")
        Validate.RequireNonNegativeNumber(Duration.TotalMilliseconds, "Duration")

        parts := []
        if (MessagePrefix != "") {
            parts.Push(MessagePrefix)
        }
        parts.Push(Format("Set=[{}]", Key))
        parts.Push("Time remaining: [{}]")
        message := parts.Join(" ")

        this.SelectSet(Key)
        this.RunWithAutoBuy(Duration, message, RunUnattended)
    }

    /**
     * Executes a specified plan for a given class.
     * @param {String} Class The class to execute the plan for.
     * @param {String} PlanName The name of the plan to execute.
     * @param {Number} DurationMult Multiplier for the duration of each step in the plan.
     * @param {Boolean} RunUnattended Whether to run unattended.
     * @param {Boolean} [LoopPlan] Whether to loop the plan. Default is true.
     */
    static ExecutePlan(Class, PlanName, DurationMult, RunUnattended, LoopPlan := true) {
        Validate.RequireType(Class, String, "Class")
        Validate.RequireType(PlanName, String, "PlanName")
        Validate.RequireNumeric(DurationMult, "DurationMult")
        Validate.RequireNonNegativeNumber(DurationMult, "DurationMult")
        Validate.RequireBoolean(RunUnattended, "RunUnattended")
        Validate.RequireBoolean(LoopPlan, "LoopPlan")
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
        planConfig := IdleWizard.PlanConfig(DurationMult, RunUnattended)
        this.IsRunning := true
        this.IsCancelled := false
        this.IsPaused := false
        try {
            while (LoopPlan && !this.IsCancelled) {
                for _, step in this.GameData.%Class%.Plans.%PlanName% {
                    if (this.IsCancelled)
                        break 2
                    this.GameData.%Class%.Phases.%step%.Call(planConfig)
                }
            }
        } catch Error as err {
            if (err.Message != "CountdownCancelled")
                throw err ; Re-throw real errors so you still see bugs
        } finally {
            this.IsRunning := false
            this.IsCancelled := false
            this.IsPaused := false
            Timers.StopAll()
            ToolTip("IdleWizard: Plan stopped.")
            SetTimer(() => ToolTip(), -2000)
        }
    }
    ;@endregion GameFunctions
}

;@region Hotkeys

#HotIf WinExist(IdleWizard.WindowTitle) && IdleWizard.IsRunning
; Global hotkeys (work even if you Alt-Tab away from Idle Wizard) but only when the window exists
^p:: IdleWizard.TogglePause()  ; Ctrl+p to pause/resume
^Escape:: IdleWizard.StopPlan()    ; Ctrl+Esc to break out of the current plan

#HotIf WinActive(IdleWizard.WindowTitle)
`:: Timers.ToggleFunc(() => IdleWizard.AutoBuyAndUpgrade(), "AutoBuyAndUpgrade", TimeSpan.FromMilliseconds(100))
F11:: IdleWizard.ExecutePlan("Archon", "Full", 10, true)
F12:: IdleWizard.ExecutePlan("Archon", "Full", 10, false)

Loop 10 {
    setKey := String(Mod(A_Index, 10)) ; Maps F1..F9 -> "1".."9", F10 -> "0"
    Hotkey("F" A_Index, ((k, *) => IdleWizard.SelectSet(k)).Bind(setKey))
}

#HotIf
;@endregion Hotkeys
