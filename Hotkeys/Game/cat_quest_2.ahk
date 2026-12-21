; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Cat Quest II.exe")
/*
Joy1 = B
Joy2 = A
Joy3 = X
Joy4 = Y
*/

repeatFire() {
    SendInput("{Joy3 Up}")
    while GetKeyState("Joy3", "P")
    {
        SendInput("{Click}")
        Sleep(100)
        SoundBeep(750, 500)
    }
}

Joy3::repeatFire()

#HotIf ; Clear "IfWinActive"
