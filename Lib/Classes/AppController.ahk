;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\PowerShell.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Validate.ahk"
;@endregion Includes

;@region Class AppController
/**
 * Manages launching, killing, positioning, resizing, and window state toggling for a target Windows application.
 */
class AppController {
    /**
     * Creates a new AppController instance.
     * @param {String} winTitle - AHK WinTitle criteria.
     * @param {String} [launchCmd=""] - Optional executable path or PowerShell command to launch the app.
     * @param {String} [defaultSnap="TopLeft"] - Default snap zone ("TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom").
     * @example app := AppController("ahk_exe Pandora.exe", "C:\Path\To\Pandora.exe", "TopLeft")
     */
    __New(winTitle, launchCmd := "", defaultSnap := "TopLeft") {
        this.WinTitle := winTitle
        this.LaunchCmd := launchCmd
        this.DefaultSnap := defaultSnap
    }

    /**
     * Dynamically retrieves the full work area bounds (excluding taskbars)
     * of the leftmost connected monitor.
     * @type {Object}
     * @property {Integer} left - Leftmost X coordinate.
     * @property {Integer} top - Top Y coordinate.
     * @property {Integer} right - Rightmost X coordinate.
     * @property {Integer} bottom - Bottom Y coordinate.
     * @property {Integer} width - Total work area width.
     * @property {Integer} height - Total work area height.
     */
    LeftmostWorkArea {
        get {
            minLeft := 999999, area := {
                left: 0,
                top: 0,
                right: 0,
                bottom: 0
            }
            Loop MonitorGetCount() {
                MonitorGetWorkArea(A_Index, &l, &t, &r, &b)
                if (l < minLeft) {
                    minLeft := l
                    area := {
                        left: l,
                        top: t,
                        right: r,
                        bottom: b
                    }
                }
            }
            area.width := area.right - area.left
            area.height := area.bottom - area.top
            return area
        }
    }

    /**
     * Calculates the pixel offsets caused by Windows 10/11 invisible drop-shadow borders
     * on all four sides so windows align flush against any screen edge.
     * @param {Integer} hwnd - Unique window handle (HWND).
     * @returns {Object} Pixel offsets `{ left, top, right, bottom }`.
     */
    GetBorderOffset(hwnd) {
        rect := Buffer(16, 0), frame := Buffer(16, 0)
        DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect)
        ; DWMWA_EXTENDED_FRAME_BOUNDS = 9
        if (DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 9, "Ptr", frame, "UInt", 16) == 0) {
            return {
                left: NumGet(rect, 0, "Int") - NumGet(frame, 0, "Int"),
                top: NumGet(rect, 4, "Int") - NumGet(frame, 4, "Int"),
                right: NumGet(rect, 8, "Int") - NumGet(frame, 8, "Int"),
                bottom: NumGet(rect, 12, "Int") - NumGet(frame, 12, "Int")
            }
        }
        return {
            left: 0,
            top: 0,
            right: 0,
            bottom: 0
        }
    }

    /**
     * Restores, moves, and resizes the target window to match Windows Aero Snap zones
     * on the leftmost monitor.
     * @param {String} [position=""] - Snap zone: "TopLeft", "TopRight", "BottomLeft", "BottomRight",
     *                                 "Left", "Right", "Top", or "Bottom". Defaults to `this.DefaultSnap`.
     * @param {Boolean} [waitForWindow=false] - Whether to wait up to 5 seconds for the window to appear.
     * @param {Integer} [monitor=0] - Monitor number, or 0 for the leftmost monitor.
     * @returns {Boolean} True if the window was positioned accurately; otherwise false.
     */
    Snap(position := this.DefaultSnap, waitForWindow := false, monitor := 0) {
        hwnd := waitForWindow ? WinWait(this.WinTitle, , 5) : WinExist(this.WinTitle)
        if !hwnd
            return false

        if (WinGetMinMax(hwnd) != 0)
            WinRestore(hwnd)

        if (monitor) {
            MonitorGetWorkArea(monitor, &left, &top, &right, &bottom)
            wa := {
                left: left,
                top: top,
                right: right,
                bottom: bottom,
                width: right - left,
                height: bottom - top
            }
        } else {
            wa := this.LeftmostWorkArea
        }
        offset := this.GetBorderOffset(hwnd)
        halfW := wa.width // 2
        halfH := wa.height // 2

        ; Determine visible frame target bounds
        switch StrLower(position) {
            case "topleft":
                visX := wa.left, visY := wa.top, visW := halfW, visH := halfH
            case "topright":
                visX := wa.left + halfW, visY := wa.top, visW := halfW, visH := halfH
            case "bottomleft":
                visX := wa.left, visY := wa.top + halfH, visW := halfW, visH := halfH
            case "bottomright":
                visX := wa.left + halfW, visY := wa.top + halfH, visW := halfW, visH := halfH
            case "left":
                visX := wa.left, visY := wa.top, visW := halfW, visH := wa.height
            case "right":
                visX := wa.left + halfW, visY := wa.top, visW := halfW, visH := wa.height
            case "top":
                visX := wa.left, visY := wa.top, visW := wa.width, visH := halfH
            case "bottom":
                visX := wa.left, visY := wa.top + halfH, visW := wa.width, visH := halfH
            default:
                throw ValueError("Invalid snap position: " position, -1, position)
        }

        ; Compensate for invisible DWM drop-shadow borders
        targetX := visX + offset.left
        targetY := visY + offset.top
        targetW := visW + (offset.right - offset.left)
        targetH := visH + (offset.bottom - offset.top)

        Loop 10 {
            WinGetPos(&curX, &curY, &curW, &curH, hwnd)
            if (curX == targetX && curY == targetY && curW == targetW && curH == targetH)
                return true

            WinMove(targetX, targetY, targetW, targetH, hwnd)
            Sleep(50)
        }
        return false
    }

    /**
     * Launches the application and optionally waits up to 5 seconds for its window.
     * @param {Boolean} [waitForWindow=true] - Whether to wait for the window to appear.
     * @returns {Integer} The window HWND if found, otherwise 0.
     */
    Launch(waitForWindow := true) {
        if (this.LaunchCmd != "") {
            exitCode := PowerShell.RunHidden(this.LaunchCmd)
            if (exitCode != 0)
                throw Error("Application launch command failed with exit code " exitCode, -1, this.WinTitle)
        } else {
            throw ValueError("No launch command specified.", -1)
        }

        return waitForWindow ? WinWait(this.WinTitle, , 5) : WinExist(this.WinTitle)
    }

    /**
     * Closes and restarts the application.
     */
    Reset() {
        if WinExist(this.WinTitle) {
            this.Kill()
            WinWaitClose(this.WinTitle)
        }
        this.Launch(true)
    }

    /**
     * Toggles the application state: launches it if closed, minimizes it if currently active,
     * or activates and snaps it into position if in the background/minimized.
     * @param {String} [position=this.DefaultSnap] Target snap zone.
     */
    Toggle(position := this.DefaultSnap) {
        if !WinExist(this.WinTitle) {
            if (hwnd := this.Launch())
                this.Snap(position, false)
            return
        }

        if WinActive(this.WinTitle) {
            this.Minimize(position)
        } else {
            this.RestoreAndSnap(position)
        }
    }

    /**
     * Snaps the window to its target coordinates before minimizing it so it restores cleanly later.
     * @param {String} [position=this.DefaultSnap] Target snap zone.
     */
    Minimize(position := this.DefaultSnap) {
        if (hwnd := WinExist(this.WinTitle)) {
            this.Snap(position, false)
            WinMinimize(hwnd)
        }
    }

    /**
     * Brings the window to the foreground and snaps it into its target position.
     * @param {String} [position=this.DefaultSnap] Target snap zone.
     */
    RestoreAndSnap(position := this.DefaultSnap) {
        if (hwnd := WinExist(this.WinTitle)) {
            WinActivate(hwnd)
            this.Snap(position, false)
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
;@endregion Class AppController
