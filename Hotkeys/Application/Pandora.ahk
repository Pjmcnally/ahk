;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes"
#Include "AppController.ahk"
#Include "Validate.ahk"
;@endregion Includes

;@region Class Pandora
/**
 * Singleton controller for the Windows 10/11 Pandora UWP app.
 * Handles media keys, UWP launching, window snapping, and auto-closing on system idle.
 * @extends AppController
 */
class Pandora extends AppController {
    /**
     * Creates the global Pandora controller on startup.
     */
    static __New() {
        global PandoraObj := this("ahk_exe Pandora.exe")
    }

    /**
     * Initializes Pandora-specific settings and binds the idle check timer.
     * @param {String} winTitle - AHK WinTitle criteria.
     */
    __New(winTitle) {
        this.LaunchCmd := '
        (
            $app = Get-StartApps | Where-Object { $_.Name -like "*Pandora*" } | Select-Object -First 1
            if ($app) {
                Start-Process "shell:AppsFolder\$($app.AppID)"
                exit 0
            } else {
                exit 1
            }
        )'
        super.__New(winTitle, this.LaunchCmd)

        this.SmallWait := 100
        this.IdleCheckFrequency := 300000  ; 5 minutes
        this.IdlePeriod := 1800000         ; 30 minutes
        this.IdleTimer := ObjBindMethod(this, "CheckIdle")
        if WinExist(this.WinTitle)
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
    }

    /**
     * Toggles play/pause on the active Pandora session, or launches it minimized if closed.
     */
    PlayPause() {
        if WinExist(this.WinTitle) {
            Send("{Media_Play_Pause}")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
        } else {
            this.RunMin()
        }
    }

    /**
     * Skips to the next track, or launches Pandora minimized if closed.
     */
    Next() {
        if WinExist(this.WinTitle) {
            Send("{Media_Next}")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
        } else {
            this.RunMin()
        }
    }

    /**
     * Launches Pandora, starts playback if necessary, and minimizes its snapped window.
     */
    RunMin() {
        previousWindow := WinExist("A")
        hwnd := 0
        try {
            this.Launch(false)
            hwnd := WinWait(this.WinTitle, , 15)
            if !hwnd
                throw TargetError("Pandora did not open within 15 seconds.")
            WinActivate(hwnd)
            if !WinWaitActive(hwnd, , 5)
                throw TargetError("Could not activate Pandora.")
            if !this.Snap()
                throw Error("Could not position Pandora on the target monitor.")
            if !this.CheckLoggedIn()
                throw Error("Pandora did not reach the Now Playing screen.")

            startTime := A_TickCount
            playSent := false
            playing := false
            while (A_TickCount - startTime < 15000) {
                if !WinActive(hwnd)
                    throw Error("Pandora lost focus before playback started.")
                state := this.GetPlaybackState()
                if (state = "Playing") {
                    playing := true
                    break
                }
                if (state = "Paused" && !playSent) {
                    Send("{Media_Play_Pause}")
                    playSent := true
                }
                Sleep(250)
            }
            if !playing
                throw Error("Could not confirm Pandora playback.")

            WinMinimize(hwnd)
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
        } finally {
            if (previousWindow && previousWindow != hwnd && WinExist(previousWindow))
                WinActivate(previousWindow)
        }
    }

    /**
     * Selects a non-primary monitor when available, otherwise the primary monitor.
     * @param {Integer} monitorCount Number of connected monitors.
     * @param {Integer} primaryMonitor Primary monitor number.
     * @returns {Integer} Target monitor number.
     */
    static _SelectMonitor(monitorCount, primaryMonitor) {
        return monitorCount > 1 ? (primaryMonitor = 1 ? 2 : 1) : primaryMonitor
    }

    /**
     * Snaps Pandora to a zone on a non-primary monitor, or the primary monitor if alone.
     * @param {String} [position=this.DefaultSnap] Target snap zone.
     * @param {Boolean} [waitForWindow=false] Whether to wait up to 5 seconds for the window.
     * @returns {Boolean} True if the window was positioned accurately; otherwise false.
     */
    Snap(position := this.DefaultSnap, waitForWindow := false) {
        monitor := Pandora._SelectMonitor(MonitorGetCount(), MonitorGetPrimary())
        return super.Snap(position, waitForWindow, monitor)
    }

    /**
     * Launches and restores Pandora if closed; otherwise toggles its window state.
     * @param {String} [position=this.DefaultSnap] Target snap zone on the selected monitor.
     */
    Toggle(position := this.DefaultSnap) {
        if !WinExist(this.WinTitle) {
            this.RunMin()
            this.RestoreAndSnap(position)
        } else {
            super.Toggle(position)
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
        }
    }

    /**
     * Closes Pandora and stops its idle timer after the window closes.
     */
    Stop() {
        this.Kill()
        if !WinWaitClose(this.WinTitle, , 5)
            throw Error("Pandora did not close within 5 seconds.")
        SetTimer(this.IdleTimer, 0)
    }


    /**
     * Timer callback that closes Pandora if the system has been idle past `IdlePeriod`,
     * and stops the timer once Pandora is no longer running.
     */
    CheckIdle() {
        if (A_TimeIdle > this.IdlePeriod) {
            this.Stop()
        }

        if !WinExist(this.WinTitle)
            SetTimer(this.IdleTimer, 0)
    }

    /**
     * Samples the play/pause button. Returns an empty string while the control is not recognizable.
     * @returns {String} "Playing", "Paused", or "".
     */
    GetPlaybackState() {
        if !WinActive(this.WinTitle)
            throw TargetError("Pandora must be active to check playback.")
        prevCoordMode := A_CoordModePixel
        CoordMode("Pixel", "Screen")

        try {
            WinGetPos(&x, &y, &width, &height, this.WinTitle)
            color := PixelGetColor(x + width // 2, y + height - 40)
        } finally {
            CoordMode("Pixel", prevCoordMode)
        }
        if (color = 0x224099)
            return "Playing"
        if (color = 0xFFFFFF)
            return "Paused"
        return ""
    }

    /**
     * Checks whether the active Pandora window is playing.
     * @returns {Boolean} True if playing; otherwise false.
     */
    IsPlaying() {
        state := this.GetPlaybackState()
        if (state = "")
            throw Error("Could not determine Pandora playback state.")
        return state = "Playing"
    }

    /**
     * Waits up to 15 seconds to confirm Pandora is logged in and displaying track info.
     * @returns {Boolean} True if logged in; otherwise false.
     */
    CheckLoggedIn() {
        startTime := A_TickCount
        while (A_TickCount - startTime < 15000) {
            if InStr(WinGetTitle(this.WinTitle), "Now Playing")
                return true
            Sleep(this.SmallWait)
        }
        return false
    }
}
;@endregion Class Pandora

;@region Hotkeys
F7::PandoraObj.playPause()       ; Plays/Pause the current song in the Pandora client
F8::PandoraObj.Next()            ; Skip the current song
^F7::PandoraObj.Toggle()         ; Toggle the Pandora window
^!F7::PandoraObj.Stop()          ; Close Pandora
;@endregion Hotkeys
