/*  Programming related functions, hotstrings, and hotkeys.
*/

#IfWinActive, ahk_group consoles ; Only run in consoles (specified in core.ahk)


; Hotstrings
; ==============================================================================
; Git
:*:gs::git status
:*:gd::git diff
:*:gfa::git fetch --all --prune

; PowerShell
:*c:gctail::Get-Content -Path ^v -tail 1 -wait
:*c:gctailsel::Get-Content -Path ^v -tail 1 -wait | Select-String


#IfWinActive ; Clear IfWinActive
