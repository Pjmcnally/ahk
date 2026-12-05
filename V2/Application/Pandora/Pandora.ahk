;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes"
#Include "PowerShell.ahk"
#Include "Validate.ahk"
;@endregion Includes


^!t::test()


test() {
    static pandoraController := Pandora()
    Run(pandoraController.StartCommand)
}

;@region Class Pandora
/**
 * @class Pandora This class is responsible for controlling Pandora with media keys.
 * @note Because Pandora is a Windows 10 App, it cannot be run by directly accessing the exe.
 *       Create a shortcut from shell:AppsFolder and add it to the Start menu so it can be
 *       launched via Get-StartApps.
 * @extends WindowInterface
 */
class Pandora extends WindowInterface {
    __New() {
        ; Set general attributes
        this.Window := "ahk_exe Pandora.exe"
        this.StartCommand := this.GetStartCommand()

        ; Set positions and size attributes
        This.x := This.getSysTopLeft() - 8  ; -8 makes it position flush against the edge. Not sure why.q7
        This.Height := 655
        This.Width := 860

        ; Set wait times
        This.SmallWait := 100

        ; Set time for idle checker
        This.IdleCheckFrequency := 300000 ; 5 minutes
        This.IdlePeriod := 1800000  ; 30 minutes

        ; Set timer attribute / Start timer
        This.Timer := ObjBindMethod(this, "CheckIdle")
        timer := this.Timer  ; Not sure why this line is necessary but it is.
        SetTimer(timer, this.IdleCheckFrequency)
    }

    playPause() {
        /*  Play or Pause current song.
        */
        if WinExist(This.Window) {
            Send("{Media_Play_Pause}")
        } else {
            This.runMin()
        }

        ; Set/Update timer
        timer := this.Timer
        SetTimer(timer, this.IdleCheckFrequency)
    }

    next() {
        /*  Skip current song.
        */
        if WinExist(This.Window) {
            Send("{Media_Next}")
        } else {
            This.runMin()
        }
    }

    /*  Run then minimize Pandora.*/
    runMin() {
        previouslyActive := WinGetTitle("A")
        psScript := '
        (
            $app = Get-StartApps | Where-Object { $_.Name -like "*Pandora*" } | Select-Object -First 1
            if ($app) {
                Start-Process "shell:AppsFolder\$($app.AppID)"
                exit 0
            } else {
                exit 1
            }
        )'

        ; Run Pandora with an early exit and error if it fails
        result := PowerShell.RunHidden(psScript)
        if (result != 0) {
            throw OsError("PowerShell was not able to start Pandora")
        }
        if !(WinWait(this.Window, , 2)) {

        }

        This.SetPos(true)
        WinActivate(previouslyActive)

        ; Check if Pandora is Logged in and ready to go
        if (This.CheckLoggedIn()) {
            startTime := A_TickCount
            maxRetryDur := 10000  ; Try for 10 seconds then give up
            while ((A_TickCount - startTime < maxRetryDur) and ( not This.IsPlaying())) {
                This.playPause()
                Sleep(500)
            }

            if (This.IsPlaying()) {
                WinMinimize(This.Window)
            }
        }
    }

    reset() {
        /*  Kill and then restart the active Pandora window
        */
        if WinExist(This.Window) {
            WinClose(This.Window)
            WinWaitClose(This.Window)
        }

        This.runMin()
    }

    CheckIdle() {
        ; Check if idle period longer than desired. If yes kill Pandora
        if (A_TimeIdle > This.IdlePeriod) {
            this.kill()
            Sleep(10000) ; Wait 10 seconds
        }

        ; Check if Pandora not running. If yes, kill timer.
        if (!(WinExist(this.Window))) {
            timer := this.Timer
            SetTimer(timer, 0)  ; Turn off timer
        }
    }

    IsPlaying() {
        ; 0x994022 ; Color when playing
        ; 0xFFFFFF ; Color when paused

        prevCoordMode := A_CoordModePixel
        CoordMode("Pixel", "Screen")

        WinGetPos(&X, &Y, &Width, &Height, This.Window)
        button_x := (Width // 2) + X
        button_y := (Height - 40) + Y
        OutputVar := PixelGetColor(button_x, button_y) ; V1toV2: Now returns RGB instead of BGR

        CoordMode("Pixel", prevCoordMode)
        return (OutputVar = 0x994022)
    }

    CheckLoggedIn() {
        ; Check if Pandora is already logged in.
        StartTime := A_TickCount
        MaxWaitTime := 3000
        loggedIn := False
        While (A_TickCount - StartTime < MaxWaitTime) {
            title := WinGetTitle(This.Window)
            if (InStr(title, "Now Playing")) {
                loggedIn := True
                break
            }
            Sleep(This.SmallWait)
        }

        return loggedIn
    }
}

Class WindowInterface {
    __New(window) {
        this.Window := window

        ; Set positions and size attributes
        This.x := This.getSysTopLeft() - 8  ; -8 makes it position flush against the edge. Not sure why.
        This.y := 0
        This.Height := 655
        This.Width := 860

        ; Set wait times
        This.SmallWait := 100
    }

    getSysTopLeft() {
        ; Get count of monitors
        num_mons := MonitorGetCount()

        ; Loop over monitors. Find left most monitor.
        x_coords := Array()
        Loop num_mons {
            MonitorGetWorkArea(A_Index, &coordsLeft, &coordsTop, &coordsRight, &coordsBottom)
            x_coords.push(coordsLeft)
        }

        Return Min(x_coords*)
    }

    setPos(wait) {
        if (wait || WinExist(This.Window)) {
            while (!This.CheckPos()) {
                WinActivate(This.Window)
                WinMove(This.x, This.y, This.Width, This.Height, This.Window)
                Sleep(This.SmallWait)
            }
        }
    }

    checkPos() {
        ; Get current position
        WinGetPos(&tempX, &tempY, &tempW, &tempH, This.Window)

        ; Check if position is correct
        return (tempX == This.x and tempY == this.y and tempW == this.Width and tempH == This.Height)
    }

    kill() {
        /*  Kill the active Pandora window
        */
        if WinExist(This.Window) {
            WinClose(This.Window)
        }
    }

    minMax() {
        /*  Maximize or minimize the active Pandora window
        */
        if (WinExist(This.Window) && WinActive(This.Window)) {
            This.minimize()
        } else if (WinExist(This.Window) && (!WinActive(This.Window))) {
            This.maximize()
        } else {
            This.runMin()
        }
    }

    minimize() {
        This.setPos(false)
        state := WinGetMinMax(This.Window)
        while (state != -1) {
            WinMinimize(This.Window)
            Sleep(This.SmallWait)
            state := WinGetMinMax(This.Window)
        }
    }

    maximize() {
        while ( not WinActive(This.Window)) {
            WinActivate(This.Window)
            This.setPos(false)
            Sleep(This.SmallWait)
        }
    }
}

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
; ; The Pandora object is instantiated in the Auto-Execution section of Core.ahk
;   F7::pandora.playPause()       ; Plays/Pause the current song in the Pandora client
;   F8::pandora.next()            ; Skip to current song in the Pandora Client
;  ^F7::pandora.minMax()          ; Maximize or Minimize the Pandora Client
;  +F7::windowManager.ResetPos()  ; Resets positions of all windows (including Pandora)
; ^!F7::pandora.kill()            ; Close the Pandora Client
