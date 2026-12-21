; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Functions
/**
 * Saves the active Trimps Save As dialog, if present.
 */
SaveTrimps() {
    trimpsSaveWindow := "Save As ahk_exe Trimps.exe"
    if WinExist(trimpsSaveWindow) {
        WinActivate(trimpsSaveWindow)
        if (WinWaitActive(trimpsSaveWindow, , 5)) {
            Send("!s") ; Hotkey to save file and close "Save As" window
        }
    }
}

/**
 * Toggles a timer that checks for a Trimps Save As dialog once per second.
 */
ToggleTrimpsSave() {
    static toggleActive := false

    ; Flip Toggle Status
    toggleActive := !toggleActive

    if (toggleActive) {
        SetTimer(SaveTrimps, 1000)
        ToolTip("Saving Trimps", 0, 0)
    } else {
        ; Clear Timer and ToolTip.
        SetTimer(SaveTrimps, 0)
        ToolTip()
    }
}
;@endregion Functions

;@region Hotkeys
#HotIf WinActive("ahk_exe Trimps.exe")

^!F1::ToggleTrimpsSave()

#HotIf
;@endregion Hotkeys
