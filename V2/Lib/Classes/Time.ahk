;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\"
#Include "Validate.ahk"
;@endregion Includes

;@region Class TimeSpan
/**
 * Represents a time interval (duration) with utilities for unit conversion,
 * arithmetic, string parsing, and custom string formatting.
 * @property {Integer} TotalMilliseconds Duration in milliseconds. This value can be changed after construction.
 * @property {Float} TotalSeconds Duration in seconds, including fractional part.
 * @property {Float} TotalMinutes Duration in minutes, including fractional part.
 * @property {Float} TotalHours Duration in hours, including fractional part.
 * @property {Float} TotalDays Duration in days, including fractional part.
 * @property {Integer} Milliseconds The milliseconds component of the time interval.
 * @property {Integer} Seconds The seconds component of the time interval.
 * @property {Integer} Minutes The minutes component of the time interval.
 * @property {Integer} Hours The hours component of the time interval.
 * @property {Integer} Days The whole days component of the time interval.
 * @example
 * TimeSpan.FromMilliseconds(500) ; -> TotalMilliseconds = 500
 * TimeSpan.FromSeconds(1)        ; -> TotalMilliseconds = 1000
 * TimeSpan.FromMinutes(1)        ; -> TotalMilliseconds = 60000
 * TimeSpan.FromHours(1)          ; -> TotalMilliseconds = 3600000
 * TimeSpan.FromDays(1)           ; -> TotalMilliseconds = 86400000
 */
class TimeSpan {
    ;@region ConstructorMethods
    /**
     * Initializes a new instance of the TimeSpan class.
     * @param {Number} [Milliseconds=0] Duration in milliseconds.
     */
    __New(Milliseconds := 0) {
        Validate.RequireNumber(Milliseconds, "Milliseconds")

        /**
         * Gets or sets the duration in milliseconds, rounded to the nearest integer.
         * @type {Integer}
         */
        this.TotalMilliseconds := Integer(Round(Milliseconds))
    }

    /**
     * Gets a TimeSpan that represents a zero time interval.
     * @type {TimeSpan}
     */
    static Zero => TimeSpan(0)
    ;@endregion ConstructorMethods

    ;@region Properties
    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional seconds.
     * @type {Float}
     */
    TotalSeconds => this.TotalMilliseconds / 1000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional minutes.
     * @type {Float}
     */
    TotalMinutes => this.TotalMilliseconds / 60000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional hours.
     * @type {Float}
     */
    TotalHours => this.TotalMilliseconds / 3600000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional days.
     * @type {Float}
     */
    TotalDays => this.TotalMilliseconds / 86400000

    /**
     * Gets the milliseconds component (-999 to 999) of the time interval.
     * @type {Integer}
     */
    Milliseconds => Mod(Integer(this.TotalMilliseconds), 1000)

    /**
     * Gets the seconds component (-59 to 59) of the time interval.
     * @type {Integer}
     */
    Seconds => Mod(Integer(this.TotalMilliseconds / 1000), 60)

    /**
     * Gets the minutes component (-59 to 59) of the time interval.
     * @type {Integer}
     */
    Minutes => Mod(Integer(this.TotalMilliseconds / 60000), 60)

    /**
     * Gets the hours component (-23 to 23) of the time interval.
     * @type {Integer}
     */
    Hours => Mod(Integer(this.TotalMilliseconds / 3600000), 24)

    /**
     * Gets the days component of the time interval (truncates toward zero).
     * @type {Integer}
     */
    Days => Integer(this.TotalMilliseconds / 86400000)
    ;@endregion Properties

    ;@region FactoryMethods
    /**
     * Returns a TimeSpan that represents a specified number of milliseconds.
     * @param {Number} Milliseconds Duration in milliseconds
     * @returns {TimeSpan} The resulting duration.
     * @example TimeSpan.FromMilliseconds(500) ; -> TimeSpan with TotalMilliseconds = 500
     */
    static FromMilliseconds(Milliseconds) {
        Validate.RequireNumber(Milliseconds, "Milliseconds")
        return TimeSpan(Milliseconds)
    }

    /**
     * Returns a TimeSpan that represents a specified number of seconds.
     * @param {Number} Seconds Duration in seconds
     * @returns {TimeSpan} The resulting duration.
     * @example TimeSpan.FromSeconds(5) ; -> TimeSpan with TotalMilliseconds = 5000
     */
    static FromSeconds(Seconds) {
        Validate.RequireNumber(Seconds, "Seconds")
        return TimeSpan(Seconds * 1000)
    }

    /**
     * Returns a TimeSpan that represents a specified number of minutes.
     * @param {Number} Minutes Duration in minutes
     * @returns {TimeSpan} The resulting duration.
     * @example TimeSpan.FromMinutes(5) ; -> TimeSpan with TotalMilliseconds = 300000
     */
    static FromMinutes(Minutes) {
        Validate.RequireNumber(Minutes, "Minutes")
        return TimeSpan(Minutes * 60000)
    }

    /**
     * Returns a TimeSpan that represents a specified number of hours.
     * @param {Number} Hours Duration in hours
     * @returns {TimeSpan} The resulting duration.
     * @example TimeSpan.FromHours(5) ; -> TimeSpan with TotalMilliseconds = 18000000
     */
    static FromHours(Hours) {
        Validate.RequireNumber(Hours, "Hours")
        return TimeSpan(Hours * 3600000)
    }

    /**
     * Returns a TimeSpan that represents a specified number of days.
     * @param {Number} Days Duration in days
     * @returns {TimeSpan} The resulting duration.
     * @example TimeSpan.FromDays(5) ; -> TimeSpan with TotalMilliseconds = 432000000
     */
    static FromDays(Days) {
        Validate.RequireNumber(Days, "Days")
        return TimeSpan(Days * 86400000)
    }
    ;@endregion FactoryMethods

    ;@region UtilityMethods
    /**
     * Calculates the duration between two YYYYMMDDHH24MISS timestamps (Date2 - Date1) with a resolution of seconds.
     * @param {String} Date1 Start timestamp in YYYYMMDDHH24MISS format.
     * @param {String} Date2 End timestamp in YYYYMMDDHH24MISS format.
     * @returns {TimeSpan} The difference between the timestamps.
     * @example TimeSpan.Between("20240101000000", "20240101050000") ; -> TimeSpan with TotalMilliseconds = 18000000
     */
    static Between(Date1, Date2) {
        Validate.RequireString(Date1, "Date1")
        Validate.RequireString(Date2, "Date2")

        try {
            return TimeSpan(DateDiff(Date2, Date1, "Seconds") * 1000)
        } catch as err {
            throw ValueError("Invalid date format: '" . Date1 . "' or '" . Date2 . "'", -1, Date1 . " " . Date2)
        }
    }

    /**
     * Parses a duration string into a TimeSpan instance.
     * Supports an optional sign and day count before "hh:mm:ss[.fff]"; separate the day count with "." or a literal "d" (optionally followed by whitespace). Also supports "[-]mm:ss[.fff]" and "[-]ss[.fff]".
     * @param {String} IntervalString String representation of the time interval.
     * @returns {TimeSpan} The parsed duration.
     * @example TimeSpan.Parse("1.05:30:15.250") ; -> TimeSpan with TotalMilliseconds = 106215250
     */
    static Parse(IntervalString) {
        Validate.RequireString(IntervalString, "IntervalString")

        trimmed := Trim(IntervalString)
        if (trimmed = "")
            throw ValueError("Input string cannot be empty.", -1, IntervalString)

        ; Match optional sign, optional days (with '.' or 'd '/whitespace), and time parts
        pattern := "^([+-])?(?:(\d+)(?:d\s*|\.(?=\d+:\d+)))?(?:(?:(\d+):)?(\d+):)?(\d+)(?:\.(\d+))?$"
        if !RegExMatch(trimmed, pattern, &m)
            throw ValueError("Invalid TimeSpan format: '" . IntervalString . "'", -1, IntervalString)

        sign := (m[1] = "-") ? -1 : 1
        days := (m[2] != "") ? Integer(m[2]) : 0

        ; Distinguish between "hh:mm:ss" (m[3] & m[4] set) and "mm:ss" (only m[4] set)
        if (m[3] != "") {
            hours := Integer(m[3])
            minutes := Integer(m[4])
        } else if (m[4] != "") {
            if (days > 0)
                throw ValueError("Ambiguous days with mm:ss format: '" . IntervalString . "'", -1, IntervalString)
            hours := 0
            minutes := Integer(m[4])
        } else {
            if (days > 0)
                throw ValueError("Ambiguous days with seconds-only format: '" . IntervalString . "'", -1, IntervalString)
            hours := 0
            minutes := 0
        }

        seconds := Integer(m[5])

        ; Truncate fractional seconds to milliseconds
        ms := 0
        if (m[6] != "") {
            fracStr := SubStr(m[6] . "000", 1, 3)
            ms := Integer(fracStr)
        }

        totalMs := ((days * 86400000) + (hours * 3600000) + (minutes * 60000) + (seconds * 1000) + ms) * sign
        return TimeSpan(totalMs)
    }

    /**
     * Attempts to parse a duration string without throwing an error.
     * @param {String} Str The string to parse.
     * @param {VarRef} Result Receives the parsed TimeSpan if successful, or "" on failure.
     * @returns {Boolean} True if parsing succeeded; otherwise, false.
     * @example
     * success := TimeSpan.TryParse("1.05:30:15.250", &result) ; success -> true, result.TotalMilliseconds -> 106215250
     */
    static TryParse(Str, &Result) {
        try {
            Result := TimeSpan.Parse(Str)
            return true
        } catch {
            Result := ""
            return false
        }
    }
    ;@endregion UtilityMethods

    ;@region ComparisonMethods
    /**
     * Compares the current TimeSpan with another TimeSpan.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Integer} -1 if this < Other, 0 if equal, or 1 if this > Other.
     * @example
     * result := TimeSpan.Parse("1.05:30:15.250").CompareTo(TimeSpan.Parse("1.05:30:15.250")) ; -> 0
     * result := TimeSpan.Parse("1.05:30:15.250").CompareTo(TimeSpan.Parse("0.05:30:15.250")) ; -> 1
     * result := TimeSpan.Parse("0.05:30:15.250").CompareTo(TimeSpan.Parse("1.05:30:15.250")) ; -> -1
     */
    CompareTo(Other) {
        Validate.RequireTimeSpan(Other, "Other")

        if (this.TotalMilliseconds < Other.TotalMilliseconds)
            return -1
        if (this.TotalMilliseconds > Other.TotalMilliseconds)
            return 1
        return 0
    }

    /**
     * Compares the current TimeSpan with another TimeSpan for equality.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Boolean} True if this equals Other; otherwise, false.
     */
    IsEqual(Other) {
        Validate.RequireTimeSpan(Other, "Other")
        return this.TotalMilliseconds = Other.TotalMilliseconds
    }

    /**
     * Compares the current TimeSpan with another TimeSpan to determine if it is less than the other.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Boolean} True if this is less than Other; otherwise, false.
     */
    IsLessThan(Other) {
        Validate.RequireTimeSpan(Other, "Other")
        return this.TotalMilliseconds < Other.TotalMilliseconds
    }

    /**
     * Compares the current TimeSpan with another TimeSpan to determine if it is greater than the other.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Boolean} True if this is greater than Other; otherwise, false.
     */
    IsGreaterThan(Other) {
        Validate.RequireTimeSpan(Other, "Other")
        return this.TotalMilliseconds > Other.TotalMilliseconds
    }

    /**
     * Compares the current TimeSpan with another TimeSpan to determine if it is less than or equal to the other.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Boolean} True if this is less than or equal to Other; otherwise, false.
     */
    IsLessThanOrEqual(Other) {
        Validate.RequireTimeSpan(Other, "Other")
        return this.TotalMilliseconds <= Other.TotalMilliseconds
    }

    /**
     * Compares the current TimeSpan with another TimeSpan to determine if it is greater than or equal to the other.
     * @param {TimeSpan} Other Duration to compare as a {@link TimeSpan}.
     * @returns {Boolean} True if this is greater than or equal to Other; otherwise, false.
     */
    IsGreaterThanOrEqual(Other) {
        Validate.RequireTimeSpan(Other, "Other")
        return this.TotalMilliseconds >= Other.TotalMilliseconds
    }
    ;@endregion ComparisonMethods


    ;@region ArithmeticMethods
    /**
     * Returns a new TimeSpan whose value is the sum of this instance and OtherSpan.
     * @param {TimeSpan} OtherSpan Duration to add as a {@link TimeSpan}.
     * @returns {TimeSpan} The sum.
     */
    Add(OtherSpan) {
        Validate.RequireTimeSpan(OtherSpan, "OtherSpan")
        return TimeSpan(this.TotalMilliseconds + OtherSpan.TotalMilliseconds)
    }

    /**
     * Returns a new TimeSpan whose value is the difference between this instance and OtherSpan.
     * @param {TimeSpan} OtherSpan Duration to subtract as a {@link TimeSpan}.
     * @returns {TimeSpan} The difference.
     */
    Subtract(OtherSpan) {
        Validate.RequireTimeSpan(OtherSpan, "OtherSpan")
        return TimeSpan(this.TotalMilliseconds - OtherSpan.TotalMilliseconds)
    }

    /**
     * Returns a new TimeSpan whose value is multiplied by the specified factor.
     * @param {Number} Factor Multiplier
     * @returns {TimeSpan} The scaled duration.
     */
    Multiply(Factor) {
        Validate.RequireNumber(Factor, "Factor")
        return TimeSpan(this.TotalMilliseconds * Factor)
    }

    /**
     * Returns a new TimeSpan whose value is divided by the specified factor.
     * @param {Number} Factor Divisor
     * @returns {TimeSpan} The scaled duration.
     */
    Divide(Factor) {
        Validate.RequireNumberNonZero(Factor, "Factor")
        return TimeSpan(this.TotalMilliseconds / Factor)
    }
    ;@endregion ArithmeticMethods

    ;@region UnaryMethods
    /**
     * Returns a new TimeSpan whose value is the negated value of this instance.
     * @returns {TimeSpan} The negated duration.
     */
    Negate() => TimeSpan(-this.TotalMilliseconds)

    /**
     * Returns a new TimeSpan whose value is the absolute value of this instance.
     * @returns {TimeSpan} The absolute duration.
     */
    Duration() => TimeSpan(Abs(this.TotalMilliseconds))
    ;@endregion UnaryMethods

    ;@region StringMethods
    /**
     * Converts the current TimeSpan to a string.
     * Defaults to "{:d}d {:02d}:{:02d}:{:02d}.{:03d}" when FormatStr is omitted.
     * Supports custom format tokens: d, hh/h, mm, ss, fff/ff/f, and 'literal' text.
     * @param {String} [FormatStr=""] Custom format such as "hh:mm:ss.fff"; "" uses the default format.
     * @returns {String} The formatted duration, including a leading minus sign when negative.
     */
    ToString(FormatStr := "") {
        Validate.RequireString(FormatStr, "FormatStr")

        prefix := this.TotalMilliseconds < 0 ? "-" : ""
        d := Abs(this.Days)
        h := Abs(this.Hours)
        m := Abs(this.Minutes)
        s := Abs(this.Seconds)
        ms := Abs(this.Milliseconds)

        if (FormatStr = "")
            return prefix . Format("{:d}d {:02d}:{:02d}:{:02d}.{:03d}", d, h, m, s, ms)

        ; Tokenize single-quoted literals or format specifiers in a single pass
        out := prefix
        pos := 1
        len := StrLen(FormatStr)

        while (pos <= len) {
            if RegExMatch(FormatStr, "'([^']*)'|d+|h+|mm|ss|f+", &tok, pos) {
                ; Append any unmatched literal characters before the token
                if (tok.Pos > pos)
                    out .= SubStr(FormatStr, pos, tok.Pos - pos)

                t := tok[0]
                if (SubStr(t, 1, 1) = "'") {
                    out .= tok[1]
                } else {
                    switch t {
                        case "d":
                            out .= Format("{:d}", d)
                        case "hh":
                            out .= Format("{:02d}", h)
                        case "h":
                            out .= Format("{:d}", h)
                        case "mm":
                            out .= Format("{:02d}", m)
                        case "ss":
                            out .= Format("{:02d}", s)
                        case "f":
                            out .= SubStr(Format("{:03d}", ms), 1, 1)
                        case "ff":
                            out .= SubStr(Format("{:03d}", ms), 1, 2)
                        case "fff":
                            out .= Format("{:03d}", ms)
                        default:
                            out .= t
                    }
                }
                pos := tok.Pos + tok.Len
            } else {
                out .= SubStr(FormatStr, pos)
                break
            }
        }
        return out
    }
    ;@endregion StringMethods
}
;@endregion Class TimeSpan
