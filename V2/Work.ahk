/*
Work system entry point.

Includes the migrated shared, application, and work modules. V1 modules that
have not been migrated are listed below as comments for future migration.
*/

; Directives
; ==============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force               ; Automatically replaces old script with new if the same script file is rune twice
#Warn All, MsgBox                   ; Enable warnings to assist with detecting common errors. (More explicit)
#HotString EndChars `n `t           ; Limits hotstring ending characters to {Enter}{Tab}{Space}
FileEncoding "UTF-8-RAW"            ; Set default file encoding to UTF-8 (without BOM)
CoordMode("ToolTip", "Screen")      ; Set coordinate mode for tooltips to screen coordinates -> I am trying this as an experiment. I may not like it.

; Include Section
; ==============================================================================
; Migrated shared modules
#Include "%A_LineFile%\..\Lib\Extensions\Array.ahk"
#Include "%A_LineFile%\..\Lib\Extensions\String.ahk"
#Include "%A_LineFile%\..\Lib\Classes\Clipboard.ahk"
#Include "%A_LineFile%\..\Lib\Classes\Time.ahk"
#Include "%A_LineFile%\..\Hotkeys\Universal.ahk"

; Application modules
#Include "%A_LineFile%\..\Hotkeys\Application\Pandora.ahk"

; Work modules
#Include "%A_LineFile%\..\Hotkeys\Work\Local.ahk"
#Include "%A_LineFile%\..\Hotkeys\Work\Universal.ahk"
#Include "%A_LineFile%\..\Hotkeys\Work\Jira.ahk"
#Include "%A_LineFile%\..\Hotkeys\Work\Sql.ahk"
#Include "%A_LineFile%\..\Hotkeys\Work\VisualStudio.ahk"

; V1 modules awaiting migration. These are source references, not V2 includes.
; #Include "%A_LineFile%\..\..\V1\core\core.ahk"
; #Include "%A_LineFile%\..\..\V1\core\files.ahk"
; #Include "%A_LineFile%\..\..\V1\programming\core.ahk"
; #Include "%A_LineFile%\..\..\V1\work\bhip\fip.ahk"
; #Include "%A_LineFile%\..\..\V1\work\bhip\flexicapture.ahk"
; #Include "%A_LineFile%\..\..\V1\work\bhip\iptools.ahk"
