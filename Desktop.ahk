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

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Force               ; Automatically replaces old script with new if the same script file is rune twice
#Warn All, MsgBox                   ; Enable warnings to assist with detecting common errors. (More explicit)
#HotString EndChars `n `t           ; Limits hotstring ending characters to {Enter}{Tab}{Space}
FileEncoding "UTF-8-RAW"            ; Set default file encoding to UTF-8 (without BOM)
CoordMode("ToolTip", "Screen")      ; Set coordinate mode for tooltips to screen coordinates -> I am trying this as an experiment. I may not like it.
;@endregion Directives

;@region Includes
; General purpose hotkeys
#Include "%A_LineFile%\..\Hotkeys\Universal.ahk"

; Import game specific module(s)
#Include "%A_LineFile%\..\Hotkeys\Game\Diablo3.ahk"
#Include "%A_LineFile%\..\Hotkeys\Game\Hades2.ahk"
#Include "%A_LineFile%\..\Hotkeys\Game\Idle Wizard\IdleWizard.ahk"
#Include "%A_LineFile%\..\Hotkeys\Game\RevolutionIdle.ahk"
#Include "%A_LineFile%\..\Hotkeys\Game\Trimps.ahk"

; Import application specific module(s)
#Include "%A_LineFile%\..\Hotkeys\Application\VLC.ahk"
#Include "%A_LineFile%\..\Hotkeys\Application\Pandora.ahk"
;@endregion Includes
