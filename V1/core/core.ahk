/*  Core settings, hotstrings, and functions.

This module contains three parts: Auto-Execute, Universal Functions, and
Universal hotstrings.

It is key to note that ahk_v1_<System>.ahk is system specific where core.ahk is
universal. Core.ahk contains settings, hotstrings, and functions that are
desired across all other modules and used across all systems.

The Auto-Execute section sets global parameters across all other modules
imported by ahk_v1_<System>.ahk. These settings are essentially universal. If
there are system specific Auto-Execute commands those should be added to
the Auto-Execute section of ahk_v1_<System>.ahk.

The other sections are Universal Functions and Universal Hotstrings. These are
core hotstrings and functions that are needed on all systems. These functions
are sometimes required by other modules/functions. It is assumed by other
modules that this module is imported.
*/

; Functions
; ==============================================================================
timer_wrapper(func, args:="") {
    /*  A wrapper function to time the wrapped function

        This function takes in a func name and list of arguments (optional).
        That provided function is run with the provided arguments. That
        process is timed which is displayed at the end.

        Args:
            func (str): Name of function to be run on highlighted text
            args (str): Optional. Args for internal function
        Returns:
            None
    */
    start_time := A_TickCount

    %func%(args)

    end_time := A_TickCount
    t_diff := end_time - start_time
    MsgBox, % milli_to_hhmmss(t_diff)
}

click_and_return(x_dest, y_dest, speed:=0) {
    /*  Click a specified location and returns pointer to original location.
    */
    MouseGetPos,  x_orig, y_orig
    MouseMove, % x_dest, y_dest, 0
    Click Down
    Sleep 10  ; For stability and consistent results, increase if issues occur.
    Click Up
    MouseMove, % x_orig, y_orig, 0
    Return
}

SendLines(iter, wait:=0, r:=false) {
    For index, value in iter {
        SendWait(value, wait, r)
        SendWait("{Enter}", wait)
    }
}

; Hotstrings
; ==============================================================================
; X=Execute, ?=Within word, *=terminating char not required, B0=no backspace

; Hotkeys || ^ = Ctrl, ! = Alt, + = Shift
; ==============================================================================
; ^+Space::Pause, Toggle  ; Pause all active ahk processes
; ^!Space::Suspend, Toggle  ; Suspend all hotkeys
^!r::Reload  ; Reload all scripts.
^!w::Run AutoHotkey "C:\Program Files\AutoHotkey\WindowSpy.ahk"
^!b::Run ms-settings:bluetooth
^!c::Run "calc"  ; Windows calculator
XButton1::Send ^c
XButton2::Send ^v


; Testing Section:
; ==============================================================================
test_func() {
    Return "Nothing"
}


^!t::  ; Ctrl-Alt-T for temp function/hotkeys (one-offs uses or testing)
    MsgBox, % test_func()
Return
