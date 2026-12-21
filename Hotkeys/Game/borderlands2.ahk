/*  This is my script for auto run in borderlands 2.  Honestly, I just got tired
    of holding down Shift all the time to run so I made this.
*/

;#HotIf WinActive("ahk_class BigHugeClass")
;#HotIf WinActive("ahk_class Borderlands 2 (32-bit, DX9)")
#HotIf WinActive("ahk_exe Borderlands2.exe")  ; Only run in Borderlands 2

~$w:: {  ; Start running.
    global varInt := 0
    Send("{shift up}")
    Send("{shift down}")
    Send("{shift up}")
}


~$s:: {  ; Stop running.
    global varInt
    if IsSet(varInt) && varInt {
        varInt := 0
        Send("{w up}")
        Send("{shift up}")
    }
}


; ~$a:: {
;     global varInt
;     if IsSet(varInt) && varInt {
;         varInt := 0
;         Send("{w up}")
;         Send("{shift up}")
;     }
; }


; ~$d:: {
;     global varInt
;     if IsSet(varInt) && varInt {
;         varInt := 0
;         Send("{w up}")
;         Send("{shift up}")
;     }
; }


t:: {  ; Stop running.
    global varInt
    if IsSet(varInt) && varInt {
        varInt := 0
        Send("{w up}")
        Send("{shift up}")
    } else {
        varInt := 1
        Send("{w down}")
        Send("{shift down}")
    }
}

; This should always be at the bottom
#HotIf ; End #IfWinActive for Borderlands
