/*
JIRA functions, hotstrings, and hotkeys used at BHIP.

    Details on JIRA shortcuts (used below)

    https://confluence.atlassian.com/agile066/jira-agile-user-s-guide/using-keyboard-shortcuts
    https://www.atlassian.com/blog/jira-software/4-ways-get-jira-keyboard-shortcuts

    Actual hotkeys to use in JIRA

    i --> Assign to me
    m --> Jumps to new comment
*/


; Functions
; ==============================================================================
format_db_for_jira() {
    /* Format content copied out of vscode as a table for JIRA and paste results.
    */
    res := ""
    CrLf := "`r`n"
    div_char := "|"
    str := Clipboard
    headerBreak := "---"

    Loop, parse, str, `n, `r
    {
        Loop, Parse, A_LoopField, `t
        {
            If (A_Index == 1) {  ; If first elem precede with div char
                res := res . div_char
            }
            res := res . A_LoopField . div_char
        }
        res := res . CrLf

        ; Add requires 2nd line to designate table. Should look like: |---|---|---|...
        if (A_Index == 1) { ; Only do this after the first (header) line.
            Loop, Parse, A_LoopField, `t
            {
                If (A_Index == 1) {  ; If first elem precede with div char
                    res := res . div_char
                }
                res := res . headerBreak . div_char
            }
            res := res . CrLf
        }
    }

    paste_contents(res)
    Return
}

wrap_clipboard_text(pretext="", mode="") {
    if (pretext) {
        Send, % pretext . "{Enter}"
    }

    if (mode == "code") {
        Send, % "``````"
    }
    else if (mode == "quote") {
        Send, % "`> "
    }

    ; Trim clipboard contents and paste
    CLIPBOARD := trim(CLIPBOARD, "`r`n`t ")  ; Trim new line, tab, and space
    Sleep, 100  ; Sometimes a small delay is required when updating the clipboard.
    Send, % "^v"
    Sleep, 100
}

at_message(array) {
    For x, v in array {
        Send, % v . ", "
    }
}

time_entry(ticket, message, start_time:="", end_time="") {
    wait := 50

    ; Enter and select new ticket number
    SendWait(ticket, 1000)
    SendWait("{Enter}", wait)

    ; Enter Message
    SendWait("{Tab}", wait)
    SendWAit("^a", wait)
    SendWait(message, wait)

    SendWait("{Tab}", wait)
    if (start_time) {
        if (string_lower(start_time) = "now") {
            FormatTime, start_time, , % "hh:mm tt"
        }
        SendWait(start_time, wait)
    }

    SendWait("{Tab}", wait)
    if (end_time) {
        if (string_lower(end_time) = "now") {
            FormatTime, end_time, , % "hh:mm tt"
        }
        SendWait(end_time, wait)
    }
    SendWait("{Tab 3}", wait)
}

; HotStrings
; ==============================================================================

; Hotkeys || ^ = Ctrl, ! = Alt, + = Shift
; ==============================================================================
^!v::format_db_for_jira()  ; Run format_db_for_jira on contents on clipboard
^!f::clip_func("format_jira_email")  ; Run "format_jira" func on selected text


#IfWinActive ahk_exe chrome.exe || ahk_exe firefox.exe

; Chrome & Firefox HotStrings
; ==============================================================================
; Jira comment HotStrings
:Xco:@devs::at_message(get_devs())
:Xco:@ops::at_message(get_dev_ops())
:o:sr::Self resolved^{Enter}
:o*X:{f::wrap_clipboard_text("From error log:")
:o*X:{c::wrap_clipboard_text(,"code")
:o*X:{q::wrap_clipboard_text(,"quote")

#IfWinActive  ; Clear IfWinActive

; Time tracking hotkeys
#IfWinActive TimeTracker

; Meetings
; Daily
:coX:mday::time_entry("TASK-121", "Daily Huddle", "10:00 AM", "10:30 AM")
:coX:monb::time_entry("TASK-1484", "Daily Onboarding Standup", "1:00 PM", "1:15 PM")
; Monday
:coX:mplan::time_entry("Task-121", "Weekly Planning Meeting", "9:30 AM", "10:00 AM")
:coX:malldev::time_entry("TASK-108", "Weekly All Dev Meeting", "10:30 AM", "11:00 AM")
; Tuesdays
:coX:mdevcheck::time_entry("Task-108", "Weekly Dev Check-In", "9:00 AM", "9:30 AM")
:coX:mtech::time_entry("TASK-187", "Weekly technology meeting", "9:30 AM", "10:00 AM")
:coX:mtrain::time_entry("TASK-804", "Weekly developer training meeting", "10:30 AM", "11:00 AM")
; Thursday
:coX:msupp::time_entry("TASK-108", "Weekly Support Ticket Review", "9:00 AM", "9:30 AM")
; Friday
:coX:mdevops::time_entry("TASK-318", "Weekly DevOps meeting", "9:30 AM", "10:00 AM")
; Monthly
:coX:mbhip::time_entry("TASK-136", "Monthly BHIP Meeting")
:coX:mmprio::time_entry("TASK-108", "Monthly developer priority meeting")

; Tasks
:coX:tsteve::time_entry("TASK-169", "Investigate and resolve request")    ; Questions from Steve
:coX:ttom::time_entry("TASK-1183", "Investigate and resolve request")     ; Questions from Tom
:coX:tadam::time_entry("TASK-1223", "Investigate and resolve request")    ; Questions from Adam
:coX:tkarl::time_entry("TASK-1244", "Investigate and resolve request")    ; Questions from Karl J
:coX:tgrace::time_entry("TASK-1581", "Investigate and resolve request")   ; Questions from Grace
:coX:tjim::time_entry("TASK-1884", "Investigate and resolve request")   ; Questions from Jim H
:coX:temail::time_entry("TASK-205", "Manage general emails received by ")
:coX:ttest::time_entry("TASK-135", "Clean up errors in Test")
:coX:ttrain::time_entry("TASK-173", "Misc. Training")
:coX:tdoc::time_entry("TASK-150", "Update documentation for ")

; Misc shortcuts
:coX:irc::Send, % "Investigate, Resolve, Close"
:coX:iru::Send, % "Investigate, Respond, Update"
:coX:rc::Send, % "Review, Close"

#IfWinActive  ; Clear IfWinActive
