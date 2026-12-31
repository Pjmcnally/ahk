;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\AppController.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Audio.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Validate.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Time.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Timers.ahk"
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

        this.StartupDelay := TimeSpan.FromSeconds(3)        ; Allow Pandora to initialize before the play key
        this.IdleCheckFrequency := TimeSpan.FromMinutes(5)  ; 5 minutes
        this.IdlePeriod := TimeSpan.FromMinutes(30)         ; 30 minutes
        this.IdleTimer := ObjBindMethod(this, "CheckIdle")
        if WinExist(this.WinTitle)
            SetTimer(this.IdleTimer, this.IdleCheckFrequency.TotalMilliseconds)
    }

    /**
     * Toggles play/pause on the active Pandora session, or launches it minimized if closed.
     */
    PlayPause() {
        if WinExist(this.WinTitle) {
            this.SendMediaKey("{Media_Play_Pause}")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency.TotalMilliseconds)
        } else {
            this.RunMin()
        }
    }

    /**
     * Skips to the next track, or launches Pandora minimized if closed.
     */
    Next() {
        if WinExist(this.WinTitle) {
            this.SendMediaKey("{Media_Next}")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency.TotalMilliseconds)
        } else {
            this.RunMin()
        }
    }

    /**
     * Launches and minimizes Pandora, then starts and confirms playback.
     */
    RunMin() {
        previousWindow := WinExist("A")
        hwnd := 0
        focusRestored := false
        try {
            this.Launch(false)
            hwnd := WinWait(this.WinTitle, , 15)
            if !hwnd
                throw TargetError("Pandora did not open within 15 seconds.")
            if !this.Snap()
                throw Error("Could not position Pandora on the target monitor.")
            WinMinimize(hwnd)
            if (previousWindow && previousWindow != hwnd && WinExist(previousWindow))
                WinActivate(previousWindow)
            focusRestored := true

            Sleep(this.StartupDelay.TotalMilliseconds)
            this.SendMediaKey("{Media_Play_Pause}")
            if !this.WaitForAudio()
                throw Error("Could not confirm Pandora audio within 15 seconds.")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency.TotalMilliseconds)
        } finally {
            if (!focusRestored && previousWindow && previousWindow != hwnd && WinExist(previousWindow))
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
            SetTimer(this.IdleTimer, this.IdleCheckFrequency.TotalMilliseconds)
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
     * Sends a media key.
     * @param {String} key Media key to send.
     */
    SendMediaKey(key) => Send(key)

    /**
     * Checks whether a Pandora process is producing audio.
     * @returns {Boolean} True if Pandora has audible output.
     */
    HasAudioOutput() => Audio.IsProcessAudible("Pandora.exe")

    /**
     * Waits for Pandora audio without requiring its window to stay visible.
     * @param {Integer} [timeout=15000] Maximum wait in milliseconds.
     * @param {Integer} [interval=250] Delay between audio checks in milliseconds.
     * @returns {Boolean} True if audio was detected before the timeout.
     */
    WaitForAudio(timeout := 30000, interval := 500) {
        startTime := A_TickCount
        loop {
            if this.HasAudioOutput()
                return true
            remaining := timeout - (A_TickCount - startTime)
            if (remaining <= 0)
                return false
            this.PlayPause()
            Sleep(Min(interval, remaining))
        }
    }
}
;@endregion Class Pandora

;@region Hotkeys
F7::PandoraObj.playPause()       ; Plays/Pause the current song in the Pandora client
F8::PandoraObj.Next()            ; Skip the current song
^F7::PandoraObj.Toggle()         ; Toggle the Pandora window
^!F7::PandoraObj.Stop()          ; Close Pandora
;@endregion Hotkeys
