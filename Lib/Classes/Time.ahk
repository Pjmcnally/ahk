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

;@region Class DateTime
/**
 * Represents a time-zone-unaware Gregorian date and time with millisecond precision.
 * Values range from 1601-01-01 00:00:00.000 through 9999-12-31 23:59:59.999.
 * Local and UTC clock snapshots are not tagged or converted; callers must not mix them.
 * Arithmetic treats every day as 24 hours and does not apply time-zone or daylight-saving rules.
 * @property {String} Timestamp AutoHotkey-compatible YYYYMMDDHH24MISS timestamp.
 * @property {Integer} Year Four-digit year.
 * @property {Integer} Month Month from 1 to 12.
 * @property {Integer} Day Day of the month.
 * @property {Integer} Hour Hour from 0 to 23.
 * @property {Integer} Minute Minute from 0 to 59.
 * @property {Integer} Second Second from 0 to 59.
 * @property {Integer} Millisecond Millisecond from 0 to 999.
 * @property {DateTime} Date The date at midnight.
 * @property {TimeSpan} TimeOfDay Elapsed time since midnight.
 * @property {Integer} DayOfWeek Day of the week, with Sunday as 1.
 * @property {Integer} DayOfYear Day of the year.
 * @example DateTime.Parse("2024-02-29 12:30:45.123").Add(TimeSpan.FromSeconds(1)).ToString()
 */
class DateTime {
    ;@region ConstructorMethods
    /**
     * Creates a DateTime from a timestamp, or from the current local clock when omitted.
     * Accepts YYYYMMDD, YYYYMMDDHH24MISS[.fff], or YYYY-MM-DD[ HH:mm:ss[.fff]].
     * A "T" may replace the space. Fractional seconds may contain one to three digits.
     * @param {String} [Value] Timestamp to parse; omitted uses the current local time.
     */
    __New(Value := unset) {
        if !IsSet(Value) {
            now := DateTime.Now
            this._Timestamp := now.Timestamp
            this._Millisecond := now.Millisecond
            return
        }

        Validate.RequireString(Value, "Value")
        if RegExMatch(Value, "^(\d{8})(?:(\d{6})(?:\.(\d{1,3}))?)?$", &match) {
            timestamp := match[1] (match[2] != "" ? match[2] : "000000")
            fraction := match[3]
        } else if RegExMatch(Value, "^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,3}))?)?$", &match) {
            timestamp := match[1] match[2] match[3] (match[4] != "" ? match[4] match[5] match[6] : "000000")
            fraction := match[7]
        } else {
            throw ValueError("Invalid DateTime format.", -1, Value)
        }

        try DateAdd(timestamp, 0, "Seconds")
        catch ValueError
            throw ValueError("Invalid DateTime value.", -1, Value)

        this._Timestamp := timestamp
        this._Millisecond := fraction = "" ? 0 : Integer(SubStr(fraction "000", 1, 3))
    }

    /**
     * Gets the current local clock value, without time-zone information.
     * @type {DateTime}
     */
    static Now => this._ReadSystemTime(false)

    /**
     * Gets the current UTC clock value, without time-zone information.
     * @type {DateTime}
     */
    static UtcNow => this._ReadSystemTime(true)

    /**
     * Gets the current local date at midnight.
     * @type {DateTime}
     */
    static Today => DateTime(SubStr(A_Now, 1, 8))

    static _ReadSystemTime(Utc) {
        systemTime := Buffer(16, 0)
        DllCall(Utc ? "Kernel32\GetSystemTime" : "Kernel32\GetLocalTime", "Ptr", systemTime)
        return DateTime.FromParts(
            NumGet(systemTime, 0, "UShort"), NumGet(systemTime, 2, "UShort"),
            NumGet(systemTime, 6, "UShort"), NumGet(systemTime, 8, "UShort"),
            NumGet(systemTime, 10, "UShort"), NumGet(systemTime, 12, "UShort"),
            NumGet(systemTime, 14, "UShort"))
    }
    ;@endregion ConstructorMethods

    ;@region Properties
    /** @type {String} */
    Timestamp => this._Timestamp
    /** @type {Integer} */
    Year => Integer(SubStr(this.Timestamp, 1, 4))
    /** @type {Integer} */
    Month => Integer(SubStr(this.Timestamp, 5, 2))
    /** @type {Integer} */
    Day => Integer(SubStr(this.Timestamp, 7, 2))
    /** @type {Integer} */
    Hour => Integer(SubStr(this.Timestamp, 9, 2))
    /** @type {Integer} */
    Minute => Integer(SubStr(this.Timestamp, 11, 2))
    /** @type {Integer} */
    Second => Integer(SubStr(this.Timestamp, 13, 2))
    /** @type {Integer} */
    Millisecond => this._Millisecond

    /**
     * Gets the date at midnight.
     * @type {DateTime}
     */
    Date => DateTime(SubStr(this.Timestamp, 1, 8))

    /**
     * Gets the elapsed time since midnight.
     * @type {TimeSpan}
     */
    TimeOfDay => TimeSpan(((this.Hour * 60 + this.Minute) * 60 + this.Second) * 1000 + this.Millisecond)

    /**
     * Gets the day of the week, with Sunday as 1 and Saturday as 7.
     * @type {Integer}
     */
    DayOfWeek => Integer(FormatTime(this.Timestamp, "WDay"))

    /**
     * Gets the day of the year, from 1 to 366.
     * @type {Integer}
     */
    DayOfYear => Integer(FormatTime(this.Timestamp, "YDay"))
    ;@endregion Properties

    ;@region FactoryMethods
    /**
     * Creates a DateTime from individual date and time components.
     * @param {Integer} Year Year from 1601 through 9999.
     * @param {Integer} Month Month from 1 through 12.
     * @param {Integer} Day Day of the month.
     * @param {Integer} [Hour=0] Hour from 0 through 23.
     * @param {Integer} [Minute=0] Minute from 0 through 59.
     * @param {Integer} [Second=0] Second from 0 through 59.
     * @param {Integer} [Millisecond=0] Millisecond from 0 through 999.
     * @returns {DateTime} The specified date and time.
     */
    static FromParts(Year, Month, Day, Hour := 0, Minute := 0, Second := 0, Millisecond := 0) {
        Validate.RequireInteger(Day, "Day")
        Validate.RequireInteger(Hour, "Hour")
        Validate.RequireInteger(Minute, "Minute")
        Validate.RequireInteger(Second, "Second")
        Validate.RequireInteger(Millisecond, "Millisecond")
        daysInMonth := this.DaysInMonth(Year, Month)
        if (Day < 1 || Day > daysInMonth || Hour < 0 || Hour > 23
            || Minute < 0 || Minute > 59 || Second < 0 || Second > 59 || Millisecond < 0 || Millisecond > 999)
            throw ValueError("Invalid DateTime components.")
        return DateTime(Format("{:04d}{:02d}{:02d}{:02d}{:02d}{:02d}.{:03d}",
            Year, Month, Day, Hour, Minute, Second, Millisecond))
    }

    /**
     * Parses a timestamp using the formats accepted by the constructor.
     * @param {String} Value Timestamp to parse.
     * @returns {DateTime} The parsed date and time.
     */
    static Parse(Value) => DateTime(Value)

    /**
     * Attempts to parse a timestamp without throwing for invalid input.
     * @param {String} Value Timestamp to parse.
     * @param {VarRef} Result Receives the DateTime on success or "" on failure.
     * @returns {Boolean} True on success; otherwise false.
     */
    static TryParse(Value, &Result) {
        try Result := DateTime.Parse(Value)
        catch TypeError, ValueError {
            Result := ""
            return false
        }
        return true
    }
    ;@endregion FactoryMethods

    ;@region UtilityMethods
    /**
     * Determines whether a year is a Gregorian leap year.
     * @param {Integer} Year Year from 1601 through 9999.
     * @returns {Boolean} True if the year is a leap year.
     */
    static IsLeapYear(Year) {
        Validate.RequireInteger(Year, "Year")
        if (Year < 1601 || Year > 9999)
            throw ValueError("Year must be between 1601 and 9999.", -1, Year)
        return Mod(Year, 4) = 0 && (Mod(Year, 100) != 0 || Mod(Year, 400) = 0)
    }

    /**
     * Gets the number of days in a Gregorian month.
     * @param {Integer} Year Year from 1601 through 9999.
     * @param {Integer} Month Month from 1 through 12.
     * @returns {Integer} The number of days in the month.
     */
    static DaysInMonth(Year, Month) {
        leap := this.IsLeapYear(Year)
        Validate.RequireInteger(Month, "Month")
        if (Month < 1 || Month > 12)
            throw ValueError("Month must be between 1 and 12.", -1, Month)
        return Month = 2 ? (leap ? 29 : 28) : (Month = 4 || Month = 6 || Month = 9 || Month = 11 ? 30 : 31)
    }
    ;@endregion UtilityMethods

    ;@region ComparisonMethods
    /**
     * Compares this date and time with another, including milliseconds.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Integer} -1, 0, or 1.
     */
    CompareTo(Other) {
        Validate.RequireType(Other, DateTime, "Other")
        result := StrCompare(this.Timestamp, Other.Timestamp, true)
        if (result != 0)
            return result < 0 ? -1 : 1
        return this.Millisecond < Other.Millisecond ? -1 : (this.Millisecond > Other.Millisecond ? 1 : 0)
    }

    /**
     * Determines whether this date and time equals another.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Boolean} True if this value equals Other.
     */
    IsEqual(Other) => this.CompareTo(Other) = 0

    /**
     * Determines whether this date and time precedes another.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Boolean} True if this value precedes Other.
     */
    IsLessThan(Other) => this.CompareTo(Other) < 0

    /**
     * Determines whether this date and time follows another.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Boolean} True if this value follows Other.
     */
    IsGreaterThan(Other) => this.CompareTo(Other) > 0

    /**
     * Determines whether this date and time precedes or equals another.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Boolean} True if this value precedes or equals Other.
     */
    IsLessThanOrEqual(Other) => this.CompareTo(Other) <= 0

    /**
     * Determines whether this date and time follows or equals another.
     * @param {DateTime} Other Date and time to compare.
     * @returns {Boolean} True if this value follows or equals Other.
     */
    IsGreaterThanOrEqual(Other) => this.CompareTo(Other) >= 0
    ;@endregion ComparisonMethods

    ;@region ArithmeticMethods
    /**
     * Returns a new DateTime with the supplied duration added.
     * @param {TimeSpan} Span Duration to add; may be negative.
     * @returns {DateTime} The resulting date and time.
     */
    Add(Span) {
        Validate.RequireTimeSpan(Span, "Span")
        Validate.RequireInteger(Span.TotalMilliseconds, "Span.TotalMilliseconds")
        minDelta := -DateDiff(this.Timestamp, "16010101000000", "Seconds") * 1000 - this.Millisecond
        maxDelta := DateDiff("99991231235959", this.Timestamp, "Seconds") * 1000 + 999 - this.Millisecond
        if (Span.TotalMilliseconds < minDelta || Span.TotalMilliseconds > maxDelta)
            throw ValueError("Result is outside the supported DateTime range.")
        milliseconds := this.Millisecond + Span.TotalMilliseconds
        seconds := Floor(milliseconds / 1000)
        remainder := milliseconds - seconds * 1000
        return DateTime(DateAdd(this.Timestamp, seconds, "Seconds") "." Format("{:03d}", remainder))
    }

    /**
     * Subtracts a duration or another DateTime from this value.
     * @param {TimeSpan|DateTime} Other Duration or date and time to subtract.
     * @returns {DateTime|TimeSpan} The resulting date and time or signed duration.
     */
    Subtract(Other) {
        if (Other is DateTime)
            return TimeSpan(DateDiff(this.Timestamp, Other.Timestamp, "Seconds") * 1000 + this.Millisecond - Other.Millisecond)
        Validate.RequireTimeSpan(Other, "Other")
        return this.Add(Other.Negate())
    }

    /**
     * Adds milliseconds, rounded to the nearest millisecond.
     * @param {Number} Value Milliseconds to add.
     * @returns {DateTime} The resulting date and time.
     */
    AddMilliseconds(Value) => this.Add(TimeSpan.FromMilliseconds(Value))

    /**
     * Adds seconds, rounded to the nearest millisecond.
     * @param {Number} Value Seconds to add.
     * @returns {DateTime} The resulting date and time.
     */
    AddSeconds(Value) => this.Add(TimeSpan.FromSeconds(Value))

    /**
     * Adds minutes, rounded to the nearest millisecond.
     * @param {Number} Value Minutes to add.
     * @returns {DateTime} The resulting date and time.
     */
    AddMinutes(Value) => this.Add(TimeSpan.FromMinutes(Value))

    /**
     * Adds hours, rounded to the nearest millisecond.
     * @param {Number} Value Hours to add.
     * @returns {DateTime} The resulting date and time.
     */
    AddHours(Value) => this.Add(TimeSpan.FromHours(Value))

    /**
     * Adds 24-hour days, rounded to the nearest millisecond.
     * @param {Number} Value Days to add.
     * @returns {DateTime} The resulting date and time.
     */
    AddDays(Value) => this.Add(TimeSpan.FromDays(Value))

    /**
     * Adds calendar months, clamping the day to the last day of the target month.
     * @param {Integer} Months Number of months to add; may be negative.
     * @returns {DateTime} The resulting date and time.
     */
    AddMonths(Months) {
        Validate.RequireInteger(Months, "Months")
        monthIndex := this.Year * 12 + this.Month - 1
        if (Months < 1601 * 12 - monthIndex || Months > 9999 * 12 + 11 - monthIndex)
            throw ValueError("Result is outside the supported DateTime range.")
        monthIndex += Months
        year := monthIndex // 12
        month := Mod(monthIndex, 12) + 1
        return DateTime.FromParts(year, month, Min(this.Day, DateTime.DaysInMonth(year, month)),
            this.Hour, this.Minute, this.Second, this.Millisecond)
    }

    /**
     * Adds calendar years, clamping February 29 to February 28 when necessary.
     * @param {Integer} Years Number of years to add; may be negative.
     * @returns {DateTime} The resulting date and time.
     */
    AddYears(Years) {
        Validate.RequireInteger(Years, "Years")
        if (Years < 1601 - this.Year || Years > 9999 - this.Year)
            throw ValueError("Result is outside the supported DateTime range.")
        return this.AddMonths(Years * 12)
    }
    ;@endregion ArithmeticMethods

    ;@region StringMethods
    /**
     * Formats this value using AutoHotkey FormatTime tokens and f, ff, or fff for milliseconds.
     * Single-quoted text is literal, as in FormatTime. An empty format uses yyyy-MM-dd HH:mm:ss.fff.
     * @param {String} [FormatStr=""] Format string.
     * @returns {String} The formatted date and time.
     */
    ToString(FormatStr := "") {
        Validate.RequireString(FormatStr, "FormatStr")
        if (FormatStr = "")
            FormatStr := "yyyy-MM-dd HH:mm:ss.fff"
        if (StrLen(FormatStr) > 2000)
            throw ValueError("DateTime format cannot exceed 2000 characters.")

        formatTimeStr := ""
        milliseconds := Format("{:03d}", this.Millisecond)
        ; Placeholders keep fractional digits separate from adjacent FormatTime literals.
        usedChars := FormatStr FormatTime(this.Timestamp, "dddd MMMM tt")
        markers := []
        codePoint := 0xE000
        while (markers.Length < 3) {
            if (codePoint > 0xF8FF)
                throw ValueError("DateTime format contains too many reserved characters.")
            marker := Chr(codePoint++)
            if !InStr(usedChars, marker)
                markers.Push(marker)
        }
        quoted := false
        pos := 1
        while (pos <= StrLen(FormatStr)) {
            char := SubStr(FormatStr, pos, 1)
            if (char = "'") {
                if (SubStr(FormatStr, pos + 1, 1) = "'") {
                    formatTimeStr .= "''"
                    pos += 2
                    continue
                }
                quoted := !quoted
            }
            if (!quoted && char = "f") {
                count := 1
                while (SubStr(FormatStr, pos + count, 1) = "f")
                    count += 1
                if (count > 3)
                    throw ValueError("DateTime fractional format supports at most three f characters.")
                formatTimeStr .= markers[count]
                pos += count
                continue
            }
            formatTimeStr .= char
            pos += 1
        }
        if quoted
            throw ValueError("Unterminated quoted literal in DateTime format.")
        result := FormatTime(this.Timestamp, formatTimeStr)
        for count, marker in markers
            result := StrReplace(result, marker, SubStr(milliseconds, 1, count))
        return result
    }
    ;@endregion StringMethods
}
;@endregion Class DateTime
