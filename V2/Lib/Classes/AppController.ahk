#Requires AutoHotkey v2.0

/**
 * Manages positioning, resizing, and window state toggling for a target Windows application.
 */
class AppController {
    /**
     * Creates a new AppController controller instance.
     * @param {String} winTitle - AHK WinTitle criteria
     * @param {String} [launchCmd=""] - Optional executable path or command to launch the app if not running.
     * @example app := AppController("ahk_exe Pandora.exe", "C:\Path\To\Pandora.exe")
     */
    __New(winTitle, width, height, launchCmd := "") {
        this.WinTitle := winTitle
        this.LaunchCmd := launchCmd
        this.Width := width
        this.Height := height
    }

    /**
     * Dynamically retrieves the top-left work area coordinates (excluding taskbars)
     * of the leftmost connected monitor.
     * @type {Object}
     * @property {Integer} x - Leftmost X coordinate.
     * @property {Integer} y - Top Y coordinate.
     */
    LeftmostWorkArea {
        get {
            minLeft := 999999, topY := 0
            Loop MonitorGetCount() {
                MonitorGetWorkArea(A_Index, &left, &top)
                if (left < minLeft) {
                    minLeft := left
                    topY := top
                }
            }
            return {
                x: minLeft,
                y: topY
            }
        }
    }

    /**
     * Calculates the pixel offset caused by Windows 10/11 invisible drop-shadow borders
     * so windows align flush against screen edges.
     * @param {Integer} hwnd - Unique window handle (HWND).
     * @returns {Object} An object containing `{ x: Integer, y: Integer }` pixel offsets.
     */
    GetBorderOffset(hwnd) {
        rect := Buffer(16, 0), frame := Buffer(16, 0)
        DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect)
        ; DWMWA_EXTENDED_FRAME_BOUNDS = 9
        if (DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", frame, "UInt", 16) == 0) {
            return {
                x: NumGet(rect, 0, "Int") - NumGet(frame, 0, "Int"),
                y: NumGet(rect, 4, "Int") - NumGet(frame, 4, "Int")
            }
        }
        return {
            x: 0,
            y: 0
        }
    }

    /**
     * Restores, moves, and resizes the target window to the top-left corner of the leftmost monitor.
     * @param {Boolean} [waitForWindow=false] - Whether to wait up to 5 seconds for the window to appear.
     * @returns {Boolean} True if the window was positioned accurately; otherwise false.
     */
    SnapTopLeft(waitForWindow := false) {
        hwnd := waitForWindow ? WinWait(this.WinTitle, , 5) : WinExist(this.WinTitle)
        if !hwnd
            return false

        if (WinGetMinMax(hwnd) != 0)
            WinRestore(hwnd)

        pos := this.LeftmostWorkArea
        offset := this.GetBorderOffset(hwnd)

        targetX := pos.x + offset.x
        targetY := pos.y + offset.y

        Loop 10 {
            WinGetPos(&curX, &curY, &curW, &curH, hwnd)
            if (curX == targetX && curY == targetY && curW == this.Width && curH == this.Height)
                return true

            WinMove(targetX, targetY, this.Width, this.Height, hwnd)
            Sleep(50)
        }
        return false
    }

    /**
     * Toggles the application state: launches it if closed, minimizes it if currently active,
     * or activates and snaps it into position if in the background/minimized.
     */
    Toggle() {
        if !WinExist(this.WinTitle) {
            if (this.LaunchCmd != "") {
                Run(this.LaunchCmd)
                this.SnapTopLeft(true)
            }
            return
        }

        if WinActive(this.WinTitle) {
            this.Minimize()
        } else {
            this.RestoreAndSnap()
        }
    }

    /**
     * Snaps the window to its target coordinates before minimizing it so it restores cleanly later.
     */
    Minimize() {
        if (hwnd := WinExist(this.WinTitle)) {
            this.SnapTopLeft(false)
            WinMinimize(hwnd)
        }
    }

    /**
     * Brings the window to the foreground and snaps it into its target position.
     */
    RestoreAndSnap() {
        if (hwnd := WinExist(this.WinTitle)) {
            WinActivate(hwnd)
            this.SnapTopLeft(false)
        }
    }

    /**
     * Gracefully closes the target window if it exists.
     */
    Kill() {
        if (hwnd := WinExist(this.WinTitle))
            WinClose(hwnd)
    }
}
