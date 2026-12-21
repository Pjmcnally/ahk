; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

change_focus() {
    WinActivate("Program Manager")
    Sleep(100)
    WinActivate()
}

numlock_trick(key) {
    SetNumLockState("On")
    Send("{" key " Down}")
    SetNumLockState("Off")
    SetNumLockState("On")
}

#HotIf WinActive("Last Epoch")
; !-::merge_lootfilter()
; 7::numlock_trick("Numpad1")
; 8::numlock_trick("Numpad2")
; 9::numlock_trick("Numpad3")
0::numlock_trick("Numpad4")
!Space::change_focus()
#HotIf ; End #IfWinActive
