;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Functions
/**
 * Sends the media play/pause key when the mouse is over a VLC video control.
 */
VlcTogglePlaybackOnClick() {
    MouseGetPos(, , , &control)
    if InStr(control, "VLC video")
        Send("{Media_Play_Pause}")
}
;@endregion Functions

;@region Hotkeys
#HotIf WinExist("ahk_exe vlc.exe")
~LButton::VlcTogglePlaybackOnClick()
#HotIf
;@endregion Hotkeys
