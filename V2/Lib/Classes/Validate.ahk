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
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireBoolean(Value, Name, StackOffset := -2) {
        if !(Value is Integer) || !(Value = 0 || Value = 1)
            throw TypeError("Expected a Boolean value for '" . Name . "'", StackOffset, Value)
    }

    /**
     * Requires a value to be an instance of the expected type.
     * @param {Any} Value The value to validate.
     * @param {Class} ExpectedType The expected class.
     * @param {String} Name The name of the value.
     * @param {String} [TypeName=ExpectedType.Prototype.__Class] The expected type name for the error message.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireType(Value, ExpectedType, Name, TypeName := ExpectedType.Prototype.__Class, StackOffset := -2) {
        if !(Value is ExpectedType) {
            article := RegExMatch(TypeName, "i)^[aeiou]") ? "an" : "a"
            throw TypeError("Expected " . article . " " . TypeName . " for '" . Name . "'", StackOffset, Value)
        }
    }

    /**
     * Requires a callable object.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireCallable(Value, Name, StackOffset := -2) {
        if !HasMethod(Value, "Call")
            throw TypeError("Expected a callable object for '" . Name . "'", StackOffset, Value)
    }

    /**
     * Requires a value to be either an instance of the expected type or a callable object.
     * @param {Any} Value The value to validate.
     * @param {Class} ExpectedType The expected class.
     * @param {String} Name The name of the value.
     * @param {String} [TypeName=ExpectedType.Prototype.__Class] The expected type name for the error message.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireTypeOrCallable(Value, ExpectedType, Name, TypeName := ExpectedType.Prototype.__Class, StackOffset := -2) {
        if !(Value is ExpectedType || HasMethod(Value, "Call")) {
            article := RegExMatch(TypeName, "i)^[aeiou]") ? "an" : "a"
            throw TypeError("Expected " . article . " " . TypeName . " or a callable object for '" . Name . "'", StackOffset, Value)
        }
    }

    /**
     * Requires a TimeSpan object.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireTimeSpan(Value, Name, StackOffset := -2) {
        this.RequireType(Value, TimeSpan, Name, , StackOffset - 1)
    }
    ;@endregion TypeValidation

    ;@region StringValidation
    /**
     * Requires a string.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireString(Value, Name, StackOffset := -2) {
        this.RequireType(Value, String, Name, , StackOffset - 1)
    }
    ;@endregion StringValidation

    ;@region NumberValidation
    /**
     * Requires a number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumber(Value, Name, StackOffset := -2) {
        this.RequireType(Value, Number, Name, , StackOffset - 1)
    }

    /**
     * Requires an integer.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireInteger(Value, Name, StackOffset := -2) {
        this.RequireType(Value, Integer, Name, , StackOffset - 1)
    }

    /**
     * Requires a float.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireFloat(Value, Name, StackOffset := -2) {
        this.RequireType(Value, Float, Name, , StackOffset - 1)
    }

    /**
     * Requires a negative number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberNegative(Value, Name, StackOffset := -2) {
        this.RequireNumberLessThan(Value, 0, Name, StackOffset - 1)
    }

    /**
     * Requires a non-negative number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberNonNegative(Value, Name, StackOffset := -2) {
        this.RequireNumberGreaterOrEqual(Value, 0, Name, StackOffset - 1)
    }

    /**
     * Requires a positive number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberPositive(Value, Name, StackOffset := -2) {
        this.RequireNumberGreaterThan(Value, 0, Name, StackOffset - 1)
    }

    /**
     * Requires a non-zero number.
     * @param {Any} Value The value to validate.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberNonZero(Value, Name, StackOffset := -2) {
        this.RequireNumberNotEqual(Value, 0, Name, StackOffset - 1)
    }

    /**
     * Requires a number to not be equal to the specified target.
     * @param {Any} Value The value to validate.
     * @param {Number} Target The target value that Value must not equal.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberNotEqual(Value, Target, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Target, "Target", StackOffset - 1)
        if (Value = Target)
            throw ValueError(Name . " must not be equal to " . Target . ".", StackOffset, Value)
    }

    /**
     * Requires a number to be greater than the specified minimum.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberGreaterThan(Value, Min, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Min, "Min", StackOffset - 1)
        if (Value <= Min)
            throw ValueError(Name . " must be greater than " . Min . ".", StackOffset, Value)
    }

    /**
     * Requires a number to be greater than or equal to the specified minimum.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberGreaterOrEqual(Value, Min, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Min, "Min", StackOffset - 1)
        if (Value < Min)
            throw ValueError(Name . " must be greater than or equal to " . Min . ".", StackOffset, Value)
    }

    /**
     * Requires a number to be less than the specified maximum.
     * @param {Any} Value The value to validate.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberLessThan(Value, Max, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Max, "Max", StackOffset - 1)
        if (Value >= Max)
            throw ValueError(Name . " must be less than " . Max . ".", StackOffset, Value)
    }

    /**
     * Requires a number to be less than or equal to the specified maximum.
     * @param {Any} Value The value to validate.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberLessOrEqual(Value, Max, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Max, "Max", StackOffset - 1)
        if (Value > Max)
            throw ValueError(Name . " must be less than or equal to " . Max . ".", StackOffset, Value)
    }

    /**
     * Requires a number to be within a specified range.
     * @param {Any} Value The value to validate.
     * @param {Number} Min The minimum allowed value.
     * @param {Number} Max The maximum allowed value.
     * @param {String} Name The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireNumberRange(Value, Min, Max, Name, StackOffset := -2) {
        this.RequireNumber(Value, Name, StackOffset - 1)
        this.RequireNumber(Min, "Min", StackOffset - 1)
        this.RequireNumber(Max, "Max", StackOffset - 1)
        if (Value < Min || Value > Max)
            throw ValueError(Name . " must be between " . Min . " and " . Max . ".", StackOffset, Value)
    }
    ;@endregion NumberValidation

    ;@region PathValidation
    /**
     * Requires a string to be a syntactically valid Windows file or directory path
     * (the path does not need to exist yet).
     * @param {Any} Path The path to validate.
     * @param {String} [Name="Path"] The name of the value.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireValidPath(Path, Name := "Path", StackOffset := -2) {
        this.RequireString(Path, Name, StackOffset - 1)

        trimmed := Trim(Path)
        if (trimmed = "")
            throw ValueError(Name . " cannot be empty.", StackOffset, Path)

        ; Strip optional extended-length prefix (\\?\) before checking illegal characters
        checkPath := RegExReplace(trimmed, "^\\\\\?\\")

        ; Reject Windows-illegal filename characters (< > " | ? *) and ASCII control chars (0x00–0x1F)
        if RegExMatch(checkPath, '[<>"|?*\x00-\x1F]')
            throw ValueError(Name . " contains illegal path characters.", StackOffset, Path)

        ; Reject colons anywhere except drive-letter position (e.g., "C:\...")
        colonPos := InStr(checkPath, ":")
        if (colonPos > 0) {
            if (colonPos != 2 || !RegExMatch(checkPath, "^[A-Za-z]:"))
                throw ValueError(Name . " contains an invalid colon placement.", StackOffset, Path)
            ; Ensure no second colon appears later in the path (e.g., NTFS alternate data streams)
            if InStr(checkPath, ":", , 3)
                throw ValueError(Name . " contains an invalid colon placement.", StackOffset, Path)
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
                throw ValueError(Name . " contains a reserved Windows device name: '" . segment . "'", StackOffset, Path)
            if RegExMatch(segment, "[ .]$")
                throw ValueError(Name . " contains a segment ending with a space or period: '" . segment . "'", StackOffset, Path)
        }
    }

    /**
     * Requires a path to be valid and exist on disk.
     * @param {Any} Path The path to validate.
     * @param {String} [Name="Path"] The name of the value.
     * @param {String} [ExpectedType=""] Optional constraint: "File", "Dir", or "" for either.
     * @param {Integer} [StackOffset=-2] Call stack offset for error reporting.
     */
    static RequireExistingPath(Path, Name := "Path", ExpectedType := "", StackOffset := -2) {
        this.RequireValidPath(Path, Name, StackOffset - 1)
        this.RequireString(ExpectedType, "ExpectedType", StackOffset - 1)

        attrs := FileExist(Path)
        if (attrs = "")
            throw ValueError(Name . " does not exist: '" . Path . "'", StackOffset, Path)

        if (ExpectedType = "File" && InStr(attrs, "D"))
            throw ValueError(Name . " must be a file, not a directory: '" . Path . "'", StackOffset, Path)
        if (ExpectedType = "Dir" && !InStr(attrs, "D"))
            throw ValueError(Name . " must be a directory, not a file: '" . Path . "'", StackOffset, Path)
        if (ExpectedType != "" && ExpectedType != "File" && ExpectedType != "Dir")
            throw ValueError("ExpectedType must be 'File', 'Dir', or ''.", StackOffset, ExpectedType)
    }
    ;@endregion PathValidation
}
;@endregion Class Validate
