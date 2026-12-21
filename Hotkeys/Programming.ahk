;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Hotstrings
#HotIf WinActive("ahk_group consoles")
; Git
:*:gs::git status
:*:gd::git diff
:*:gfa::git fetch --all --prune

; PowerShell
:*c:gctail::Get-Content -Path ^v -tail 1 -wait
:*c:gctailsel::Get-Content -Path ^v -tail 1 -wait | Select-String
#HotIf

#HotIf WinActive("ahk_exe claude.exe")
; Make plain Enter insert a newline (Shift+Enter)
Enter::Send("+{Enter}")
NumpadEnter::Send("+{Enter}")
#HotIf
;@endregion Hotstrings
