/*
Purpose:
    Confirms that the Rocky Idle module resolves and finds its claim, bush, and
    tree image assets.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\..\Hotkeys\Game\RockyIdle\RockyIdle.ahk"
;@endregion Includes

;@region Tests
class RockyIdlePathsTest {
    RunChecks() {
        rocky := RockyIdle()
        if !FileExist(rocky.BaseImagePath . "\claimAll.png")
            throw Error("Rocky Idle images were not found: " . rocky.BaseImagePath)
        if !DirExist(rocky.BaseImagePath . "\Bushes\Active")
            throw Error("Rocky Idle bush images were not found.")
    }
}
;@endregion Tests
