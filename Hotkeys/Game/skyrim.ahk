; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

class SkyrimInterface {
    __New() {
        This.CurrentSkill := ""
        This.skillTime := 0
        This.waitTime := 0
        This.running := 0
        This.mode := ""
        This.Timer := ObjBindMethod(this, "UseSkill")
    }

    StartLoop() {
        This.Running := True

        timer := this.Timer  ; Not sure why this line is necessary but it is.
        freq := This.WaitTime + This.SkillTime  ; Calculate total time for loop

        SetTimer(timer, freq)
        This.UseSkill()
    }

    StopLoop() {
        This.Running := False

        timer := this.Timer
        SetTimer(timer, 0)  ; Turn off timer
    }

    ToggleSkill(mode, skillName, skillTime, waitTime) {
        if (skillName != this.CurrentSkill) {
            This.StopLoop()  ; Kill old time

            This.Mode := mode
            This.SkillTime := skillTime
            This.WaitTime := waitTime
            This.CurrentSkill := skillName

            This.StartLoop()
        } else if (This.Running) {
            This.StopLoop()
        } else {
            This.StartLoop()
        }
    }

    UseSkill() {
        if (This.Mode == "Spell") {
            Click("down")
            Sleep(This.skillTime)
            Click("up")
        }
        else if (This.Mode == "Craft") {
            Send("{Enter}")
            Sleep(This.skillTime)
            Send("{Enter}")
        }
    }
}

Skyrim() {
    static instance := SkyrimInterface()
    return instance
}

#HotIf WinActive("ahk_exe SkyrimSE.exe")

NumpadEnter::Send("{Enter}")
Numpad1::Skyrim().ToggleSkill("Spell", "Transmute", 1000, 1000)
Numpad2::Skyrim().ToggleSkill("Spell", "Detect Life", 30000, 100)
Numpad3::Skyrim().ToggleSkill("Spell", "Muffle", 1000, 1000)
Numpad4::Skyrim().ToggleSkill("Craft", "Misc", 100, 100)


#HotIf ; Disable previous active window
