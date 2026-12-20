/*  Core string functions and hotkeys.

These legacy functions have been migrated to V2 and are commented out.
Other V1 modules may still call the disabled functions.
*/

; Functions
; ==============================================================================
; Migrated to the V2 String extension.
; string_upper(string) {
;     /*  Call stringUpper as a function (not command)
;     */
;     StringUpper, res, string
;     Return res
; }

; string_lower(string) {
;     /*  Call stringLower as a function (not command)
;     */
;     StringLower, res, string
;     Return res
; }

; string_hyphenate(string) {
;     /*  Function to replace all spaces with hyphens '-'
;     */
;     res := StrReplace(string, " ", "-")
;     Return res
; }

; string_underscore(string) {
;     /*  Function to replace all spaces with underscore '_'
;     */
;     res := StrReplace(string, " ", "_")
;     Return res
; }

; dedent(str, spaces) {
;     /*  Removes a specified number of spaces from the beginning of each line.
;    Migrated to V2 String.Dedent.
;         Used to de-indent block strings. for example:
;         a :=
;         (
;             This string shouldn't have 12 spaces in front of it
;         )
;         a := dedent(a, 12)
;     */
;     pattern := "`am)^ {" . spaces . "}(.*)$"
;     res := RegExReplace(str, pattern, "$1")

;     return res
; }
