#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\..\Lib\Internal"
#Include "Keyboard.ahk"
#Include "Mouse.ahk"
#Include "Array.ahk"
#Include "Time.ahk"

SelectSet(key, delay:=50) {
    Keyboard.SendWait('{q down}', delay)
    Keyboard.SendWait(key, delay)
    Keyboard.SendWait('{q up}', delay)
}

UseSet(key, duration, message := "", RunUnattended := false) {
    messageA := Format("Set=[{}]", key)
    messageB := "Time remaining: [{:d}s]"
    messageArray := [messageA, messageB, message]
    message := messageArray.Join(', ')

    SelectSet(key)
    TooltipCountdown(duration * 60, message)
    AutoBuyAndUpgrade(duration, 250, RunUnattended)
}

AutoBuyAndUpgrade(duration := 0, delay:=250, runUnattended:=false) {
    endTime := A_TickCount + (duration * 60 * 1000)

    while (duration = 0 or A_TickCount <= endTime) {
        ControlSend("b", , "ahk_exe IdleWizard.exe")
        Sleep(delay)
        ControlSend("{Up}", , "ahk_exe IdleWizard.exe")
        Sleep(delay)
        ; Click is only required if the process is running unattended to clear trials completion popup.
        if(WinActive("ahk_exe IdleWizard.exe") and runUnattended) {
            Mouse.ClickWait("1875", "1275", 1, delay)
        }
    }
}

AutoFarm(durationMult, mode, RunUnattended := false, onlyMode:=false) {
    delay := 250
    modes := Map(
        "Full", 0,
        "Start", 1,
        "Quick", 2,
        "BuildUp", 3,
        "PreBurst", 4,
        "PetXp", 5,
        "Burst", 6,
        "Exile", 7
    )

    if (!modes.Has(mode)) {
        throw "Invalid mode provided."
    } else {
        modeVal := modes[mode]
    }

    ; durationMult should increase as Mysteries go up. Modifies short phases by the
    ; Sqrt and long phases linearly.PS formula to calculate full run duration:
    ;   $durationMult = XX; 2.2 + (2 * [Math]::Pow($durationMult, .5)) + ( 5 * $durationMult )

    ; Section 1 (start)
    if (modeVal <= 1 or (onlyMode = true and modeVal = 1)) {
        ; Exile
        Keyboard.SendWait("e", delay)
        Mouse.ClickWait(400, 900, 1, delay) ; Click "Exile" button
        ; Accept button can be in two different places depending on the game state
        ; Work from the bottom up so we don't accidentally check one of the options available to reset stats
        Mouse.ClickWait(985, 890, 1, delay) ; Click "Accept" on bottom possible location
        Mouse.ClickWait(985, 836, 1, delay) ; Click "Accept" on top possible location

        ; Select Character
        characterSelectDelay := .1
        ToolTipCountDown(characterSelectDelay * 60, "Time Until Character Select: {:d}s")
        AutoBuyAndUpgrade(characterSelectDelay) ; Wait for character to level enough to select new class
        Mouse.ClickWait(1275, 135, 1, delay, 'r')
        Mouse.ClickWait(1400, 215, 1, delay)
        Mouse.ClickWait(750, 1275, 1, delay)
    }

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

;@region Functions to move to utility class
/**
 * Displays a countdown timer inside a ToolTip.
 * @param seconds - Total duration of the countdown in seconds.
 * @param message - Optional text to display alongside the timer.
 */
TooltipCountdown(seconds, message := "Time remaining: {:d}s", callback := (*) => "") {
    ; Create a static variable to keep track of the remaining time across function calls
    static timeLeft := 0
    timeLeft := seconds

    ; Define the nested function that updates the tooltip every second
    UpdateTooltip() {
        if (timeLeft > 0) {
            toolTipMessage := Format(message, timeLeft)
            ToolTip(toolTipMessage, 0, 0)
            timeLeft -= 1 ; hard coded for 1 second
        } else {
            ToolTip() ; Turn off the tooltip when finished
            SetTimer(UpdateTooltip, 0) ; Turn off this timer
            callback()
        }
    }

    ; Run the first update immediately, then set a 1-second interval timer
    UpdateTooltip()
    SetTimer(UpdateTooltip, 1000) ; hard coded for 1 seconds (1000 milliseconds)
}

; TO DO: Migrate this to a different module.
ToggleFunc(function, name, timer:=1000, priority:=0) {
    static statusMap := Map()
    statusMap.Default := false

    ; Flip Toggle Status
    statusMap[name] := !statusMap[name]

    if (statusMap[name]) {
        SetTimer(function, timer) ; Set time to repeat execution of the function.
        ToolTip("Running: " . name, 0, 0)
        if timer > 0 { ; Execution function immediately or it will need to wait for the time to expire first.
            function()
        }
    } else {
        ; Clear Timer and ToolTip.
        SetTimer(function, 0)
        ToolTip()
    }
}
;@endregion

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
