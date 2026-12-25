/*
Purpose:
    Checks Pandora's non-primary monitor preference, primary fallback, and window placement.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Hotkeys\Application\Pandora.ahk"
#Include "%A_LineFile%\..\..\..\DesktopTestLock.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@ahkunit-ignore
class MonitorTestPandora extends Pandora {
    static __New() {
    }
}

;@region Tests
class PandoraMonitorTest {
    RunChecks() {
        lock := DesktopTestLock()
        try {
            window := ""
            try {
                TestAssert.That(Pandora._SelectMonitor(1, 1) = 1, "A single monitor must use the primary monitor")
                TestAssert.That(Pandora._SelectMonitor(2, 1) = 2, "Primary monitor 1 must use monitor 2")
                TestAssert.That(Pandora._SelectMonitor(2, 2) = 1, "Primary monitor 2 must use monitor 1")
                TestAssert.That(Pandora._SelectMonitor(3, 3) = 1, "A non-primary monitor must be selected")

                window := Gui("+ToolWindow +Resize", "Pandora monitor test")
                window.Show("NA w500 h400")
                controller := MonitorTestPandora("ahk_id " window.Hwnd)
                TestAssert.That(controller.Snap(), "Pandora's test window could not be positioned")

                primary := MonitorGetPrimary()
                target := MonitorGetCount() > 1 ? (primary = 1 ? 2 : 1) : primary
                MonitorGetWorkArea(target, &left, &top, &right, &bottom)
                offset := controller.GetBorderOffset(window.Hwnd)
                WinGetPos(&x, &y, &width, &height, window.Hwnd)
                TestAssert.That(x = left + offset.left && y = top + offset.top
                    && width = (right - left) // 2 + offset.right - offset.left
                    && height = (bottom - top) // 2 + offset.bottom - offset.top,
                    "Pandora must snap to the selected monitor's top-left quarter")

            } finally {
                if IsObject(window)
                    window.Destroy()
            }
        } finally {
            lock.Release()
        }
    }
}
;@endregion Tests
