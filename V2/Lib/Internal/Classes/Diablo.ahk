;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes\"
#Include "Validate.ahk"
;@endregion Includes

/**
 * @class Diablo This class is responsible for auto-casting skills in the Diablo series of games.
 * @property {String} window The name of the game window. Use Window Spy to find.
 * @property {Map} Skills A map of skills associated with the Diablo instance. Keys are skill identifiers and values are DiabloSkill objects.
 * @example new Diablo("DiabloWindowTitle")
 */
class Diablo {
    /**
     * Instantiate Diablo class object
     * @param {String} window The name of the game window. Use Window Spy to find.
     * @example new Diablo("DiabloWindowTitle")
     */
    __New(window) {
        Validate.String(window, "window")

        this.Window := window
        this.Skills := Map()
    }

    /**
     * Disables automation for all skills.
     * @example diabloInstance.DisableAll()
     */
    DisableAll() {
        for _, val in this.Skills {
            val.Disable()
        }
    }

    /**
     * Gets a skill from the skill map. If the skill is not found it is initialized.
     * @param {String} key  The key of the skill to get.
     * @param {String} preReqKey The key of the skill that must be active before the requested skill can be activated.
     * @returns {DiabloSkill} The requested skill.
     * @example
     * diabloInstance.GetSkill("q")
     * diabloInstance.GetSkill("q", "w")
     */
    GetSkill(key, preReqKey:="") {
        Validate.String(key, "key")
        Validate.String(preReqKey, "preReqKey")

        ; If skill isn't found initialize it
        if (!(this.Skills.Has(key))) {
            this.Skills[key] := DiabloSkill(key, this.Window, preReqKey)
        }

        return this.Skills[key]
    }
}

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
     * @param {String} key The key of the skill to activate.
     * @param {String} window The name of the game window. Use Window Spy to find.
     * @param {String} preReqKey The key of the skill that must be active before the requested skill can be activated.
     * @example diabloSkillInstance := DiabloSkill("q", "DiabloWindow", "w")
     */
    __New(key, window, preReqKey) {
        this.Active := false
        this.Key := key
        this.DefaultFreq := 1000
        this.Timer := ObjBindMethod(this, "UseSkill")
        this.Window := window
        this.PreReqKey := preReqKey
    }

    /**
     * Toggles skill automation between active and inactive.
     * @param {Number} freq The frequency in milliseconds between activations in milliseconds.
     * @example diabloSkillInstance.Toggle(1000)
     */
    Toggle(freq) {
        (this.Active) ? this.Disable() : this.Enable(freq)
    }

    /**
     * Enables automation for the skill.
     * @param {Number} freq The frequency in milliseconds between activations in milliseconds.
     * @example diabloSkillInstance.Enable(1000)
     */
    Enable(freq := "") {
        if (!this.Active) {
            this.Active := True
            this.UseSkill()  ; Trigger immediately

            ; Set frequency to default value if not provided
            if (!freq) {
                freq := this.defaultFreq
            }

            ; Activate timer
            timer := this.Timer  ; Not sure why this line is necessary but it is.
            SetTimer(timer,freq)
        }
    }

    /**
     * Disables automation for the skill.
     * @example diabloSkillInstance.Disable()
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
     * Uses the skill. Presses the button in the active window.
     * If the game windows is not active or the prerequisite key is not pressed the skill will not be used.
     * @example diabloSkillInstance.UseSkill()
     */
    UseSkill() {
        if (WinActive(this.Window)) {
            if (!this.PreReqKey || GetKeyState(this.PreReqKey)) {
                Send(this.Key)
            }

        }
    }
}
