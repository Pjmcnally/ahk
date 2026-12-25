/*
Purpose:
    Checks Pandora's non-primary monitor preference, primary fallback, and window placement.

Usage:
    Run PandoraMonitor.ahk with AutoHotkey v2. It creates and closes a temporary test window.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Hotkeys\Application\Pandora.ahk"
;@endregion Includes

Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

class MonitorTestPandora extends Pandora {
    static __New() {
    }
}

window := ""
exitCode := 0
try {
    Assert(Pandora._SelectMonitor(1, 1) = 1, "A single monitor must use the primary monitor")
    Assert(Pandora._SelectMonitor(2, 1) = 2, "Primary monitor 1 must use monitor 2")
    Assert(Pandora._SelectMonitor(2, 2) = 1, "Primary monitor 2 must use monitor 1")
    Assert(Pandora._SelectMonitor(3, 3) = 1, "A non-primary monitor must be selected")

    window := Gui("+ToolWindow +Resize", "Pandora monitor test")
    window.Show("NA w500 h400")
    controller := MonitorTestPandora("ahk_id " window.Hwnd)
    Assert(controller.Snap(), "Pandora's test window could not be positioned")

    primary := MonitorGetPrimary()
    target := MonitorGetCount() > 1 ? (primary = 1 ? 2 : 1) : primary
    MonitorGetWorkArea(target, &left, &top, &right, &bottom)
    offset := controller.GetBorderOffset(window.Hwnd)
    WinGetPos(&x, &y, &width, &height, window.Hwnd)
    Assert(x = left + offset.left && y = top + offset.top
        && width = (right - left) // 2 + offset.right - offset.left
        && height = (bottom - top) // 2 + offset.bottom - offset.top,
        "Pandora must snap to the selected monitor's top-left quarter")

    FileAppend("Pandora monitor checks passed`n", "*")
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    exitCode := 1
} finally {
    if IsObject(window)
        window.Destroy()
}
ExitApp(exitCode)
