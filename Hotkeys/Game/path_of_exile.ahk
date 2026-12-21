; TODO: This file was migrated from V1 and needs to be brought up to code before use.
;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

class PoEInterface {
    __New() {
        this.LastActive := 0
        this.Active := false
        this.FlaskList := [
            1,
            2,
            3,
            4
        ]
        this.ActiveDelay := 2000  ; Milliseconds
    }

    getCharActive() {
        return GetKeyState("LButton")
            || this.Active
            || (A_TickCount - this.LastActive) < this.ActiveDelay
    }

    activateRightClick() {
        ; capture when the last attack (Right click) was done
        ; we also track if the mouse button is being held down for continuous attack(s) and/or channelling skills
        this.Active := true
    }

    deactivateRightClick() {
        this.Active := false
        this.lastActive := A_TickCount
    }

    useFlasks() {
        if (this.getCharActive()) {
            for flask in this.FlaskList {
                Send(flask)
                variableDelay := Random(-99, 99)
                Sleep(Max(0, variableDelay))
            }
        } else {
            Send("f")
        }
    }

    logout() {
        SendInput("{Enter}/exit{Enter}")
    }

    clickRepeat() {
        while GetKeyState("control") {
            delay := Random(100, 150)
            Sleep(delay)
            Click()
        }
    }

    searchStash() {
        input := InputHook("T3 L1", "{Space}{Tab}{Enter}")
        input.Start()
        input.Wait()
        var := input.Input
        Switch var {
            Case "a":
                this.clear_and_send("Map")
            Case "c":
                this.clear_and_send("Currency")
            Case "d":
                this.clear_and_send("Divination")
            Case "e":
                this.clear_and_send("Essence")
            Case "g":
                this.clear_and_send("Gem")
            Case "h":
                this.clear_and_send("Heist")
            Case "m":
                this.clear_and_send("Magic")
            Case "n":
                this.clear_and_send("Normal")
            Case "p":
                this.clear_and_send("Prophecy")
            Case "r":
                this.clear_and_send("Rare")
            Case "s":
                this.clear_and_send("Seed")
            Case "u":
                this.clear_and_send("Unique")
            Case "v":
                this.clear_and_send("Veiled")
            Default:
                this.clear_and_send("Nothing Selected")
        }
    }

    clear_and_send(text) {
        Send("^a")
        SendText(text)
    }

    enterHideout() {
        Send("{Enter}/hideout{Enter}")
    }

    checkMap() {
        badMods := [
            "Monsters reflect \d{2}. of Physical",
            "Players cannot Regenerate Life, Mana or Energy Shield",
            "Unidentified"
        ]
        modsFound := ""

        if (InStr(A_Clipboard, "Map Tier")) {
            for index, mapMod in badMods {
                if RegExMatch(A_Clipboard, mapMod) {
                    modsFound := modsFound . mapMod . "`r`n"
                }
            }

            if (StrLen(modsFound)) {
                MsgBox("Beware, map contains bad mod(s)." . "`r`n`r`n" . modsFound)
            }
        }
    }
}

PoE() {
    static instance := PoEInterface()
    return instance
}

#HotIf WinActive("ahk_exe PathOfExile_x64Steam.exe")

F9::PoE().logout()
^h::PoE().enterHideout()
^s::PoE().searchStash()
^z::PoE().clickRepeat()
; ~^c::PoE().checkMap()

; Flask Macro hotkeys
~RButton::PoE().activateRightClick()  ; pass-thru and call class method
~RButton up::PoE().deactivateRightClick()  ; pass-thru and call class method
f::PoE().useFlasks()
#HotIf
