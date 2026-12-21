; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Increlution.exe")

; ##Standard 1cook 1raw queue
gather_cook(trigger, sequence, count := 0) {
    MouseGetPos(&X, &Y)
    i := 0
    Loop {
        for Key, Var in sequence {
            Y_temp := Y + (53 * Var)
            MouseMove(X, Y_Temp, 0)
            Sleep(1)
            Click("right")
            Sleep(1)
        }

        i += 1
        If ((count > 0 and i = count) or count = 0 and !GetKeyState(trigger, "p")) {
            break
        }
    }

    MouseMove(X, Y, 0) ; Restore mouse to original position after loop
    Return
}

XButton1::gather_cook("XButton1", [
    0,
    1,
    2
], 20)
XButton2::gather_cook("XButton2", [
    0,
    1
], 20)
F5::gather_cook("F5", [
    0,
    1,
    0,
    1,
    0,
    1,
    0,
    1,
    2,
    3
], 14)

#HotIf
