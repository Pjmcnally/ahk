#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\..\Lib\Internal"
#Include "Keyboard.ahk"
#Include "Mouse.ahk"
#Include "Array.ahk"
#Include "Time.ahk"
#Include "Timers.ahk"

GameData := {
    Archon: {
        Phases: Map(
            "Exile", Exile,
            "CharacterSelect", () => CharacterSelect([{x: 1275, y: 135, option: "r"}, {x: 1400, y: 215}, {x: 750, y: 1275}]),
            "Quick", 2,
            "BuildUp", 3,
            "PreBurst", 4,
            "PetXp", 5,
            "Burst", 6,
            "Exile", 7
        ),
        Plans: Map(
            "Full", ["Exile", "CharacterSelect"]
        )
    }
}

;@region Phase Functions

Exile(Delay := TimeSpan.FromMilliseconds(250)) {
    Keyboard.SendWait("e", Delay)
    Mouse.ClickWait(400, 900, 1, Delay) ; Click "Exile" button
    ; Accept button can be in two different places depending on the game state
    ; Work from the bottom up so we don't accidentally check one of the options available to reset stats
    Mouse.ClickWait(985, 890, 1, Delay) ; Click "Accept" on bottom possible location
    Mouse.ClickWait(985, 836, 1, Delay) ; Click "Accept" on top possible location
}

CharacterSelect(Sequence, Delay := TimeSpan.FromMilliseconds(250)) {
    Timers.TooltipCountdown(Delay, "Time Until Character Select: {}")
    AutoBuyAndUpgrade(Delay) ; Wait for character to level enough to select new class
    for index, coords in Sequence {
        if (coords.hasKey("option")) {
            Mouse.ClickWait(coords.x, coords.y, 1, Delay, coords.option)
        } else {
            Mouse.ClickWait(coords.x, coords.y, 1, Delay)
        }
    }
}

/**
 * Selects a set of equipment and spells by sending the appropriate key combination.
 * @param {String} key
 * The key corresponding to the set.
 * @param {TimeSpan} wait
 * The duration to wait between key presses.
 */
SelectSet(key, wait := TimeSpan.FromMilliseconds(50)) {
    Keyboard.SendWait('{q down}', wait)
    Keyboard.SendWait(key, wait)
    Keyboard.SendWait('{q up}', wait)
}

/**
 * Uses a set of equipment and spells for a specified duration.
 * @param {(String)} key
 * The key corresponding to the set.
 * @param {(TimeSpan)} duration
 * The duration to use the set.
 * @param {(String)} message
 * Optional message to display in the tooltip.
 * Default is an empty string.
 */
UseSet(key, duration, message := "", RunUnattended := false) {
    messageA := Format("Set=[{}]", key)
    messageB := "Time remaining: [{}]"
    messageArray := [messageA, messageB, message]
    message := messageArray.Join(', ')

    SelectSet(key)
    TooltipCountdown(duration, message)
    AutoBuyAndUpgrade(duration, 250, RunUnattended)
    TooltipCountdown(duration, message)
    AutoBuyAndUpgrade(duration)
}

/**
 * Automatically buys and upgrades items for a specified duration.
 * @param {(TimeSpan)} Duration
 * The duration to perform the actions.
 * If set to 0 the actions will continue indefinitely until manually stopped.
 * @param {(TimeSpan)} Wait
 * The duration to wait between actions.
 * The default is 250 milliseconds.
 * @param {(Boolean)} RunUnattended
 * Whether to run unattended (clears trial completion popups).
 * The default is false.
 */
AutoBuyAndUpgrade(Duration := TimeSpan(0), Wait := TimeSpan.FromMilliseconds(250), RunUnattended := false) {
    endTime := A_TickCount + (Duration.TotalMilliseconds)

    while ((Duration.TotalMilliseconds = 0) or (A_TickCount <= endTime)) {
        ControlSend("b", , "ahk_exe IdleWizard.exe")
        SleepTimeSpan(Wait)
        ControlSend("{Up}", , "ahk_exe IdleWizard.exe")
        SleepTimeSpan(Wait)
        ; Click is only required if the process is running unattended to clear trials completion popup.
        if(WinActive("ahk_exe IdleWizard.exe") and RunUnattended) {
            Mouse.ClickWait("1875", "1275", 1, Wait)
        }
    }
}

AutoFarm(Class, PlanName, DurationMult, RunUnattended := false) {
    delay := TimeSpan.FromMilliseconds(250)

    phases := GameData[Class].Phases
    plan := GameData[Class].ExecutionPlans[PlanName]

    ; durationMult should increase as Mysteries go up. Modifies short phases by the
    ; Sqrt and long phases linearly.PS formula to calculate full run duration:
    ;   $durationMult = XX; 2.2 + (2 * [Math]::Pow($durationMult, .5)) + ( 5 * $durationMult )

    ; Section 1 (start)
    if (modeVal <= 1 or (onlyMode = true and modeVal = 1)) {
        ; Exile


        ; Select Character


    ; Section 2 (Quick Rotation)
    if (modeVal <= 2 or (onlyMode = true and modeVal = 2)) {
        quickDuration := 0.1666 ; ~10s seconds
        loop 8 {
            UseSet(A_Index, quickDuration, "Quick first rotation", RunUnattended)
        }
    }

    ; Section 3 (Build up)
    if (modeVal <= 3 or (onlyMode = true and modeVal = 3)) {
        UseSet(1, Integer(.5 * Sqrt(durationMult)), 'Short "Startup" phase', RunUnattended)
        UseSet(2, Integer(.5 * Sqrt(durationMult)), 'Short "Counterspell" phase', RunUnattended)
        UseSet(3, 1 * durationMult, 'Long "BuildUp" phase w/SoulStealer', RunUnattended)
        UseSet(4, 4 * durationMult, 'Long "BuildUp" phase w/Debilitate', RunUnattended)
    }

    ; Section 4 (PreBurst)
    if (modeVal <= 4 or (onlyMode = true and modeVal = 4)) {
        UseSet(6, .1666, "Pre-burst 'Charge Weapon'", RunUnattended)
        UseSet(7, .1666, "Pre-burst 'Void Mana'", RunUnattended)
        UseSet(8, .1666, "Pre-burst 'Burst'", RunUnattended)
    }

    ; Section 5 (PetXp)
    if (modeVal <= 5 or (onlyMode = true and modeVal = 5)) {
        UseSet(5, Sqrt(durationMult), "Pre-burst 'Pet Leveling'", RunUnattended)
    }

    ; Section 6 (Burst)
    if (modeVal <= 6 or (onlyMode = true and modeVal = 6)) {
        UseSet(6, .1666, "Burst 'Charge Weapon'", RunUnattended)
        UseSet(7, .5, "Burst 'Void Mana'", RunUnattended)
        UseSet(8, .5, "Burst 'Burst'", RunUnattended)
    }

    ; Section 7 (Exile)
    if (modeVal <= 7 or (onlyMode = true and modeVal = 7)) {
        SetTimer(() => AutoFarm(durationMult, "Full", RunUnattended), 1000)
    }
}



; TODO: Document and clean up this file
;@region Hotkeys
#HotIf WinActive("ahk_exe IdleWizard.exe")

`::ToggleFunc(AutoBuyAndUpgrade, 'AutoBuyAndUpgrade', 100, 1)
!`::ToggleFunc(() => AutoBuyAndUpgrade(0, 250, true), 'AutoBuyAndUpgrade', 100, 1)
F11::AutoFarm(5, "Full", true)
F12::AutoFarm(5, "BuildUp", false)

F1::SelectSet('1')
F2::SelectSet('2')
F3::SelectSet('3')
F4::SelectSet('4')
F5::SelectSet('5')
F6::SelectSet('6')
F7::SelectSet('7')
F8::SelectSet('8')
F9::SelectSet('9')
F10::SelectSet('0')

#HotIf
;@endRegion
