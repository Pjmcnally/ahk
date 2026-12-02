;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes\"
#Include "Validate.ahk"
;@endregion Includes

;@region Class Diablo
/**
 * @class Diablo This class is responsible for auto-casting skills in the Diablo series of games.
 * @property {String} Window The name of the game window. Use Window Spy to find.
 * @property {Map} Skills A map of skills associated with the Diablo instance. Keys are skill identifiers and values are DiabloSkill objects.
 * @example diabloInstance := Diablo("DiabloWindowTitle") ; Creates an instance for that game window.
 */
class Diablo {
    /**
     * Instantiate Diablo class object
     * @param {String} Window The name of the game window. Use Window Spy to find.
     * @example diabloInstance := Diablo("DiabloWindowTitle") ; Creates an instance for that game window.
     */
    __New(Window) {
        Validate.RequireString(Window, "Window")

        this.Window := Window
        this.Skills := Map()
    }

    /**
     * Disables automation for all skills.
     * @example diabloInstance.DisableAll() ; Stops automation for every skill in this instance.
     */
    DisableAll() {
        for _, val in this.Skills {
            val.Disable()
        }
    }

    /**
     * Gets a skill from the skill map. If the skill is not found it is initialized.
     * @param {String} Key The key of the skill to get.
     * @param {String} [PreReqKey] The key that must be active before a newly created skill can be activated. Ignored for an existing skill. Default is "" (no prerequisite).
     * @returns {DiabloSkill} The requested skill.
     * @example
     * diabloInstance.GetSkill("q") ; -> DiabloSkill for "q"
     * diabloInstance.GetSkill("e", "w") ; -> DiabloSkill for "e" with "w" as a prerequisite
     */
    GetSkill(Key, PreReqKey := "") {
        Validate.RequireString(Key, "Key")
        Validate.RequireString(PreReqKey, "PreReqKey")

        ; If skill isn't found initialize it
        if (!(this.Skills.Has(Key))) {
            this.Skills[Key] := DiabloSkill(Key, this.Window, PreReqKey)
        }

        return this.Skills[Key]
    }
}
;@endregion Class Diablo

;@region Class DiabloSkill
/**
 * @class DiabloSkill
 * This class represents a skill in the Diablo series of games.
 * @property {Boolean} Active Indicates whether the skill is currently active.
 * @property {String} Key The key of the skill to activate.
 * @property {Number} DefaultFreq The default frequency in milliseconds between activations.
 * @property {Function} Timer The timer function bound to the skill's UseSkill method.
 * @property {String} Window The name of the game window. Use Window Spy to find.
 * @property {String} PreReqKey The key of the skill that must be active before the requested skill can be activated.
 */
class DiabloSkill {
    /**
     * Instantiate DiabloSkill class object
     * @param {String} Key The key of the skill to activate.
     * @param {String} Window The name of the game window. Use Window Spy to find.
     * @param {String} PreReqKey The key of the skill that must be active before the requested skill can be activated.
     * @example diabloSkillInstance := DiabloSkill("q", "DiabloWindow", "w") ; Creates the skill with "w" as a prerequisite.
     */
    __New(Key, Window, PreReqKey) {
        this.Active := false
        this.Key := Key
        this.DefaultFreq := 1000
        this.Timer := ObjBindMethod(this, "UseSkill")
        this.Window := Window
        this.PreReqKey := PreReqKey
    }

    /**
     * Toggles skill automation between active and inactive.
     * @param {Number} Freq The frequency in milliseconds between activations.
     * @example diabloSkillInstance.Toggle(1000) ; Enables the skill at 1000ms intervals, or disables it if already active.
     */
    Toggle(Freq) {
        (this.Active) ? this.Disable() : this.Enable(Freq)
    }

    /**
     * Enables automation for the skill.
     * @param {Number} [Freq] The frequency in milliseconds between activations. Defaults to `DefaultFreq` (1000ms) when omitted or zero.
     * @example
     * diabloSkillInstance.Enable(1000) ; Enables the skill at 1000ms intervals.
     * diabloSkillInstance.Enable() ; Uses the default 1000ms interval.
     */
    Enable(Freq := "") {
        if (!this.Active) {
            this.Active := True
            this.UseSkill()  ; Trigger immediately

            ; Set frequency to default value if not provided
            if (!Freq) {
                Freq := this.DefaultFreq
            }

            ; Activate timer
            timer := this.Timer  ; Not sure why this line is necessary but it is.
            SetTimer(timer, Freq)
        }
    }

    /**
     * Disables automation for the skill.
     * @example diabloSkillInstance.Disable() ; Stops automation for this skill.
     */
    Disable() {
        if (this.Active) {
            this.Active := false

            ; Deactivate time
            timer := this.Timer
            SetTimer(timer,0)
        }
    }

    /**
     * Uses the skill by pressing its key in the active game window.
     * Does nothing if the game window is inactive or the prerequisite key is not pressed.
     * @example diabloSkillInstance.UseSkill() ; Sends the skill key if the window and prerequisite are active.
     */
    UseSkill() {
        if (WinActive(this.Window)) {
            if (!this.PreReqKey || GetKeyState(this.PreReqKey)) {
                Send(this.Key)
            }

        }
    }
}
;@endregion Class DiabloSkill
