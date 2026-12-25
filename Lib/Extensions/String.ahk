;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\Classes\ExtensionBase.ahk"
#Include "%A_LineFile%\..\..\Classes\Validate.ahk"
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
     * @param {Boolean} [CaseSense=false] Whether the search is case-sensitive.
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

    /**
     * Converts the string to uppercase.
     * @returns {String} The uppercase string.
     */
    static ToUpper() => StrUpper(this)

    /**
     * Converts the string to lowercase.
     * @returns {String} The lowercase string.
     */
    static ToLower() => StrLower(this)

    /**
     * Replaces each space with a hyphen.
     * @returns {String} The resulting string.
     */
    static Hyphenate() => StrReplace(this, " ", "-")

    /**
     * Replaces each space with an underscore.
     * @returns {String} The resulting string.
     */
    static Underscore() => StrReplace(this, " ", "_")

    /**
     * Removes the specified number of leading spaces from each sufficiently indented line.
     * Lines with fewer spaces and all line endings are preserved.
     * @param {Integer} Spaces Number of spaces to remove; must be non-negative.
     * @returns {String} The dedented string.
     * @example "  one`n    two".Dedent(2) ; -> "one`n  two"
     */
    static Dedent(Spaces) {
        Validate.RequireInteger(Spaces, "Spaces")
        Validate.RequireNumberNonNegative(Spaces, "Spaces")
        if (Spaces = 0)
            return this

        result := ""
        position := 1
        while RegExMatch(this, "`am)^ +", &match, position) {
            result .= SubStr(this, position, match.Pos - position)
            indentation := match[0]
            result .= StrLen(indentation) >= Spaces ? SubStr(indentation, Spaces + 1) : indentation
            position := match.Pos + match.Len
        }
        return result SubStr(this, position)
    }

    /**
     * Checks whether the string starts with the specified text.
     * @param {String} Prefix Text to find at the start.
     * @param {Boolean} [CaseSense=false] Whether the comparison is case-sensitive.
     * @returns {Boolean} True if the prefix matches.
     */
    static StartsWith(Prefix, CaseSense := false) {
        Validate.RequireString(Prefix, "Prefix")
        Validate.RequireBoolean(CaseSense, "CaseSense")
        return StrCompare(SubStr(this, 1, StrLen(Prefix)), Prefix, CaseSense) = 0
    }

    /**
     * Checks whether the string ends with the specified text.
     * @param {String} Suffix Text to find at the end.
     * @param {Boolean} [CaseSense=false] Whether the comparison is case-sensitive.
     * @returns {Boolean} True if the suffix matches.
     */
    static EndsWith(Suffix, CaseSense := false) {
        Validate.RequireString(Suffix, "Suffix")
        Validate.RequireBoolean(CaseSense, "CaseSense")
        length := StrLen(Suffix)
        if (length = 0)
            return true
        return length <= StrLen(this) && StrCompare(SubStr(this, StrLen(this) - length + 1), Suffix, CaseSense) = 0
    }
    ;@endregion Instance Methods
}
;@endregion Class _StringExtensions
