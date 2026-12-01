; Directives
#Requires AutoHotkey v2.0

; Includes
#Include "%A_LineFile%\..\..\Classes"
#Include "Validate.ahk"

; String.ahk - Extension methods for String objects and the String class
class _StringExtensions {
    static __New() {
        ; 1. Bind instance methods directly onto String.Prototype (e.g., "hello".Capitalize())
        for propName in this.OwnProps() {
            if (propName = "__Init" || propName = "__New" || propName = "Prototype" || propName = "Static")
                continue

            if HasMethod(this, propName) {
                String.Prototype.DefineProp(propName, {Call: this.%propName%})
            }
        }

        ; 2. Bind static methods onto the String class itself (e.g., String.FromBool(true))
        if this.HasOwnProp("StaticMethods") {
            for propName in this.StaticMethods.OwnProps() {
                if (propName = "__Init" || propName = "__New" || propName = "Prototype")
                    continue

                if HasMethod(this.StaticMethods, propName) {
                    String.DefineProp(propName, {Call: this.StaticMethods.%propName%})
                }
            }
        }
    }

    ;@region Static Methods
    class StaticMethods {
        /**
         * Converts a boolean (1/0 or truthy/falsy value) into "true" or "false".
         * @param {Boolean} Value The boolean value to convert.
         * @returns {String} "true" or "false".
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
     */
    static Capitalize() {
        if (this = "")
            return ""
        return StrUpper(SubStr(this, 1, 1)) . StrLower(SubStr(this, 2))
    }

    /**
     * Checks if the string contains a specified substring.
     * @param {String} Needle The substring to search for.
     * @param {Boolean} CaseSense Whether the search is case-sensitive.
     * @returns {Boolean} True if found, false otherwise.
     */
    static Contains(Needle, CaseSense := false) {
        Validate.RequireString(Needle, "Needle")
        Validate.RequireBoolean(CaseSense, "CaseSense")
        return InStr(this, Needle, CaseSense) > 0
    }
    ;@endregion Instance Methods
}
