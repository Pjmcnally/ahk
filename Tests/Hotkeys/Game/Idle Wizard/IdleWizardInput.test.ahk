/*
Purpose:
    Tests that IdleWizard AutoBuy does not interfere with other input sequences.
    All key presses and clicks are replaced, so no input is sent.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\..\Hotkeys\Game\Idle Wizard\IdleWizard.ahk"
#Include "%A_LineFile%\..\..\..\..\DesktopTestLock.ahk"
#Include "%A_LineFile%\..\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region Tests
class IdleWizardInputTest {
    RunChecks() {
        events := []
        RecordClick(This, X, Y, *) {
            events.Push("click")
            IdleWizard.AutoBuyAndUpgrade() ; Simulate the timer firing mid-sequence
        }

        lock := DesktopTestLock()
        originalClickWait := Mouse.GetOwnPropDesc("ClickWait")
        try {
            IdleWizard.DefineProp("_SendKey", { Call: (This, Keys) => events.Push("key") })
            IdleWizard.DefineProp("_ClickPopup", { Call: (This) => events.Push("popup") })
            Mouse.DefineProp("ClickWait", { Call: RecordClick })
            activeWindow := WinExist("A")
            TestAssert.That(activeWindow, "An active window is required for the input test")
            IdleWizard.WindowTitle := "ahk_id " activeWindow

            IdleWizard.ClearPopups := true
            loop 6
                IdleWizard.AutoBuyAndUpgrade()
            TestAssert.That(Count(events, "key") = 6 && Count(events, "popup") = 1,
                "Popup clicks must be throttled without slowing key presses")

            events := []
            IdleWizard.ClearPopups := false
            autoBuy := () => IdleWizard.AutoBuyAndUpgrade()
            Timers.ToggleFunc(autoBuy, "AutoBuyAndUpgrade", TimeSpan.FromSeconds(60), , , false)
            events := []
            IdleWizard.SelectActor([{ X: 1, Y: 1 }, { X: 2, Y: 2 }],
                TimeSpan.FromMilliseconds(50), TimeSpan.FromMilliseconds(25))
            TestAssert.That(Count(events, "click") = 2 && events.Length = 2,
                "AutoBuy must send nothing during a click sequence")
            TestAssert.That(Timers.ActiveTimers.Has("AutoBuyAndUpgrade"),
                "A manually started AutoBuy must still be running after the step")
            TestAssert.That(IdleWizard.InputLockCount = 0, "The input lock must be released")
        } finally {
            Timers.StopAll()
            Mouse.DefineProp("ClickWait", originalClickWait)
            ToolTip()
            lock.Release()
        }

        Count(items, value) {
            total := 0
            for item in items
                total += item = value
            return total
        }
    }
}
;@endregion Tests
