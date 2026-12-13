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
     * Replaces the global `Pandora` class reference with a single initialized instance on startup.
     */
    static __New() {
        ; Pass WinTitle, Width, Height to AppController.__New()
        global PandoraObj := this("ahk_exe Pandora.exe")
    }

    /**
     * Initializes Pandora-specific settings and binds the idle check timer.
     * @param {String} winTitle - AHK WinTitle criteria.
     * @param {Integer} width - Target window width.
     * @param {Integer} height - Target window height.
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
    }

    /**
     * Toggles play/pause on the active Pandora session, or launches it minimized if closed.
     */
    PlayPause() {
        if WinExist(this.WinTitle) {
            Send("{Media_Play_Pause}")
            SetTimer(this.IdleTimer, this.IdleCheckFrequency)
        } else {
            this.Launch()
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
     * Timer callback that closes Pandora if the system has been idle past `IdlePeriod`,
     * and stops the timer once Pandora is no longer running.
     */
    CheckIdle() {
        if (A_TimeIdle > this.IdlePeriod) {
            this.Kill()
            WinWaitClose(this.WinTitle, , 5)
        }

        if !WinExist(this.WinTitle)
            SetTimer(this.IdleTimer, 0)
    }

    /**
     * Checks whether Pandora is currently playing by sampling the play/pause button pixel.
     * @returns {Boolean} True if playing; otherwise false.
     */
    IsPlaying() {
        prevCoordMode := A_CoordModePixel
        CoordMode("Pixel", "Screen")

        WinGetPos(&x, &y, &width, &height, this.WinTitle)
        buttonX := (width // 2) + x
        buttonY := (height - 40) + y
        color := PixelGetColor(buttonX, buttonY)

        CoordMode("Pixel", prevCoordMode)
        return (color == 0x994022)
    }

    /**
     * Waits up to 3 seconds to confirm Pandora is logged in and displaying track info.
     * @returns {Boolean} True if logged in; otherwise false.
     */
    CheckLoggedIn() {
        startTime := A_TickCount
        while (A_TickCount - startTime < 3000) {
            if InStr(WinGetTitle(this.WinTitle), "Now Playing")
                return true
            Sleep(this.SmallWait)
        }
        return false
    }
}
;@endregion Class Pandora


class WindowManagerInterface {
    __New(windowList) {
        This.WindowList := windowList
    }

    Add(window) {
        This.WindowList.Push(window)
    }

    ResetPos() {
        for key, window in This.WindowList {
            window.SetPos(false)
        }
    }
}

; ; Hotkeys || ^ = Ctrl, ! = Alt, + = Shift
; ; ==============================================================================
F7::{
    SoundBeep()
    PandoraObj.playPause()       ; Plays/Pause the current song in the Pandora client
}
;   F8::pandora.next()            ; Skip to current song in the Pandora Client
;  ^F7::pandora.minMax()          ; Maximize or Minimize the Pandora Client
;  +F7::windowManager.ResetPos()  ; Resets positions of all windows (including Pandora)
; ^!F7::pandora.kill()            ; Close the Pandora Client
