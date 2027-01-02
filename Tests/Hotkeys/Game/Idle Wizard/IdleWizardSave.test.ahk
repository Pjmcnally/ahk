/*
Purpose:
    Tests reading IdleWizard saves and saving on demand, using a temporary save file.
    The Enter key press is replaced, so no input is sent.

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
class IdleWizardSaveTest {
    RunChecks() {
        ; {"Hero": 16, "Mana": {"Mantissa": 2.5, "Exponent": 1230}, "ChoosenSpells": [81, 4]}
        fixture := "H4sIAAAAAAACCqtW8kgtyleyUjA001FQ8k3MSwSyq0GMksziYhDHSM8UKONaUZCfl5pXAlJpZGxQCxRyzsjPL07NCy5IzckpBopHWxjqKJjE1gIACc5BdFMAAAA="
        saveFolder := A_Temp "\IdleWizardSaveTest_" A_ScriptHwnd
        savePath := saveFolder "\user\save.dat"
        lock := DesktopTestLock()
        try {
            DirCreate(saveFolder "\user")
            FileAppend(fixture, savePath, "UTF-8-RAW")
            values := IdleWizard.ReadSave(["Hero", "Mana", "ChoosenSpells"], savePath)
            TestAssert.That(values["Hero"] = 16 && values["Mana"] = 1230 && values["ChoosenSpells"] = "81,4",
                "Numbers, exponents and arrays must be read from the save")

            failed := false
            try IdleWizard.ReadSave(["Missing"], savePath)
            catch Error
                failed := true
            TestAssert.That(failed, "An unknown field must be reported")

            activeWindow := WinExist("A")
            TestAssert.That(activeWindow, "An active window is required for the save test")
            IdleWizard.WindowTitle := "ahk_id " activeWindow
            IdleWizard.SaveFolder := saveFolder
            TestAssert.That(IdleWizard.FindSaveFile() = savePath, "The save must be found in its user folder")
            FileSetTime(DateAdd(A_Now, -60, "Seconds"), savePath)
            IdleWizard.DefineProp("_SendKey", { Call: (This, Keys) => SetTimer(() => FileSetTime(A_Now, savePath), -200) })
            started := A_TickCount
            IdleWizard.ForceSave()
            TestAssert.That(A_TickCount - started >= 150, "ForceSave must wait for the save file to change")

            IdleWizard.DefineProp("_SendKey", { Call: (This, Keys) => "" })
            FileSetTime(DateAdd(A_Now, -60, "Seconds"), savePath)
            failed := false
            try IdleWizard.ForceSave(TimeSpan.FromMilliseconds(200))
            catch TimeoutError
                failed := true
            TestAssert.That(failed && IdleWizard.InputLockCount = 0, "A missing save must time out and release input")

            clicks := 0
            heroes := []
            IdleWizard.DefineProp("SelectActor", { Call: (This, *) => clicks += 1 })
            IdleWizard.DefineProp("ClickSequence", { Call: (This, *) => clicks += 1 })
            IdleWizard.DefineProp("ForceSave", { Call: (This) => "" })
            IdleWizard.DefineProp("ReadSave", { Call: (This, *) => Map("Hero", heroes.RemoveAt(1)) })

            heroes := [3, 16]
            IdleWizard.SelectCharacter("Archon")
            TestAssert.That(clicks = 2, "A wrong character must be retried")

            clicks := 0
            heroes := [3, 3]
            failed := false
            try IdleWizard.SelectCharacter("Archon")
            catch Error
                failed := true
            TestAssert.That(failed && clicks = 2, "A second wrong character must stop with an error")

            clicks := 0
            failed := false
            try IdleWizard.SelectCharacter("Druid")
            catch ValueError
                failed := true
            TestAssert.That(failed && clicks = 0, "A class without a click position must not click anything")
        } finally {
            if DirExist(saveFolder)
                DirDelete(saveFolder, true)
            lock.Release()
        }
    }
}
;@endregion Tests
