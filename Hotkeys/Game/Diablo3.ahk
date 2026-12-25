;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\Lib\Classes\Diablo.ahk"
#Include "%A_LineFile%\..\..\..\Lib\Classes\Validate.ahk"
;@endregion Includes

;@region Hotkeys
HotIfWinActive("Diablo III")
#HotIf WinActive("Diablo III")
; Basic hotkeys
Hotkey("XButton1", (*) => D3EnableAll("UeDh"))
; Hotkey("XButton1", (*) => D3EnableAll("UeDhPush"))
Hotkey("XButton2", (*) => D3Skill("DisableAll"))

; Disable all - PassThru mode to allow actual buttons to register in game.
~Escape::D3Skill("DisableAll")
~Space::D3Skill("DisableAll")
~m::D3Skill("DisableAll")
~b::D3Skill("DisableAll")

; Misc hotkeys
n::Send('{Enter}')

; Below section is disabled as it only applies to Monk (which I am not playing this season).
; ; HotIf for D3 and Right Click held down to use left click to dash.
; #HotIf WinActive("Diablo III") && GetKeyState("RButton", "P")
; LButton::Send("e")
#HotIf ; End #IfWinActive for Diablo 3
HotIfWinActive() ; End HotIfWinActive for Diablo 3
;@endregion Hotkeys

;@region Functions
/**
 * Toggles, enables or disables a specific skill in the game Diablo 3.
 * @param {String} mode The mode to use for the skill. Can be either `toggle`, `enable`, `disable`, or `disableAll`. Modes are not case sensitive.
 * @param {String} [skill="*"] The in game key assigned to the skill. `"*"` applies to all skills.
 * @param {Number} [delay=1000] The amount of time in milliseconds to wait between activations of the skill (when active).
 * @example
 * D3Skill("Enable", "q", 100)
 * D3Skill("Disable", "q", 2500)
 * D3Skill("Toggle", "q", 5000)
 * D3Skill("DisableAll")
 */
D3Skill(mode, skill := "*", delay := 1000) {
    Validate.RequireString(mode, "mode")
    Validate.RequireString(skill, "skill")
    Validate.RequireInteger(delay, "delay")

    static D3 := Diablo("Diablo III")

    switch mode, 0 { ; 0 enables case insensitive comparison.
        case "toggle": D3.GetSkill(skill).Toggle(delay)
        case "enable": D3.GetSkill(skill).Enable(delay)
        case "disable": D3.GetSkill(skill).Disable(delay)
        case "disableAll": D3.DisableAll()
        default: throw ("Invalid mode specified.")
    }
}

/**
 * Enables all skills for a specific build in Diablo 3.
 * @param {String} build The build identifier (e.g., "wwBarb", "pojMonk", "UeDh", "UeDhPush").
 * @example
 * D3EnableAll("wwBarb")
 * D3EnableAll("pojMonk")
 * D3EnableAll("UeDh")
 * D3EnableAll("UeDhPush")
 */
D3EnableAll(build) {
    Validate.RequireString(build, "build")

    Send("{Space 3}")  ; Clear any onscreen messages
    switch build, 0 {
        case "wwBarb":
            D3Skill("Enable", "w", 30000) ; W
            D3Skill("Enable", "e", 1000)  ; E
            D3Skill("Enable", "r", 1000)  ; R
        case "pojMonk":
            Send("q")                     ; Activate Sweeping Wind
            D3Skill("Enable", "r", 1000)  ; R - toggle on
        case "UeDh":
            D3Skill("Enable", "q", 1000)  ; Cast "Preparation" on CD
            D3Skill("Enable", "w", 5000)  ; Cast "Shadow Power" every 5 seconds
            D3Skill("Enable", "e", 1000)  ; Cast "Smoke Screen" on CD
            D3Skill("Enable", "r", 1000)  ; Cast "Vengeance" on CD
        case "UeDhPush":
            ; D3Skill("Enable", "q", 1000)  ; Cast "Preparation" on CD
            ; D3Skill("Enable", "w", 5000)  ; Cast "Shadow Power" every 5 seconds
            D3Skill("Enable", "e", 1000)  ; Cast "Smoke Screen" on CD
            ; D3Skill("Enable", "r", 1000)  ; Cast "Vengeance" on CD
        default: throw ("Invalid class specified")
    }

    D3Skill("Enable", "1", 1000)  ; Use Potion on CD (For "Mother" buff)
}
;@endregion Functions
