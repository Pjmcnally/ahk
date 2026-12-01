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
                    { X: 1275, Y: 135, Option: "r" },
                    { X: 1400, Y: 215 },
                    { X: 750, Y: 1275 }
                ], Config),
                QuickRotation: (Config) => this.CycleSets(
                    this.BuildQuickRotation(8, TimeSpan.FromSeconds(10), "Quick cycle of sets."),
                    Config
                ),
                BuildUp: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("1", TimeSpan.FromMinutes(1), Sqrt, 'Short "Startup" phase'),
                    IdleWizard.UseSetInfo("2", TimeSpan.FromMinutes(1), Sqrt, 'Short "Counterspell" phase'),
                    IdleWizard.UseSetInfo("3", TimeSpan.FromMinutes(2), , 'Long "BuildUp" phase w/SoulStealer'),
                    IdleWizard.UseSetInfo("4", TimeSpan.FromMinutes(8), , 'Long "BuildUp" phase w/Debilitate')
                ], Config),
                PreBurst: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), , "Pre-burst 'Charge Weapon'"),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(10), , "Pre-burst 'Void Mana'"),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(10), , "Pre-burst 'Burst'")
                ], Config),
                PetXp: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("5", TimeSpan.FromMinutes(5), Sqrt, "Pre-burst 'Pet Leveling'")
                ], Config),
                Burst: (Config) => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), , "Burst 'Charge Weapon'"),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(30), , "Burst 'Void Mana'"),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(30), , "Burst 'Burst'")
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
     * @property {Function} ScalingFunc Function applied to DurationMult (defaults to linear scaling).
     * @property {String} MessagePrefix The stored message prefix.
     */
    class UseSetInfo {
        /**
         * Creates a set description.
         * @param {String} Set The set key.
         * @param {TimeSpan} Duration The duration to use the set, with a TotalMilliseconds property.
         * @param {Function} [ScalingFunc] Scaling function to store. Default is mult for linear scaling.
         * @param {String} [MessagePrefix] Message prefix to store. Default is "".
         */
        __New(Set, Duration, ScalingFunc := (mult) => mult, MessagePrefix := "") {
            Validate.RequireType(Set, String, "Set", "String")
            Validate.RequireType(Duration, TimeSpan, "Duration", "TimeSpan")
            Validate.RequireCallable(ScalingFunc, "ScalingFunc")
            Validate.RequireType(MessagePrefix, String, "MessagePrefix", "String")

            this.Set := Set
            this.Duration := Duration
            this.ScalingFunc := ScalingFunc
            this.MessagePrefix := MessagePrefix
        }
    }
    ;@endregion InternalClasses

    ;@region HelperFunctions
    /**
     * Helper to build a sequential list of UseSetInfo objects for sets 1..Count.
     * @param {Integer} Count Number of sets to include (1-based).
     * @param {TimeSpan} Duration Duration for each set.
     * @param {String} [MessagePrefix] Optional message prefix. Defaults to "".
     * @returns {IdleWizard.UseSetInfo[]}
     */
    static BuildQuickRotation(Count, Duration, MessagePrefix := "") {
        Validate.RequireType(Count, Integer, "Count", "Integer")
        Validate.RequireNonNegativeNumber(Count, "Count")
        Validate.RequireType(Duration, TimeSpan, "Duration", "TimeSpan")
        Validate.RequireType(MessagePrefix, String, "MessagePrefix", "String")

        sets := []
        Loop Count {
            sets.Push(IdleWizard.UseSetInfo(String(A_Index), Duration, , MessagePrefix))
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
        Validate.RequireType(Duration, TimeSpan, "Duration", "TimeSpan")
        Validate.RequireType(Message, String, "Message", "String")
        Validate.RequireBoolean(RunUnattended, "RunUnattended")

        autoBuyFunc := () => Timers.ToggleFunc(
            () => this.AutoBuyAndUpgrade(RunUnattended),
            "AutoBuyAndUpgrade",
            TimeSpan.FromMilliseconds(100),
            , , false
        )
        autoBuyFunc()
        Timers.TooltipCountdown(Duration, Message, , true, autoBuyFunc)
    }
    ;@endregion HelperFunctions

    ;@region GameFunctions
    /**
     * Alternates sending 'b' and '{Up}' while Idle Wizard is focused.
     * @param {Boolean} [RunUnattended] Whether to run unattended (clicks to clear trial completion popups). Default is false.
     */
    static AutoBuyAndUpgrade(RunUnattended := false) {
        static step := 0
        Validate.RequireBoolean(RunUnattended, "RunUnattended")

        ; Pause sending if you Alt-Tab away from Idle Wizard
        if !WinActive(this.WindowTitle)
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
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config", "IdleWizard.PlanConfig")
        Validate.RequireType(Delay, TimeSpan, "Delay", "TimeSpan")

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
        Validate.RequireType(Sequence, Array, "Sequence", "Array")
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config", "IdleWizard.PlanConfig")
        Validate.RequireType(SelectDelay, TimeSpan, "SelectDelay", "TimeSpan")
        Validate.RequireType(ClickDelay, TimeSpan, "ClickDelay", "TimeSpan")

        this.RunWithAutoBuy(SelectDelay, "Waiting for character to level. Time remaining: [{}]", Config.RunUnattended)

        for _, coords in Sequence {
            if !(coords.HasOwnProp("X") && coords.HasOwnProp("Y"))
                throw ValueError("Each sequence object must have 'X' and 'Y' properties.")
            if !(coords.X is Number && coords.Y is Number)
                throw TypeError("The 'X' and 'Y' properties must be numbers.")

            if (coords.HasOwnProp("Option")) {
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
        Validate.RequireType(Sequence, Array, "Sequence", "Array")
        Validate.RequireType(Config, IdleWizard.PlanConfig, "Config", "IdleWizard.PlanConfig")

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
        Validate.RequireType(Key, String, "Key", "String")
        Validate.RequireType(Wait, TimeSpan, "Wait", "TimeSpan")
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
        Validate.RequireType(Key, String, "Key", "String")
        Validate.RequireType(Duration, TimeSpan, "Duration", "TimeSpan")
        Validate.RequireType(MessagePrefix, String, "MessagePrefix", "String")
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
     */
    static ExecutePlan(Class, PlanName, DurationMult, RunUnattended) {
        Validate.RequireType(Class, String, "Class", "String")
        Validate.RequireType(PlanName, String, "PlanName", "String")
        if !(this.GameData.HasOwnProp(Class))
            throw ValueError("Invalid Class specified.", -1, Class)
        if !(this.GameData.%Class%.Plans.HasOwnProp(PlanName))
            throw ValueError("Invalid PlanName specified.", -1, PlanName)
        if !WinActive(this.WindowTitle) {
            if WinExist(this.WindowTitle)
                WinActivate(this.WindowTitle)
            else
                throw TargetError("Idle Wizard window not found.")
        }
        planConfig := IdleWizard.PlanConfig(DurationMult, RunUnattended)
        for _, step in this.GameData.%Class%.Plans.%PlanName% {
            this.GameData.%Class%.Phases.%step%.Call(planConfig)
        }
    }
    ;@endregion GameFunctions
}

;@region Hotkeys
#HotIf WinActive(IdleWizard.WindowTitle)

`:: Timers.ToggleFunc(() => IdleWizard.AutoBuyAndUpgrade(), "AutoBuyAndUpgrade", TimeSpan.FromMilliseconds(100))
F11:: IdleWizard.ExecutePlan("Archon", "Full", 10, true)
F12:: IdleWizard.ExecutePlan("Archon", "Full", 10, false)

Loop 10 {
    setKey := String(Mod(A_Index, 10)) ; Maps F1..F9 -> "1".."9", F10 -> "0"
    Hotkey("F" A_Index, ((k, *) => IdleWizard.SelectSet(k)).Bind(setKey))
}

#HotIf
;@endRegion
