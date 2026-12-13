;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Time.ahk"
;@endregion Includes

;@region Class Validate
/**
 * Provides input-validation helpers. Methods return no value; they throw TypeError for type mismatches and ValueError for invalid values or constraints.
 */
class Validate {
    ;@region TypeValidation
    /**
     * Requires a value of 0/false or 1/true. In AHK v2, there is no true Boolean instead 1 and 0 are used.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireBoolean(Value, Name) {
        if !(Value is Integer) || !(Value = 0 || Value = 1)
            throw TypeError("Expected a Boolean value for '" . Name . "'", -1, Value)
    }

    /**
     * Requires a value to be an instance of the expected type.
     * @param {Any} Value The value to validate.
     * @param {Class} ExpectedType The expected class.
     * @param {String} Name The name of the value.
     * @param {String} [TypeName=ExpectedType.Prototype.__Class] The expected type name for the error message.
     */
    static RequireType(Value, ExpectedType, Name, TypeName := ExpectedType.Prototype.__Class) {
        if !(Value is ExpectedType) {
            article := RegExMatch(TypeName, "i)^[aeiou]") ? "an" : "a"
            throw TypeError("Expected " . article . " " . TypeName . " for '" . Name "'", -1, Value)
        }
    }

    /**
     * Requires a callable object.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireCallable(Value, Name) {
        if !HasMethod(Value, "Call")
            throw TypeError("Expected a callable object for '" . Name "'", -1, Value)
    }

    /**
     * Requires a value to be either an instance of the expected type or a callable object.
     * @param {Any} Value The value to validate.
     * @param {Class} ExpectedType The expected class.
     * @param {String} Name The name of the value.
     * @param {String} [TypeName=ExpectedType.Prototype.__Class] The expected type name for the error message.
     */
    static RequireTypeOrCallable(Value, ExpectedType, Name, TypeName := ExpectedType.Prototype.__Class) {
        if !(Value is ExpectedType || HasMethod(Value, "Call")) {
            article := RegExMatch(TypeName, "i)^[aeiou]") ? "an" : "a"
            throw TypeError("Expected " . article . " " . TypeName . " or a callable object for '" . Name . "'", -1, Value)
        }
    }

    /**
     * Requires a TimeSpan object.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireTimeSpan(Value, Name) {
        this.RequireType(Value, TimeSpan, Name)
    }
    ;@endregion TypeValidation

    ;@region StringValidation
    /**
     * Requires a string.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireString(Value, Name) {
        this.RequireType(Value, String, Name)
    }
    ;@endregion StringValidation

    ;@region NumberValidation
    /**
     * Requires a number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumber(Value, Name) {
        this.RequireType(Value, Number, Name)
    }

    /**
     * Requires an integer.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireInteger(Value, Name) {
        this.RequireType(Value, Integer, Name)
    }

    /**
     * Requires a float.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireFloat(Value, Name) {
        this.RequireType(Value, Float, Name)
    }

    /**
     * Requires a negative number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumberNegative(Value, Name) {
        this.RequireNumberLessThan(Value, 0, Name)
    }

    /**
     * Requires a non-negative number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumberNonNegative(Value, Name) {
        this.RequireNumberGreaterOrEqual(Value, 0, Name)
    }

    /**
     * Requires a positive number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumberPositive(Value, Name) {
        this.RequireNumberGreaterThan(Value, 0, Name)
    }

    /**
     * Requires a non-zero number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     */
    static RequireNumberNonZero(Value, Name) {
        this.RequireNumberNotEqual(Value, 0, Name)
    }

    /**
     * Requires a number to not be equal to the specified target.
     * @param {Any} Value The value to validate.
     * @param {Number} Target The target value that Value must not equal.
     * @param {String} Name The name of the value.
     */
    static RequireNumberNotEqual(Value, Target, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Target, "Target")
        if (Value = Target)
            throw ValueError(Name . " must not be equal to " . Target . ".", -1, Value)
    }

    /**
     * Requires a number to be greater than the specified minimum.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {String} Name The name of the value.
     */
    static RequireNumberGreaterThan(Value, Min, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Min, "Min")
        if (Value <= Min)
            throw ValueError(Name . " must be greater than " . Min . ".", -1, Value)
    }

    /**
     * Requires a number to be greater than or equal to the specified minimum.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {String} Name The name of the value.
     */
    static RequireNumberGreaterOrEqual(Value, Min, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Min, "Min")
        if (Value < Min)
            throw ValueError(Name . " must be greater than or equal to " . Min . ".", -1, Value)
    }

    /**
     * Requires a number to be less than the specified maximum.
     * @param {Any} Value The value to validate.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     */
    static RequireNumberLessThan(Value, Max, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Max, "Max")
        if (Value >= Max)
            throw ValueError(Name . " must be less than " . Max . ".", -1, Value)
    }

    /**
     * Requires a number to be less than or equal to the specified maximum.
     * @param {Any} Value The value to validate.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     */
    static RequireNumberLessOrEqual(Value, Max, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Max, "Max")
        if (Value > Max)
            throw ValueError(Name . " must be less than or equal to " . Max . ".", -1, Value)
    }

    /**
     * Requires a number to be within a specified range.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     */
    static RequireNumberRange(Value, Min, Max, Name) {
        this.RequireNumber(Value, Name)
        this.RequireNumber(Min, "Min")
        this.RequireNumber(Max, "Max")
        if (Value < Min || Value > Max)
            throw ValueError(Name . " must be between " . Min . " and " . Max . ".", -1, Value)
    }
    ;@endregion NumberValidation

    ;@region PathValidation
    /**
     * Requires a string to be a syntactically valid Windows file or directory path
     * (the path does not need to exist yet).
     * @param {Any} Path The path to validate.
     * @param {String} [Name="Path"] The name of the value.
     */
    static RequireValidPath(Path, Name := "Path") {
        this.RequireString(Path, Name)

        trimmed := Trim(Path)
        if (trimmed = "")
            throw ValueError(Name . " cannot be empty.", -1, Path)

        ; Strip optional extended-length prefix (\\?\) before checking illegal characters
        checkPath := RegExReplace(trimmed, "^\\\\\?\\")

        ; Reject Windows-illegal filename characters (< > " | ? *) and ASCII control chars (0x00–0x1F)
        if RegExMatch(checkPath, '[<>"|?*\x00-\x1F]')
            throw ValueError(Name . " contains illegal path characters.", -1, Path)

        ; Reject colons anywhere except drive-letter position (e.g., "C:\...")
        colonPos := InStr(checkPath, ":")
        if (colonPos > 0) {
            if (colonPos != 2 || !RegExMatch(checkPath, "^[A-Za-z]:"))
                throw ValueError(Name . " contains an invalid colon placement.", -1, Path)
            ; Ensure no second colon appears later in the path (e.g., NTFS alternate data streams)
            if InStr(checkPath, ":", , 3)
                throw ValueError(Name . " contains an invalid colon placement.", -1, Path)
        }

        ; Validate each path segment for reserved Windows device names (CON, PRN, AUX, NUL, COM1-9, LPT1-9)
        ; and trailing spaces/dots (which Windows silently strips or rejects)
        for _, segment in StrSplit(checkPath, [
            "\",
            "/"
        ]) {
            if (segment = "" || segment = "." || segment = "..")
                continue
            if RegExMatch(segment, "i)^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\..*)?$")
                throw ValueError(Name . " contains a reserved Windows device name: '" . segment . "'", -1, Path)
            if RegExMatch(segment, "[ .]$")
                throw ValueError(Name . " contains a segment ending with a space or period: '" . segment . "'", -1, Path)
        }
    }

    /**
     * Requires a path to be valid and exist on disk.
     * @param {Any} Path The path to validate.
     * @param {String} [Name="Path"] The name of the value.
     * @param {String} [ExpectedType=""] Optional constraint: "File", "Dir", or "" for either.
     */
    static RequireExistingPath(Path, Name := "Path", ExpectedType := "") {
        this.RequireValidPath(Path, Name)
        this.RequireString(ExpectedType, "ExpectedType")

        attrs := FileExist(Path)
        if (attrs = "")
            throw ValueError(Name . " does not exist: '" . Path . "'", -1, Path)

        if (ExpectedType = "File" && InStr(attrs, "D"))
            throw ValueError(Name . " must be a file, not a directory: '" . Path . "'", -1, Path)
        if (ExpectedType = "Dir" && !InStr(attrs, "D"))
            throw ValueError(Name . " must be a directory, not a file: '" . Path . "'", -1, Path)
        if (ExpectedType != "" && ExpectedType != "File" && ExpectedType != "Dir")
            throw ValueError("ExpectedType must be 'File', 'Dir', or ''.", -1, ExpectedType)
    }
    ;@endregion PathValidation
}
;@endregion Class Validate
