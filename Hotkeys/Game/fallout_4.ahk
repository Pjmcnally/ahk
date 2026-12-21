; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Fallout4.exe")

; I have no idea what this does or why I made it.
; t:: {
;     Send("{Enter down}")
;     Sleep(25)
;     Send("{Enter up}")
; }

/* This is to fix the annoying way "Esc" works in Fallout 4. In most menus and the
Pip-Boy escape will not exit the current menu but will instead bring up the Pause menu.

This is counter intuitive and frustrating. To fix this I re-bound the Pause hotkey (I
used "F9" - The "Load" button near escape on my keyboard). I then created this hotkey to
hit both Escape and Tab when Escape is pressed
*/
~Escape::Tab

#HotIf
