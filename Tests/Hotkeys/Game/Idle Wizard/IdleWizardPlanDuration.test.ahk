/*
Purpose:
    Tests IdleWizard plan duration estimates, countdown tooltips, pause/resume
    behavior, step transitions, cancellation, and duration formatting.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\..\Hotkeys\Game\Idle Wizard\IdleWizard.ahk"
#Include "%A_LineFile%\..\..\..\..\..\Lib\Classes\Time.ahk"
#Include "%A_LineFile%\..\..\..\..\..\Lib\Classes\Timers.ahk"
#Include "%A_LineFile%\..\..\..\..\DesktopTestLock.ahk"
#Include "%A_LineFile%\..\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

IgnoreAutoBuy(This) {
}

GetDisplayedTooltip() {
    text := ""
    for hwnd in WinGetList("ahk_class tooltips_class32 ahk_pid " DllCall("GetCurrentProcessId"))
        text .= WinGetTitle("ahk_id " hwnd) "`n" WinGetText("ahk_id " hwnd)
    return text
}

PausePlan() {
    global pausedBefore, originalTooltip, pausedTooltip
    originalTooltip := IdleWizard.LastTooltip
    IdleWizard.TogglePause()
    pausedBefore := IdleWizard.GetPlanTooltip("Paused")
    pausedTooltip := GetDisplayedTooltip()
}

CheckPausedPlan() {
    global pausedBefore, pausedTooltip, pauseStayedStill
    pauseStayedStill := IdleWizard.IsPaused && IdleWizard.GetPlanTooltip("Paused") = pausedBefore
        && GetDisplayedTooltip() = pausedTooltip
}

ResumePlan() {
    global resumedTooltip
    IdleWizard.TogglePause()
    resumedTooltip := GetDisplayedTooltip()
}

CheckRunningPlan() {
    global runningTooltip, runningRemaining, actualTooltip
    runningTooltip := IdleWizard.GetPlanTooltip("Phase = [Test]")
    runningRemaining := IdleWizard.PlanClock.TotalRemaining.TotalMilliseconds
    actualTooltip := GetDisplayedTooltip()
}

RunTestStep(Duration) {
    global cycleCount, firstRemaining, secondRemaining
    cycleCount += 1
    remaining := IdleWizard.PlanClock.TotalRemaining.TotalMilliseconds
    if (cycleCount = 1) {
        firstRemaining := remaining
        SetTimer(CheckRunningPlan, -60)
        SetTimer(PausePlan, -200)
        SetTimer(CheckPausedPlan, -1450)
        SetTimer(ResumePlan, -1550)
        IdleWizard.RunWithAutoBuy(Duration, "Phase = [Test], Step time remaining: [{}]")
    } else {
        secondRemaining := remaining
        IdleWizard.StopPlan()
    }
}

RunTestGap(Duration) {
    global gapBefore, gapAfter
    gapBefore := IdleWizard.PlanClock.TotalRemaining.TotalMilliseconds
    Sleep(200)
    gapAfter := IdleWizard.PlanClock.TotalRemaining.TotalMilliseconds
}

PauseBetweenSteps(Duration) {
    global betweenStepsTooltip
    IdleWizard.TogglePause()
    betweenStepsTooltip := GetDisplayedTooltip()
    SetTimer(ResumePlan, -200)
}

CheckNextStep(Duration) {
    global nextStepRanPaused
    nextStepRanPaused := IdleWizard.IsPaused
}

RunCancelledStep(Duration) {
    IdleWizard.RunWithAutoBuy(Duration, "Phase = [Cancel], Step time remaining: [{}]")
}

;@region Tests
class IdleWizardPlanDurationTest {
    RunChecks() {
        global cycleCount, firstRemaining, secondRemaining, pausedBefore, pauseStayedStill, runningTooltip, runningRemaining, actualTooltip, originalTooltip, pausedTooltip, resumedTooltip, gapBefore, gapAfter, nextStepRanPaused, betweenStepsTooltip
        lock := DesktopTestLock()
        try {
            IdleWizard.DefineProp("AutoBuyAndUpgrade", {
                Call: IgnoreAutoBuy
            })
            IdleWizard.GameData.Test := {
                Phases: {
                    Test: [
                        AutomationStep(RunTestStep, TimeSpan.FromMilliseconds(1400), Scale.Mult),
                        AutomationStep(RunTestGap, TimeSpan.FromMilliseconds(1000))
                    ]
                },
                Plans: {
                    Test: [
                        "Test"
                    ]
                }
            }
            TestAssert.That(IdleWizard.EstimatePlanDuration("Test", "Test", 2).TotalMilliseconds = 3800,
                "Plan estimate must include scaled durations")

            activeWindow := WinExist("A")
            TestAssert.That(activeWindow, "An active window is required for the plan test")
            IdleWizard.WindowTitle := "ahk_id " activeWindow
            cycleCount := 0
            firstRemaining := 0
            secondRemaining := 0
            pausedBefore := ""
            pauseStayedStill := false
            runningTooltip := ""
            runningRemaining := 0
            actualTooltip := ""
            originalTooltip := ""
            pausedTooltip := ""
            resumedTooltip := ""
            gapBefore := 0
            gapAfter := 0
            started := A_TickCount
            IdleWizard.ExecutePlan("Test", "Test", 1, false, true)
            elapsed := A_TickCount - started

            TestAssert.That(pauseStayedStill, "The plan tooltip must remain unchanged during a pause")
            TestAssert.That(InStr(pausedTooltip, "IdleWizard: PAUSED (Press Ctrl+Alt+p to resume)`n" originalTooltip),
                "The pause notice must precede the full countdown tooltip: " pausedTooltip)
            TestAssert.That(InStr(resumedTooltip, originalTooltip) && !InStr(resumedTooltip, "PAUSED"),
                "Resuming must restore the normal tooltip: " resumedTooltip)
            TestAssert.That(InStr(pausedBefore, "Plan time remaining: ["), "The paused tooltip must include plan time")
            TestAssert.That(InStr(runningTooltip, "Phase = [Test] , Plan time remaining: [") && runningRemaining < firstRemaining,
                "The normal tooltip must include a decreasing plan duration")
            TestAssert.That(InStr(actualTooltip, "Phase = [Test]") && InStr(actualTooltip, "Plan time remaining: ["),
                "The displayed countdown tooltip must include the phase and plan duration: " actualTooltip)
            stepPosition := InStr(actualTooltip, "Step time remaining: [")
            planPosition := InStr(actualTooltip, "Plan time remaining: [")
            popupsPosition := InStr(actualTooltip, "ClearPopups = [")
            TestAssert.That(stepPosition && stepPosition < planPosition && planPosition < popupsPosition
                && !InStr(actualTooltip, "DurationMult"), "Unexpected tooltip order or duration multiplier: " actualTooltip)
            TestAssert.That(RegExMatch(actualTooltip, "Step time remaining: \[\d+d \d{2}:\d{2}:\d{2}\]")
                && RegExMatch(actualTooltip, "Plan time remaining: \[\d+d \d{2}:\d{2}:\d{2}\]"),
                "Both tooltip durations must omit milliseconds: " actualTooltip)
            TestAssert.That(InStr(actualTooltip, "Step time remaining: [0d 00:00:01]")
                && InStr(actualTooltip, "Plan time remaining: [0d 00:00:02]"),
                "The tooltip must display distinct step and total countdowns: " actualTooltip)
            TestAssert.That(RegExMatch(pausedBefore, "Plan time remaining: \[\d+d \d{2}:\d{2}:\d{2}\]"),
                "The paused tooltip duration must omit milliseconds: " pausedBefore)
            TestAssert.That(cycleCount = 2 && firstRemaining > 2200 && secondRemaining > 2200,
                "Each repeated cycle must start with the full estimated duration")
            TestAssert.That(gapBefore - gapAfter >= 150, "The total must count down between step countdowns")
            TestAssert.That(elapsed >= 2600, "The running countdown must exclude paused time")
            TestAssert.That(!IdleWizard.IsRunning && !IdleWizard.IsCountdownActive, "Plan state must be cleared on exit")
            TestAssert.That(IdleWizard.GetPlanTooltip("Standalone") = "Standalone",
                "Standalone countdowns must not show a plan duration")

            IdleWizard.GameData.Test.Phases.Test := [
                AutomationStep(PauseBetweenSteps, TimeSpan.FromMilliseconds(100)),
                AutomationStep(CheckNextStep, TimeSpan.FromMilliseconds(100))
            ]
            nextStepRanPaused := true
            betweenStepsTooltip := ""
            IdleWizard.ExecutePlan("Test", "Test", 1, false, false)
            TestAssert.That(!nextStepRanPaused, "A new step must not start while the plan is paused")
            TestAssert.That(InStr(betweenStepsTooltip, "PAUSED") && InStr(betweenStepsTooltip, "Plan = [Test]")
                && InStr(betweenStepsTooltip, "Plan time remaining: ["),
                "Pausing between steps must preserve the plan tooltip: " betweenStepsTooltip)
            IdleWizard.GameData.Test.Phases.Test := AutomationStep(RunCancelledStep, TimeSpan.FromSeconds(1))
            SetTimer(() => IdleWizard.TogglePause(), -100)
            SetTimer(() => IdleWizard.StopPlan(), -200)
            started := A_TickCount
            IdleWizard.ExecutePlan("Test", "Test", 1, false, false)
            TestAssert.That(A_TickCount - started < 900 && !IdleWizard.IsRunning && IdleWizard.PlanClock = "",
                "Cancelling a paused countdown must stop and release the plan clock")

            IdleWizard.IsRunning := true
            IdleWizard.PlanClock := CountdownClock(TimeSpan.FromMilliseconds(93784567))
            IdleWizard.PlanClock.SetPaused(true)
            TestAssert.That(IdleWizard.GetPlanTooltip("Paused") = "Paused , Plan time remaining: [1d 02:03:04]",
                "Plan duration formatting must retain days and truncate milliseconds")
            IdleWizard.IsRunning := false
            IdleWizard.PlanClock := ""
        } finally {
            SetTimer(CheckRunningPlan, 0)
            SetTimer(PausePlan, 0)
            SetTimer(CheckPausedPlan, 0)
            SetTimer(ResumePlan, 0)
            ToolTip()
            lock.Release()
        }
    }
}
;@endregion Tests
