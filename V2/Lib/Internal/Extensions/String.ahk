;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes"
#Include "ExtensionBase.ahk"
#Include "Validate.ahk"
;@endregion Includes

;@region Class _StringExtensions
; String.ahk - Extension methods for String objects and the String class
class _StringExtensions extends ExtensionBase {
    static Target := String

    ;@region Static Methods
    class StaticMethods {
        /**
         * Converts a strict AHK boolean (0 or 1) into "true" or "false".
         * @param {Boolean} Value The boolean value to convert.
         * @returns {String} "true" or "false".
         * @example
         * String.FromBool(1) ; -> "true"
         * String.FromBool(0) ; -> "false"
         */
        static FromBool(Value) {
            Validate.RequireBoolean(Value, "Value")
            return Value ? "true" : "false"
        }
    }
    ;@endregion Static Methods

    ;@region Instance Methods
    /**
     * Capitalizes the first character of the string and lowercases the rest.
     * @returns {String} The capitalized string.
     * @example
     * "hello".Capitalize() ; -> "Hello"
     * "".Capitalize() ; -> ""
     */
    static Capitalize() {
        if (this = "")
            return ""
        return StrUpper(SubStr(this, 1, 1)) . StrLower(SubStr(this, 2))
    }

    /**
     * Checks if the string contains a specified substring.
     * @param {String} Needle The substring to search for.
     * @param {Boolean} [CaseSense] Whether the search is case-sensitive. Default is false.
     * @returns {Boolean} True if found, false otherwise.
     * @example
     * "hello".Contains("e") ; -> true
     * "hello".Contains("E", true) ; -> false
     * "hello".Contains("E", false) ; -> true
     */
    static Contains(Needle, CaseSense := false) {
        Validate.RequireString(Needle, "Needle")
        Validate.RequireBoolean(CaseSense, "CaseSense")
        return InStr(this, Needle, CaseSense) > 0
    }
    ;@endregion Instance Methods
}
;@endregion class _StringExtensions
