/*
Purpose:
    Verifies Pandora launch, audio confirmation, media keys, window snapping,
    toggle, stop, and idle behavior using a test window and controlled methods.

Usage:
    Run Pandora.ahk with AutoHotkey v2. It creates temporary visible-state windows,
    reports failures to standard error, and closes test windows on completion.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Hotkeys\Application\Pandora.ahk"
#Include "%A_LineFile%\..\..\Lib\Classes\PowerShell.ahk"
;@endregion Includes

Assert(Condition, Message) {
    if !Condition
        throw Error(Message)
}

class TestPandora extends Pandora {
    static __New() {
    }

    __New(Window) {
        super.__New("ahk_id " Window.Hwnd)
        this.Window := Window
        this.Keys := []
        this.PlaybackState := "Paused"
        this.LaunchCount := 0
        this.StartupDelay := 0
        this.AudioAvailable := true
        this.AudioWarmup := 0
        this.AudioChecks := 0
        this.AudioCheckedWhileMinimized := true
        this.PlaySentWhileMinimized := false
    }

    Launch(waitForWindow := true) {
        this.LaunchCount += 1
        this.Window.Show("NA w500 h400")
        return this.Window.Hwnd
    }

    SendMediaKey(Key) {
        if (this.LaunchCount && this.Keys.Length = 0)
            this.PlaySentWhileMinimized := WinGetMinMax(this.Window.Hwnd) = -1
        this.Keys.Push(Key)
        if (Key = "{Media_Play_Pause}")
            this.PlaybackState := this.PlaybackState = "Playing" ? "Paused" : "Playing"
    }

    HasAudioOutput() {
        this.AudioChecks += 1
        this.AudioCheckedWhileMinimized := this.AudioCheckedWhileMinimized
            && WinGetMinMax(this.Window.Hwnd) = -1
        return this.AudioAvailable && this.PlaybackState = "Playing" && this.AudioChecks > this.AudioWarmup
    }

    WaitForAudio(timeout := 15000, interval := 250) {
        return super.WaitForAudio(100, 10)
    }

    Snap(position := this.DefaultSnap, waitForWindow := false) {
        result := super.Snap(position, waitForWindow)
        WinGetPos(&x, &y, &w, &h, this.WinTitle)
        this.Snapped := {
            x: x,
            y: y,
            w: w,
            h: h
        }
        this.SnapOffset := this.GetBorderOffset(WinExist(this.WinTitle))
        return result
    }
}

try {
    Assert(PowerShell.RunHidden("exit 7") = 7, "PowerShell exit codes must be preserved")
    unicodeCommand := 'if ("' Chr(233) '" -ne [string][char]233) { exit 3 }'
    Assert(PowerShell.RunHidden(unicodeCommand) = 0, "PowerShell commands must preserve UTF-16 text")

    window := Gui("+ToolWindow", "Pandora Now Playing test")
    window.Show("Hide w500 h400")
    controller := TestPandora(window)
    controller.PlayPause()
    Assert(controller.LaunchCount = 1 && controller.Keys.Length = 1 && controller.Keys[1] = "{Media_Play_Pause}",
        "Play must launch a closed app and start paused playback")
    Assert(WinGetMinMax(window.Hwnd) = -1, "The launched window must be minimized")
    Assert(controller.PlaySentWhileMinimized, "Playback must be started after Pandora is minimized")
    Assert(controller.AudioChecks > 0 && controller.AudioCheckedWhileMinimized,
        "Playback must be checked after Pandora is minimized")

    primary := MonitorGetPrimary()
    target := MonitorGetCount() > 1 ? (primary = 1 ? 2 : 1) : primary
    MonitorGetWorkArea(target, &left, &top, &right, &bottom)
    offset := controller.SnapOffset
    Assert(controller.Snapped.x = left + offset.left && controller.Snapped.y = top + offset.top
        && controller.Snapped.w = (right - left) // 2 + offset.right - offset.left
        && controller.Snapped.h = (bottom - top) // 2 + offset.bottom - offset.top,
        "Pandora must snap to the target monitor's top-left quarter")

    audioChecks := controller.AudioChecks
    controller.Next()
    controller.PlayPause()
    Assert(controller.Keys.Length = 3 && controller.Keys[2] = "{Media_Next}" && controller.Keys[3] = "{Media_Play_Pause}",
        "Existing windows must receive the requested media keys")
    Assert(controller.AudioChecks = audioChecks, "Media keys on an open app must not check audio")

    controller.Toggle()
    Assert(WinWaitActive(window.Hwnd, , 3), "Toggle must restore and activate a minimized window")
    controller.Toggle()
    Assert(WinGetMinMax(window.Hwnd) = -1, "Toggle must minimize an active window")

    controller.Stop()
    Assert(!WinExist(controller.WinTitle), "Stop must close Pandora")

    nextWindow := Gui("+ToolWindow", "Pandora Now Playing test")
    nextWindow.Show("Hide w500 h400")
    nextController := TestPandora(nextWindow)
    nextController.AudioWarmup := 2
    nextController.Next()
    Assert(nextController.LaunchCount = 1 && nextController.Keys.Length = 1
        && nextController.Keys[1] = "{Media_Play_Pause}" && WinGetMinMax(nextWindow.Hwnd) = -1,
        "Next must launch a closed app and start playback")
    Assert(nextController.AudioChecks = 3, "Startup must wait until audio is detected")
    nextController.IdlePeriod := -1
    nextController.CheckIdle()
    Assert(!WinExist(nextController.WinTitle), "The idle check must close an idle Pandora window")

    silentWindow := Gui("+ToolWindow", "Pandora silent test")
    silentWindow.Show("Hide w500 h400")
    silentController := TestPandora(silentWindow)
    silentController.AudioAvailable := false
    failed := false
    try silentController.PlayPause()
    catch Error as err {
        Assert(err.Message = "Could not confirm Pandora audio within 15 seconds.", "Unexpected audio timeout error")
        failed := true
    }
    Assert(failed && silentController.AudioChecks > 1 && silentController.AudioCheckedWhileMinimized,
        "Silent startup must time out after checking the minimized window")
    Assert(silentController.Keys.Length = 1, "Silent startup must not repeatedly toggle playback")
    silentWindow.Destroy()

    FileAppend("Pandora checks passed`n", "*")
    ExitApp(0)
} catch as err {
    FileAppend(err.Message "`n" err.Stack "`n", "**")
    ExitApp(1)
}
