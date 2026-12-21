;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Baldur.exe")


F5::{  ; Remap F5 to Q (the quick save keybind in BG)
    Send("Q")
}

F9::{  ; Remap F5 to L (the quick load keybind in BG)
    Send("L")
}

#HotIf
