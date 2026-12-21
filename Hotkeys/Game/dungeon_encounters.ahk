; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

class DungeonEncountersInterface {
    __New() {
        this.AutoBattle := false
        This.Timer := ObjBindMethod(this, "AutoBattleGo")
    }

    AutoBattleToggle() {
        (this.AutoBattle) ? this.AutoBattleStop() : this.AutoBattleStart()
    }

    AutoBattleStart() {
        this.AutoBattle := True
        this.AutoBattleGo()  ; Trigger immediately

        ; Activate timer
        timer := this.Timer  ; Not sure why this line is necessary but it is.
        SetTimer(timer, 100)
    }

    AutoBattleStop() {
        this.AutoBattle := false

        ; Deactivate time
        timer := this.Timer
        SetTimer(timer, 0)
    }

    AutoBattleGo() {
        if (WinActive("DUNGEON ENCOUNTERS")) {
            Send("{Return}")
        }
    }
}

DungeonEncounters() {
    static instance := DungeonEncountersInterface()
    return instance
}

#HotIf WinActive("ahk_exe DUNGEON ENCOUNTERS.exe")
Space::DungeonEncounters().AutoBattleToggle()

#HotIf
