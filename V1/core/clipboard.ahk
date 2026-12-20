/*  Core Clipboard functions.

These legacy functions have been migrated to V2 and are commented out.
Other V1 modules may still call the disabled functions.
*/

; Functions
; ==============================================================================
; Migrated to the V2 Clipboard class.
; get_highlighted(persist=True, e=True) {
;     /*  Return whatever text is currently highlighted in the active window.
;
;         Args:
;             None
;         Returns:
;             str: Highlighted text
;     */
;
;     if (persist) {
;         ClipSaved := ClipboardAll
;     }
;     Sleep, 100
;     Clipboard =
;     Sleep, 100
;
;     Send ^c
;     ClipWait, 2, 1
;     if (ErrorLevel and e) {
;         MsgBox, % "No text selected.`r`n`r`nPlease select text and try again."
;         Return ""
;     } else if (ErrorLevel and not e) {
;         res :=
;     } else {
;         res := Clipboard
;     }
;
;     if (persist) {
;         Clipboard := ClipSaved
;         ClipSaved =
;     }
;
;     Return res
; }

; paste_contents(str) {
;     /*  Paste a string without disturbing contents of clipboard.
;
;     Args:
;         str (str): The text to be pasted
;     Returns:
;         None
;     */
;     ClipSaved := ClipboardAll
;     Clipboard := str
;     Sleep, 100
;     Send, ^v
;
;     ; This sleep is a bit weird. Without it, AutoHotkey will send a paste
;     ; command to the OS and then immediately restore the clipboard.
;     ; This happens so fast that the old contents get pasted instead of new.
;     Sleep, 100
;
;     Clipboard := ClipSaved
;     ClipSaved =
;
;     Return
; }

; clip_func(func) {
;     /*  Run func on highlighted text and replace text.
;
;         This function takes in a func name. That function is run on whatever
;         text is currently highlighted. The results are pasted over the
;         highlighted text.
;
;         Args:
;             func (str): Name of function to be run on highlighted text
;         Returns:
;             None
;     */
;     str := get_highlighted()
;     if (str) {
;         paste_contents(%func%(str))
;     }
;
;     Return
; }
