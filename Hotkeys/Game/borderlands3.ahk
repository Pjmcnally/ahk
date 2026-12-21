; TODO: This file was migrated from V1 and needs to be brought up to code before use.
/*  Borderlands 3 AHK scripts
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Borderlands3.exe") ; Only run in Borderlands 2

press_while_held(TriggerKey, ResultKey, Delay) {
    Sleep(500)  ; Do not trigger on simple clicks - Only when held down
    while GetKeyState(TriggerKey, "P")
        Send(ResultKey)
    Sleep(Delay)

    return
}

; ~LButton:: {
;     press_while_held("LButton", "g", 2000)
; }

; This should always be at the bottom
#HotIf ; End #IfWinActive for Borderlands
