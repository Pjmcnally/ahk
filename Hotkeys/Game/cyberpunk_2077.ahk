; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

#HotIf WinActive("ahk_exe Cyberpunk2077.exe")

; Disable Pandora hotkeys while playing Cyberpunk 2077 (I need them for other keybinds)
~F4::return
~F7::return
~F8::return

#HotIf ; End #IfWinActive for Cyberpunk 2077
