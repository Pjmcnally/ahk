;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Lib\Classes"
#Include "Keyboard.ahk"
#Include "Mouse.ahk"
#Include "Time.ahk"
#Include "Timers.ahk"
#Include "Validate.ahk"
#Include "%A_LineFile%\..\..\Lib\Extensions\"
#Include "Array.ahk"
#Include "String.ahk"
;@endregion Includes

; TODO: Add process to calculate full runtime to show in tooltip
; TODO: Move hotkeys near the GameData section of the file
; TODO: Remove literal function calls from Phases to allow for more flexible configuration


;@region Classes
class IdleWizard {
    static WindowTitle := "ahk_exe IdleWizard.exe"
    static IsRunning := false
    static IsCancelled := false
    static IsPaused := false
    static ClearPopups := false
    static DurationMult := 1


    ;@region GameData
    /**
     * Game data organized by class. Phases map names to action functions;
     * Plans map names to ordered arrays of phase names.
     */
    static GameData := {
        Archon: {
            Phases: {
                Exile: () => this.Exile(),
                SelectCharacter: () => this.SelectCharacter(1400, 215, TimeSpan.FromSeconds(10)),
                SelectPsychicCacophony: () => this.SelectPet(1850, 400, TimeSpan.FromSeconds(1)),
                GatherVoidMana: () => this.GatherVoidMana(TimeSpan.FromSeconds(2)),
                ActivateWeapon: () => this.ActivateWeapon(),
                QuickRotation: () => this.CycleSets(
                    this.BuildQuickRotation(8, TimeSpan.FromSeconds(10), (_) => 1, "Phase = [Quick cycle]")
                ),
                BuildUp: () => this.CycleSets([
                    IdleWizard.UseSetInfo("1", TimeSpan.FromMinutes(1), Sqrt, 'Phase = [Startup]'),
                    IdleWizard.UseSetInfo("2", TimeSpan.FromMinutes(1), Sqrt, 'Phase = [Counterspell]'),
                    IdleWizard.UseSetInfo("3", TimeSpan.FromMinutes(2), (mult) => mult, 'Phase = [BuildUp w/SoulStealer]'),
                    IdleWizard.UseSetInfo("4", TimeSpan.FromMinutes(8), (mult) => mult, 'Phase = [BuildUp w/Debilitate]')
                ]),
                PreBurst: () => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [PreBurst - Charge Weapon]'),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [PreBurst - Void Mana]'),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [PreBurst - Burst]')
                ]),
                PetXp: () => this.CycleSets([
                    IdleWizard.UseSetInfo("5", TimeSpan.FromMinutes(4), (mult) => mult, 'Phase = [PetXp]')
                ]),
                Burst: () => this.CycleSets([
                    IdleWizard.UseSetInfo("6", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [Burst - Charge Weapon]'),
                    IdleWizard.UseSetInfo("7", TimeSpan.FromSeconds(30), (_) => 1, 'Phase = [Burst - Void Mana]'),
                    IdleWizard.UseSetInfo("8", TimeSpan.FromSeconds(30), (_) => 1, 'Phase = [Burst - Burst]')
                ]),
                FixMana: () => this.CycleSets([
                    IdleWizard.UseSetInfo("3", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [Quick fix mana]'),
                ]),
                BuildUpNoSS: () => this.CycleSets([
                    IdleWizard.UseSetInfo("1", TimeSpan.FromSeconds(30), (_) => 1, 'Phase = [Startup]'),
                    IdleWizard.UseSetInfo("2", TimeSpan.FromSeconds(30), (_) => 1, 'Phase = [Counterspell]'),
                    IdleWizard.UseSetInfo("4", TimeSpan.FromMinutes(5), (mult) => mult, 'Phase = [BuildUp w/Debilitate]')
                ])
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
                ],
                FullCommando: [
                    "Exile",
                    "SelectCharacter",
                    "QuickRotation",
                    "BuildUpNoSS",
                    "PreBurst",
                    "Burst"
                ]
            }
        }
    }
    ;@endregion GameData

    ;@region InternalClasses
    /**
     * Describes a set to use and its duration.
     * @property {String} Set The set key.
     * @property {TimeSpan} Duration The base duration for using the set as a {@link TimeSpan}.
     * @property {Function} ScalingFunc Function applied to DurationMult.
     * @property {String} MessagePrefix The stored message prefix.
     * @example
     * new IdleWizard.UseSetInfo("1", TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [10s with no scaling]')
     * new IdleWizard.UseSetInfo("2", TimeSpan.FromMinutes(10), Log, 'Phase = [10m with logarithmic scaling]')
     * new IdleWizard.UseSetInfo("3", TimeSpan.FromHours(1), Sqrt, 'Phase = [1h with square root scaling]')
     * new IdleWizard.UseSetInfo("8", TimeSpan.FromMinutes(20), (mult) => mult, 'Phase = [20m with linear scaling]')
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
         * @param {String} [MessagePrefix=""] Message prefix to store.
         */
        __New(Set, Duration, ScalingFunc, MessagePrefix := "") {
            Validate.RequireString(Set, "Set")
            Validate.RequireTimeSpan(Duration, "Duration")
            Validate.RequireCallable(ScalingFunc, "ScalingFunc")
            Validate.RequireString(MessagePrefix, "MessagePrefix")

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
     * @example IdleWizard.TogglePause()
     */
    static TogglePause() {
        if (!this.IsRunning)
            return

        this.IsPaused := !this.IsPaused
        if (this.IsPaused) {
            ToolTip("IdleWizard: PAUSED (Press Ctrl+Alt+p to resume)", 0, 0, 1)
        } else {
            ToolTip(, , , 1) ; Next countdown tick will immediately restore the countdown text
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
     * Updates the duration multiplier for the plan.
     * The update will only go into effect for subsequent timing calculations and does not retroactively adjust already running timers.
     * @param {Number} DurationMult The new duration multiplier. Must be positive.
     * @example IdleWizard.UpdateDurationMult(2)
     */
    static UpdateDurationMult(DurationMult) {
        ; TODO: This only takes effect for subsequent timing calculations. Update it so that existing timers are also adjusted accordingly. - I have no idea how to actually do this.
        Validate.RequireNumberPositive(DurationMult, "DurationMult")

        this.DurationMult := DurationMult
    }

    /**
     * Signals the running plan to abort immediately.
     * @example IdleWizard.StopPlan()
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
     * @param {TimeSpan} Duration Duration for each set as a {@link TimeSpan}.
     * @param {Function} ScalingFunc Scaling function. Modifies scaling of duration multiplier.
     * @param {String} [MessagePrefix=""] Optional message prefix.
     * @returns {IdleWizard.UseSetInfo[]}
     * @example IdleWizard.BuildQuickRotation(3, TimeSpan.FromSeconds(10), (_) => 1, 'Phase = [Quick Rotation]')
     */
    static BuildQuickRotation(Count, Duration, ScalingFunc, MessagePrefix := "") {
        Validate.RequireInteger(Count, "Count")
        Validate.RequireNumberNonNegative(Count, "Count")
        Validate.RequireTimeSpan(Duration, "Duration")
        Validate.RequireCallable(ScalingFunc, "ScalingFunc")
        Validate.RequireString(MessagePrefix, "MessagePrefix")

        sets := []
        Loop Count {
            sets.Push(IdleWizard.UseSetInfo(String(A_Index), Duration, ScalingFunc, MessagePrefix))
        }
        return sets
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

        autoBuyFunc := () => Timers.ToggleFunc(
            () => this.AutoBuyAndUpgrade(),
            "AutoBuyAndUpgrade",
            TimeSpan.FromMilliseconds(100),
            , , false
        )
        autoBuyFunc()

        ; Dynamic message supplier evaluated on every tooltip tick
        getMessage := () => Format("{} , ClearPopups = [{}], DurationMult = [{}]",
            Message, String.FromBool(this.ClearPopups), this.DurationMult
        )

        Timers.TooltipCountdown(
            Duration,
            getMessage,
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
     * @example IdleWizard.AutoBuyAndUpgrade()
     */
    static AutoBuyAndUpgrade() {
        static step := 0

        ; Pause sending if you Alt-Tab away from Idle Wizard or pause the script
        if (!WinActive(this.WindowTitle) || this.IsPaused)
            return

        ; If any keys are being held down (probably because I'm trying to enter a hotkey) don't type.
        if (GetKeyState("Shift", "P") || GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P"))
            return

        step := Mod(step + 1, 2)
        if (step = 0) {
            SendEvent("b")
        } else {
            SendEvent("{Up}")
            if (IdleWizard.ClearPopups) {
                Click(1875, 1275) ; Arbitrary location to clear trial completion popups
            }
        }
    }


    /**
     * Clicks on the void entities to gather void mana.
     * @param {TimeSpan} duration The duration to gather void mana as a {@link TimeSpan}.
     * @param {TimeSpan} [Delay=TimeSpan.FromMilliseconds(100)] The delay between clicks as a {@link TimeSpan}.
     */
    static GatherVoidMana(duration, Delay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireTimeSpan(duration, "duration")
        Validate.RequireNumberGreaterOrEqual(duration.TotalMilliseconds, 25, duration)
        Validate.RequireTimeSpan(Delay, "Delay")
        Validate.RequireNumberGreaterOrEqual(Delay.TotalMilliseconds, 25, Delay)

        Timers.TooltipCountdown(duration, "Phase = [Gather Void Mana], Time remaining: [{}]")

        startTime := A_TickCount
        ; Click on void entities to gather void mana
        Loop {
            Mouse.ClickWait(855, 605, 2, Delay) ; Double click the first one to clear trial popup.
            Mouse.ClickWait(1080, 460, 1, Delay)
            Mouse.ClickWait(1400, 460, 1, Delay)
            Mouse.ClickWait(1605, 660, 1, Delay)
        } until (A_TickCount - startTime > duration.TotalMilliseconds)
    }


    static ActivateWeapon(delay := TimeSpan.FromMilliseconds(100)) {
        Validate.RequireTimeSpan(delay, "delay")
        Validate.RequireNumberGreaterOrEqual(delay.TotalMilliseconds, 25, delay)

        Mouse.ClickWait(1695, 1275, 2, delay)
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

        Keyboard.SendWait("e", Delay) ; Bring up "Exile" Screen
        Mouse.ClickWait(400, 900, 1, Delay) ; Click "Exile" button
        Mouse.ClickWait(985, 890, 1, Delay) ; Click "Accept" on bottom possible location
        Mouse.ClickWait(985, 836, 1, Delay) ; Click "Accept" on top possible location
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

        this.RunWithAutoBuy(SelectDelay, "Phase = [Select Character], Time remaining: [{}]")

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
    }

    /**
     * Handles the Character Select phase by clicking through a sequence of coordinates.
     * @param {Integer} X The X coordinate.
     * @param {Integer} Y The Y coordinate.
     * @param {TimeSpan} [SelectDelay=TimeSpan.FromSeconds(10)] Delay to wait for character to level before selecting as a {@link TimeSpan}.
     * @param {TimeSpan} [ClickDelay=TimeSpan.FromMilliseconds(500)] The delay between clicks as a {@link TimeSpan}.
     * @example
     * IdleWizard.SelectCharacter(100, 200, TimeSpan.FromSeconds(10), TimeSpan.FromMilliseconds(500))
     */
    static SelectCharacter(X, Y, SelectDelay := TimeSpan.FromSeconds(10), ClickDelay := TimeSpan.FromMilliseconds(500)) {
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
     * Cycles through a sequence of equipment and spell sets.
     * @param {IdleWizard.UseSetInfo[]} Sequence An array of IdleWizard.UseSetInfo objects.
     * - `Set` (`String`): Required set identifier.
     * - `Duration` (`TimeSpan`): Required duration for which the set should be used.
     * - `ScalingFunc` (`Function`): Optional function to determine scaling for the set.
     * - `MessagePrefix` (`String`): Optional message prefix to display when using the set.
     * @example
     * IdleWizard.CycleSets([new IdleWizard.UseSetInfo("1", TimeSpan.FromMinutes(5), (_) => 1, 'Phase = [5m with linear scaling]')])
     * IdleWizard.CycleSets([new IdleWizard.UseSetInfo("2", TimeSpan.FromMinutes(10), Log, 'Phase = [10m with logarithmic scaling]')])
     * IdleWizard.CycleSets([new IdleWizard.UseSetInfo("3", TimeSpan.FromHours(1), Sqrt, 'Phase = [1h with square root scaling]')])
     * IdleWizard.CycleSets([new IdleWizard.UseSetInfo("8", TimeSpan.FromMinutes(20), (mult) => mult, 'Phase = [20m with linear scaling]')])
     */
    static CycleSets(Sequence) {
        Validate.RequireType(Sequence, Array, "Sequence")

        for _, setInfo in Sequence {
            if !(setInfo is IdleWizard.UseSetInfo)
                throw TypeError("Each sequence item must be an IdleWizard.UseSetInfo object.")

            effectiveMult := setInfo.ScalingFunc.Call(IdleWizard.DurationMult)
            scaledDuration := setInfo.Duration.Multiply(effectiveMult)
            this.UseSet(setInfo.Set, scaledDuration, setInfo.MessagePrefix)
        }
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

        Keyboard.SendWait('{q down}', Wait)
        Keyboard.SendWait(Key, Wait)
        Keyboard.SendWait('{q up}', Wait)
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
        parts.Push("Time remaining: [{}]")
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
        Validate.RequireNumberNonNegative(DurationMult, "DurationMult")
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
        this.IsPaused := false
        this.DurationMult := DurationMult
        this.ClearPopups := ClearPopups

        try {
            loop {
                for _, step in this.GameData.%Class%.Plans.%PlanName% {
                    if (this.IsCancelled)
                        break 2
                    this.GameData.%Class%.Phases.%step%.Call()
                }
            } until (!Repeat || this.IsCancelled)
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
;@endregion Classes

;@region Hotkeys
HotIfWinActive(IdleWizard.WindowTitle)
#HotIf WinActive(IdleWizard.WindowTitle)
^!p::IdleWizard.TogglePause()  ; Ctrl+Alt+p to pause/resume
^!e::IdleWizard.StopPlan()    ; Ctrl+Alt+e to break out of the current plan
^!u::IdleWizard.ToggleClearPopups() ; Ctrl+Alt+u to toggle clearing popups
^!n::IdleWizard.UpdateDurationMult(1)

; Create hotkeys for selecting sets (F1..F10)
Loop 10 {
    setKey := String(Mod(A_Index, 10)) ; Maps F1..F9 -> "1".."9", F10 -> "0"
    Hotkey("F" A_Index, ((k, *) => IdleWizard.SelectSet(k)).Bind(setKey))
}

; Regular hotkeys
`::Timers.ToggleFunc(() => IdleWizard.AutoBuyAndUpgrade(), "AutoBuyAndUpgrade", TimeSpan.FromMilliseconds(100))
F11::IdleWizard.ExecutePlan("Archon", "FullCommando", 5, false, true)
F12::IdleWizard.GatherVoidMana(TimeSpan.FromMinutes(1))

#HotIf
HotIf()
;@endregion Hotkeys
