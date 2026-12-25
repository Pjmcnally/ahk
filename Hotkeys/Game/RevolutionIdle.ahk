; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\Mouse.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Keyboard.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Timers.ahk"
;@endregion Includes

;@region Zodiac
/**
 * Drags the zodiac result to redistribution and clicks the redistribution controls.
 */
RefineZodiac() {
    wait := 100
    keyDelay := 4
    mouseMode := "Left"
    originalSendMode := A_SendMode

    ; Set SendMode to "Event" to work in game
    SendMode "Event"

    ; Move item from "Results" to "Redistribute"
    MouseClickDrag(mouseMode, 535, 1275, 535, 905, keyDelay)

    ; Click "Redistribute"
    Mouse.ClickWait(545, 1145, 1, wait)

    ; Mouse over result
    Mouse.ClickWait(535, 1275, 0, wait)

    ; Restore SendMode to default for consistency.
    SendMode originalSendMode
}

/**
 * Runs zodiac refinement the specified number of times.
 * @param {Integer} loopCount Number of refinements to attempt.
 */
RefineZodiacLoop(loopCount) {
    i := 0
    while (i < loopCount) {
        RefineZodiac()
        i += 1
    }
}
;@endregion Zodiac

;@region Minerals
/**
 * Opens mineral polishing and attempts three prestige clicks before closing it.
 * @param {TimeSpan} wait Delay passed to the mouse helper after each click.
 */
UpgradePolish(wait) {
    ;@region HelperFunctions
    /**
     * Opens the polishing screen.
     * @param {TimeSpan} wait Delay after the click.
     */
    ClickPolish(wait) {
        Mouse.ClickWait(1880, 1100, 1, wait)
    }

    /**
     * Clicks the polishing prestige control.
     * @param {TimeSpan} wait Delay after the click.
     */
    ClickPrestige(wait) {
        Mouse.ClickWait(1425, 475, 1, wait)
    }

    /**
     * Clicks the control to spend polishing prestige.
     * @param {TimeSpan} wait Delay after the click.
     */
    SpendPrestige(wait) {
        Mouse.ClickWait(1875, 1245, 1, wait)
    }

    /**
     * Closes the polishing screen.
     * @param {TimeSpan} wait Delay after the click.
     */
    ExitPolish(wait) {
        Mouse.ClickWait(2100, 350, 1, wait)
    }

    /**
     * Selects a weapon on the polishing screen.
     * @param {String} weapon One of "Sword", "Axe", "Spear", "Bow", or "Knuckles".
     * @param {TimeSpan} wait Delay after the click.
     */
    ClickWeapon(weapon, wait) {
        y := 900

        switch weapon {
            case "Sword":
                x := 200
            case "Axe":
                x := 525
            case "Spear":
                x := 865
            case "Bow":
                x := 1195
            case "Knuckles":
                x := 1520
        }

        Mouse.ClickWait(x, y, 1, wait)
    }
    ;@endregion HelperFunctions

    ClickPolish(wait)
    ; ClickWeapon("Sword", wait)
    Loop 3 {
        ClickPrestige(wait)
        ; SpendPrestige(wait)
    }

    ; weaponArray := ["Axe", "Spear", "Bow", "Knuckles"]
    ; for i, val in weaponArray {
    ;     ClickWeapon(val, wait)
    ;     SpendPrestige(wait)
    ; }

    ExitPolish(wait)
}

/**
 * Opens mineral refining, clicks prestige and confirmation, and closes the screen.
 * @param {TimeSpan} wait Delay passed to the mouse helper after each click.
 */
RefineMinerals(wait) {
    ;@region HelperFunctions
    /**
     * Opens the mineral refining screen.
     * @param {TimeSpan} wait Delay after the click.
     */
    ClickRefine(wait) {
        Mouse.ClickWait(1880, 1190, 1, wait)
    }

    /**
     * Clicks the mineral refining prestige control.
     * @param {TimeSpan} wait Delay after the click.
     */
    ClickRefinePrestige(wait) {
        Mouse.ClickWait(1945, 545, 1, wait)
    }

    /**
     * Confirms mineral refining.
     * @param {TimeSpan} wait Delay after the click.
     */
    ConfirmRefine(wait) {
        Mouse.ClickWait(1575, 835, 1, wait)
    }

    /**
     * Closes the mineral refining screen.
     * @param {TimeSpan} wait Delay after the click.
     */
    ExitRefine(wait) {
        Mouse.ClickWait(75, 315, 1, wait)
    }
    ;@endregion HelperFunctions

    ClickRefine(wait)
    ClickRefinePrestige(wait)
    ConfirmRefine(wait)
    ExitRefine(wait)
}

/**
 * Upgrades polish and attempts to start a refinement countdown.
 * The countdown call uses an outdated timer signature.
 * @param {TimeSpan} refineDelay Countdown duration.
 * @param {TimeSpan} wait Delay passed to the mouse helper after each click.
 */
AutoRefine(refineDelay, wait) {
    UpgradePolish(wait)

    Timers.ToolTipCountDown(refineDelay, "Time until Refine: {:d}s", () => RefineMinerals(wait))
}

/**
 * Repeatedly upgrades polish, waits with a tooltip, and refines minerals.
 * @param {Number} [refineDelay=0] Delay between polishing and refining, in seconds.
 * @param {TimeSpan|Number} [wait=250] Delay passed to the mouse helper, which requires a TimeSpan.
 */
AutoRefineLoop(refineDelay := 0, wait := 250) {
    while true {
        UpgradePolish(wait)

        startTime := A_TickCount
        duration := refineDelay * 1000

        while (A_TickCount - startTime < duration) {
            elapsed := A_TickCount - startTime
            remaining := Round((duration - elapsed) / 1000)

            ToolTip(Format("Time until Refine: {:d}s", remaining), 0, 0)
            Sleep(100)
        }

        ToolTip()
        RefineMinerals(wait)
        Sleep(500) ; Extra sleep for stability to allow changing screens before looping.
    }
}
;@endregion Minerals

;@region Tarot
/**
 * Clicks the tarot activation control.
 */
ActivateTarot() {
    wait := 500
    Mouse.ClickWait(1925, 1300, 1, wait)
}

/**
 * Calculates the screen coordinates of a tarot card.
 * @param {Object} cardInfo Card information with a zero-based Number property.
 * @returns {Object} An object containing x and y coordinates.
 */
GetTarotLocation(cardInfo) {
    xBase := 145
    yBase := 495

    xStep := 225
    yStep := 335

    xRowMax := 7

    xLocation := xBase + (Mod(cardInfo.Number, 7) * xStep)
    yLocation := yBase + (Floor(cardInfo.Number / 7) * yStep)

    return {
        x: xLocation,
        y: yLocation
    }
}

/**
 * Clicks a tarot card at its calculated location.
 * @param {Object} cardInfo Card information with a zero-based Number property.
 */
SelectTarot(cardInfo) {
    wait := 500

    location := GetTarotLocation(cardInfo)
    Mouse.ClickWait(location.x, location.y, 1, wait)
}

/**
 * Sorts the configured tarot cards by priority and activates those marked active.
 */
AutomateTarot() {
    cardInfo := [
        {
            Name: "The Fool",
            Active: true,
            Number: 0,
            Note: "Use on CD - Essential",
            Priority: 1
        },
        {
            Name: "The Magician",
            Active: true,
            Number: 1,
            Note: "Use after 'The Star' to push Water element levels",
            Priority: 2
        },
        {
            Name: "The High Priestess",
            Active: true,
            Number: 2,
            Note: "Use on CD - minor buff",
            Priority: 3
        },
        {
            Name: "The Empress",
            Active: true,
            Number: 3,
            Note: "Irrelevant",
            Priority: 4
        },
        {
            Name: "The Emperor",
            Active: true,
            Number: 4,
            Note: "Irrelevant",
            Priority: 5
        },
        {
            Name: "The Heirophant",
            Active: false,
            Number: 5,
            Note: "Best used after a long RFP run paired with 'Death'",
            Priority: 6
        },
        {
            Name: "The Lovers",
            Active: true,
            Number: 6,
            Note: "Best used as part of long RFP run to boost Merge Levels",
            Priority: 7
        },
        {
            Name: "The Chariot",
            Active: true,
            Number: 7,
            Note: "Use on CD - Essential",
            Priority: 8
        },
        {
            Name: "Justice",
            Active: false,
            Number: 8,
            Note: 'Irrelevant except for achievement to get SPM > 10000',
            Priority: 9
        },
        {
            Name: "The Hermit",
            Active: true,
            Number: 9,
            Note: "Boosts all other arcana. Best used before other big combos",
            Priority: 0 ; Use first to boost all subsequent cards
        },
        {
            Name: "Wheel of Fortune",
            Active: false,
            Number: 10,
            Note: "Irrelevant - Coin flip gambling with no edge for profit",
            Priority: 10
        },
        {
            Name: "Strength",
            Active: true,
            Number: 11,
            Note: "Best used with long push runs to boost attack",
            Priority: 11
        },
        {
            Name: "The Hanged Man",
            Active: true,
            Number: 12,
            Note: "Best used with long push runs for a small speed boost",
            Priority: 12
        },
        {
            Name: "Death",
            Active: true,
            Number: 13,
            Note: "Best used after a long push run with 'Heirophant'",
            Priority: 13
        },
        {
            Name: "Temperance",
            Active: false,
            Number: 14,
            Note: "Best used with Star to print 'Pieces' zodiac",
            Priority: 14
        },
        {
            Name: "The Devil",
            Active: true,
            Number: 15,
            Note: "Use on CD - Essential (bonus builds up very slowly but compounds over time)",
            Priority: 21 ; Use last in case it gets the "Block Arcana" penalty
        },
        {
            Name: "The Tower",
            Active: false,
            Number: 16,
            Note: "Actively bad unless you are setup for it",
            Priority: 15
        },
        {
            Name: "The Star",
            Active: false,
            Number: 17,
            Note: "Used to push Water element with 'Magician'",
            Priority: 16
        },
        {
            Name: "The Moon",
            Active: true,
            Number: 18,
            Note: "Use on CD - very small buff",
            Priority: 17
        },
        {
            Name: "The Sun",
            Active: true,
            Number: 19,
            Note: "Use on CD - Essential",
            Priority: 18
        },
        {
            Name: "Judgement",
            Active: true,
            Number: 20,
            Note: "Actively bad unless you are setup for it",
            Priority: 19
        },
        {
            Name: "The World",
            Active: false,
            Number: 21,
            Note: "Very good. Use after using other arcana to re-cast them instantly",
            Priority: 20
        }
    ]

    cardInfo.SortObjects("Priority")
    for i, card in cardInfo {
        if (card.Active) {
            SelectTarot(card)
            ActivateTarot()
        }
    }
}

;@endregion Tarot

;@region Particles
/**
 * Applies the configured particle modes, rank-ups, and level-ups.
 */
AutomateParticles() {
    static delay := TimeSpan.FromMilliseconds(100) ; Pause between actions
    static minElapsedTime := TimeSpan.FromSeconds(1) ; Minimum time to display each particle
    static particles := [
        {
            name: "alpha",
            show: false,
            rankUp: false,
            levelUp: false,
            rankButton: [
                200,
                515
            ],
            modeButton: [
                115,
                640
            ]
        },
        {
            name: "beta",
            show: false,
            rankUp: false,
            levelUp: false,
            rankButton: [
                655,
                515
            ],
            modeButton: [
                215,
                640
            ]
        },
        {
            name: "gamma",
            show: false,
            rankUp: false,
            levelUp: false,
            rankButton: [
                1100,
                515
            ],
            modeButton: [
                315,
                640
            ]
        },
        {
            name: "delta",
            show: true,
            rankUp: true,
            levelUp: true,
            rankButton: [
                1520,
                515
            ],
            modeButton: [
                415,
                640
            ]
        }
    ]

    for _, particle in particles {
        if !(particle.rankUp || particle.levelUp || particle.show) {
            continue
        }

        startTime := A_TickCount
        ; Activate the particle mode button before any other actions
        Mouse.ClickWait(particle.modeButton[1], particle.modeButton[2], 1, delay)

        if (particle.rankUp) {
            ; click to rank up particle
            Mouse.ClickWait(particle.rankButton[1], particle.rankButton[2], 1, delay)
            ; click to confirm rank up
            Mouse.ClickWait(1700, 775, 1, delay)
        }

        if (particle.levelUp) {
            ; Click to level up all generators in reverse order by cost.
            Mouse.ClickWait(1830, 1280, 1, delay)
            Mouse.ClickWait(1300, 1280, 1, delay)
            Mouse.ClickWait(1830, 930, 1, delay)
            Mouse.ClickWait(1300, 930, 1, delay)
        }

        endTime := A_TickCount
        elapsedTime := TimeSpan.FromMilliseconds(endTime - startTime)
        if (elapsedTime.IsLessThan(minElapsedTime)) {
            Timers.SleepTimeSpan(minElapsedTime.Subtract(elapsedTime))
        }
    }
}

;@endregion Particles

;@region Hotkeys
#HotIf WinActive("ahk_exe Revolution Idle.exe")
F12::Timers.ToggleFunc(AutomateParticles, "Automated Particles", TimeSpan.FromMilliseconds(100), , true)
; F2::ToggleFunc(() => UpgradeDilation([1, 2]), "Upgrade Dilation (1 & 2)", 250)
; F1::ToggleFunc(AutomateTarot, "Automated Tarot", 15000)

#HotIf
;@endregion Hotkeys
