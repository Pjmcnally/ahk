;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\Local.ahk"

#Include "%A_LineFile%\..\..\..\Lib\Classes\"
#Include "Clipboard.ahk"
#Include "Keyboard.ahk"

#Include "%A_LineFile%\..\..\..\Lib\Extensions\"
#Include "Array.ahk"
;@endregion Includes

;@region Functions
/**
 * Converts tab-separated database results to a Jira Markdown table.
 * @param {String} Text Tab-separated rows, with the header first.
 * @returns {String} Table with CRLF line endings.
 */
FormatDbForJira(Text) {
    result := ""
    Loop Parse, Text, "`n", "`r" {
        fields := StrSplit(A_LoopField, "`t")
        result .= "|" fields.Join("|") "|`r`n"
        if (A_Index = 1) {
            for field in fields
                result .= "|---"
            result .= "|`r`n"
        }
    }
    return result
}

/**
 * Formats clipboard database results as a Jira table and pastes them.
 */
PasteDbForJira() {
    Clipboard.PasteText(FormatDbForJira(Clipboard.GetText()))
}

/**
 * Optionally sends a prefix, then trims and pastes clipboard text.
 * @param {String} [Pretext=""] Text to send before the clipboard.
 * @param {String} [Mode=""] Set to "code" or "quote" to insert a marker.
 */
WrapClipboardText(Pretext := "", Mode := "") {
    if Pretext
        Send(Pretext "{Enter}")
    if (Mode = "code")
        SendText("``````")
    else if (Mode = "quote")
        SendText("> ")

    Clipboard.SetText(Trim(Clipboard.GetText(), "`r`n`t "))
    Sleep(100)
    Send("^v")
    Sleep(100)
}

/**
 * Sends Jira mentions separated by commas.
 * @param {Array} Mentions Mentions to send.
 */
SendJiraMentions(Mentions) {
    for mention in Mentions
        Send(mention ", ")
}

/**
 * Checks whether the active window title contains TimeTracker.
 * @returns {Boolean} True when TimeTracker is active.
 */
IsTimeTrackerActive() {
    window := WinExist("A")
    return window && InStr(WinGetTitle(window), "TimeTracker", true) > 0
}

/**
 * Fills a TimeTracker entry.
 * @param {String} Ticket Ticket number.
 * @param {String} Message Entry description.
 * @param {String} [StartTime=""] Start time, or "now".
 * @param {String} [EndTime=""] End time, or "now".
 */
TimeEntry(Ticket, Message, StartTime := "", EndTime := "") {
    wait := TimeSpan.FromMilliseconds(50)
    Keyboard.SendWait(Ticket, TimeSpan.FromSeconds(1))
    Keyboard.SendWait("{Enter}", wait)
    Keyboard.SendWait("{Tab}", wait)
    Keyboard.SendWait("^a", wait)
    Keyboard.SendWait(Message, wait)
    Keyboard.SendWait("{Tab}", wait)
    if StartTime {
        if (StrLower(StartTime) = "now")
            StartTime := FormatTime(, "hh:mm tt")
        Keyboard.SendWait(StartTime, wait)
    }
    Keyboard.SendWait("{Tab}", wait)
    if EndTime {
        if (StrLower(EndTime) = "now")
            EndTime := FormatTime(, "hh:mm tt")
        Keyboard.SendWait(EndTime, wait)
    }
    Keyboard.SendWait("{Tab 3}", wait)
}
;@endregion Functions

;@region Hotkeys
^!v::PasteDbForJira()
;@endregion Hotkeys

;@region Hotstrings
#HotIf WinActive("ahk_exe chrome.exe") || WinActive("ahk_exe firefox.exe")
:Xco:@devs::SendJiraMentions(GetDevs())
:Xco:@ops::SendJiraMentions(GetDevOps())
:o:sr::Self resolved^{Enter}
:o*X:{f::WrapClipboardText("From error log:")
:o*X:{c::WrapClipboardText(, "code")
:o*X:{q::WrapClipboardText(, "quote")
#HotIf

#HotIf IsTimeTrackerActive()
; Meetings
:coX:mday::TimeEntry("TASK-121", "Daily Huddle", "10:00 AM", "10:30 AM")
:coX:mplan::TimeEntry("Task-121", "Weekly Planning Meeting", "9:30 AM", "10:00 AM")
:coX:malldev::TimeEntry("TASK-108", "Weekly All Dev Meeting", "10:30 AM", "11:00 AM")
:coX:mtrain::TimeEntry("TASK-804", "Weekly developer training meeting", "10:30 AM", "11:00 AM")
:coX:mdevops::TimeEntry("TASK-318", "Weekly DevOps meeting", "9:30 AM", "10:00 AM")
:coX:mbhip::TimeEntry("TASK-136", "Monthly BHIP Meeting")
; Misc Tasks
:coX:tsteve::TimeEntry("TASK-169", "Investigate and resolve request")
:coX:ttom::TimeEntry("TASK-1183", "Investigate and resolve request")
:coX:tadam::TimeEntry("TASK-1223", "Investigate and resolve request")
:coX:tkarl::TimeEntry("TASK-1244", "Investigate and resolve request")
:coX:tgrace::TimeEntry("TASK-1581", "Investigate and resolve request")
:coX:tjim::TimeEntry("TASK-1884", "Investigate and resolve request")
:coX:temail::TimeEntry("TASK-205", "Manage general emails received by ")
:coX:ttest::TimeEntry("TASK-135", "Clean up errors in Test")
:coX:ttrain::TimeEntry("TASK-173", "Misc. Training")
:coX:tdoc::TimeEntry("TASK-150", "Update documentation for ")
; Time Entry shortcuts
:coX:irc::Send("Investigate, Resolve, Close")
:coX:iru::Send("Investigate, Respond, Update")
:coX:rc::Send("Review, Close")
#HotIf
;@endregion Hotstrings
