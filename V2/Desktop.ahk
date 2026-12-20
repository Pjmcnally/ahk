/*
Main ahk script.

This script functions as a hub to include other AHK files and runs any system
specific Auto-Execute commands. Core/Universal Auto-Execute commands should
be added to core.ahk.

To run this file on system Start add it to your "Startup" folder.
    Press Window+R
    Enter "shell:startup"
    Click "OK"
    Copy shortcut of this file to the opened folder

System description: Personal Desktop
*/

; Directives
; ==============================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force               ; Automatically replaces old script with new if the same script file is rune twice
#Warn All, MsgBox                   ; Enable warnings to assist with detecting common errors. (More explicit)
#HotString EndChars `n `t           ; Limits hotstring ending characters to {Enter}{Tab}{Space}
FileEncoding "UTF-8-RAW"            ; Set default file encoding to UTF-8 (without BOM)
CoordMode("ToolTip", "Screen")      ; Set coordinate mode for tooltips to screen coordinates -> I am trying this as an experiment. I may not like it.

; Global Auto-Execute Section
; ==============================================================================
#Include "%A_LineFile%\..\AutoExecute.ahk"

; System Auto-Execute Section
; ==============================================================================

; Include Section
; ==============================================================================
; Include Classes
#Include "%A_LineFile%\..\Lib\Extensions\Array.ahk"
#Include "%A_LineFile%\..\Lib\Extensions\String.ahk"
; #Include "%A_LineFile%\..\Lib\Logger.ahk"

; Include Core Module(s) (core.ahk must be first for the Auto-Execute to work)
#Include "%A_LineFile%\..\Hotkeys\Universal.ahk"
#Include "%A_LineFile%\..\Application\Pandora.ahk"
; #Include "%A_LineFile%\..\core\clipboard.ahk"
; #Include "%A_LineFile%\..\core\files.ahk"
; #Include "%A_LineFile%\..\core\strings.ahk"
; #Include "%A_LineFile%\..\core\time.ahk"

; Import Game specific Module(s)
#Include "%A_LineFile%\..\Game\Diablo3.ahk"
#Include "%A_LineFile%\..\Game\Hades2.ahk"
#Include "%A_LineFile%\..\Game\IdleWizard.ahk"
#Include "%A_LineFile%\..\Game\RevolutionIdle.ahk"
#Include "%A_LineFile%\..\Game\Trimps.ahk"

; Import Application specific Module(s)
#Include "%A_LineFile%\..\Application\VLC.ahk"

; Debug Section
; ==============================================================================
; Add any commands you are debugging here. Then Run AutoHotkey.ahk in debug mode.
