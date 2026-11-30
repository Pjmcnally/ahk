#Requires AutoHotkey v2.0

/**
 * Represents a time interval (duration) with utilities for unit conversion,
 * arithmetic, string parsing, and custom string formatting.
 */
class TimeSpan {
    /**
     * Initializes a new instance of the TimeSpan class.
     * @param {(Number)} ms
     * The duration in milliseconds. Defaults to 0.
     */
    __New(ms := 0) {
        if !IsNumber(ms)
            throw TypeError("Expected a Number for 'ms'", -1, ms)

        /**
         * Gets or sets the value of the current TimeSpan expressed in whole and fractional milliseconds.
         * @type {(Number)}
         */
        this.TotalMilliseconds := Integer(ms)
    }

    /**
     * Gets a TimeSpan that represents a zero time interval.
     * @type {(TimeSpan)}
     */
    static Zero => TimeSpan(0)

    /**
     * Returns a TimeSpan that represents a specified number of milliseconds.
     * @param {(Number)} ms
     * @returns {(TimeSpan)}
     */
    static FromMilliseconds(ms) => TimeSpan(ms)

    /**
     * Returns a TimeSpan that represents a specified number of seconds.
     * @param {(Number)} Sec
     * @returns {(TimeSpan)}
     */
    static FromSeconds(Sec) => TimeSpan(Sec * 1000)

    /**
     * Returns a TimeSpan that represents a specified number of minutes.
     * @param {(Number)} Min
     * @returns {(TimeSpan)}
     */
    static FromMinutes(Min) => TimeSpan(Min * 60000)

    /**
     * Returns a TimeSpan that represents a specified number of hours.
     * @param {(Number)} Hr
     * @returns {(TimeSpan)}
     */
    static FromHours(Hr) => TimeSpan(Hr * 3600000)

    /**
     * Returns a TimeSpan that represents a specified number of days.
     * @param {(Number)} Days
     * @returns {(TimeSpan)}
     */
    static FromDays(Days) => TimeSpan(Days * 86400000)

    /**
     * Calculates the duration between two YYYYMMDDHH24MISS timestamps (Date2 - Date1).
     * @param {(String)} Date1
     * The start timestamp in YYYYMMDDHH24MISS format.
     * @param {(String)} Date2
     * The end timestamp in YYYYMMDDHH24MISS format.
     * @returns {(TimeSpan)}
     */
    static Between(Date1, Date2) {
        return TimeSpan(DateDiff(Date2, Date1, "Seconds") * 1000)
    }

    /**
     * Parses a duration string into a TimeSpan instance.
     * Supported formats: "[-][d.|d ]hh:mm:ss[.fff]", "[-]mm:ss[.fff]", or "[-]ss[.fff]".
     * @param {(String)} Str
     * The string representation of the time interval.
     * @returns {(TimeSpan)}
     */
    static Parse(Str) {
        if !(Str is String)
            throw TypeError("Expected a String for 'Str'", -1, Str)

        trimmed := Trim(Str)
        if (trimmed = "")
            throw ValueError("Input string cannot be empty.", -1, Str)

        ; Match optional sign, optional days (with '.' or 'd '/whitespace), and time parts
        pattern := "^([+-])?(?:(\d+)(?:d\s*|\.(?=\d+:\d+)))?(?:(?:(\d+):)?(\d+):)?(\d+)(?:\.(\d+))?$"
        if !RegExMatch(trimmed, pattern, &m)
            throw ValueError("Invalid TimeSpan format: '" . Str . "'", -1, Str)

        sign := (m[1] = "-") ? -1 : 1
        days := (m[2] != "") ? Integer(m[2]) : 0

        ; Distinguish between "hh:mm:ss" (m[3] & m[4] set) and "mm:ss" (only m[4] set)
        if (m[3] != "") {
            hours := Integer(m[3])
            minutes := Integer(m[4])
        } else if (m[4] != "") {
            if (days > 0)
                throw ValueError("Ambiguous days with mm:ss format: '" . Str . "'", -1, Str)
            hours := 0
            minutes := Integer(m[4])
        } else {
            if (days > 0)
                throw ValueError("Ambiguous days with seconds-only format: '" . Str . "'", -1, Str)
            hours := 0
            minutes := 0
        }

        seconds := Integer(m[5])

        ; Convert fractional seconds (up to nanosecond precision) to milliseconds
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
     * @param {(String)} Str
     * The string to parse.
     * @param {(VarRef)} Result
     * Receives the parsed TimeSpan if successful, or "" on failure.
     * @returns {(Boolean)} True if parsing succeeded; otherwise, false.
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

    /**
     * Compares the current TimeSpan with another TimeSpan.
     * @param {(TimeSpan)} Other
     * @returns {(Number)} -1 if this < Other, 0 if equal, 1 if this > Other
     */
    CompareTo(Other) {
        if !(Other is TimeSpan)
            throw TypeError("Expected a TimeSpan instance.", -1, Other)

        if (this.TotalMilliseconds < Other.TotalMilliseconds)
            return -1
        if (this.TotalMilliseconds > Other.TotalMilliseconds)
            return 1
        return 0
    }

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional seconds.
     * @type {(Float)}
     */
    TotalSeconds => this.TotalMilliseconds / 1000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional minutes.
     * @type {(Float)}
     */
    TotalMinutes => this.TotalMilliseconds / 60000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional hours.
     * @type {(Float)}
     */
    TotalHours => this.TotalMilliseconds / 3600000

    /**
     * Gets the value of the current TimeSpan expressed in whole and fractional days.
     * @type {(Float)}
     */
    TotalDays => this.TotalMilliseconds / 86400000

    /**
     * Gets the days component of the time interval (truncates toward zero).
     * @type {(Integer)}
     */
    Days => Integer(this.TotalMilliseconds / 86400000)

    /**
     * Gets the hours component (-23 to 23) of the time interval.
     * @type {(Integer)}
     */
    Hours => Mod(Integer(this.TotalMilliseconds / 3600000), 24)

    /**
     * Gets the minutes component (-59 to 59) of the time interval.
     * @type {(Integer)}
     */
    Minutes => Mod(Integer(this.TotalMilliseconds / 60000), 60)

    /**
     * Gets the seconds component (-59 to 59) of the time interval.
     * @type {(Integer)}
     */
    Seconds => Mod(Integer(this.TotalMilliseconds / 1000), 60)

    /**
     * Gets the milliseconds component (-999 to 999) of the time interval.
     * @type {(Integer)}
     */
    Milliseconds => Mod(Integer(this.TotalMilliseconds), 1000)

    /**
     * Returns a new TimeSpan whose value is the sum of this instance and OtherSpan.
     * @param {(TimeSpan)} OtherSpan
     * @returns {(TimeSpan)}
     */
    Add(OtherSpan) {
        if !(OtherSpan is TimeSpan)
            throw TypeError("Expected a TimeSpan instance.", -1, OtherSpan)
        return TimeSpan(this.TotalMilliseconds + OtherSpan.TotalMilliseconds)
    }

    /**
     * Returns a new TimeSpan whose value is the difference between this instance and OtherSpan.
     * @param {(TimeSpan)} OtherSpan
     * @returns {(TimeSpan)}
     */
    Subtract(OtherSpan) {
        if !(OtherSpan is TimeSpan)
            throw TypeError("Expected a TimeSpan instance.", -1, OtherSpan)
        return TimeSpan(this.TotalMilliseconds - OtherSpan.TotalMilliseconds)
    }

    /**
     * Returns a new TimeSpan whose value is multiplied by the specified factor.
     * @param {(Number)} Factor
     * @returns {(TimeSpan)}
     */
    Multiply(Factor) {
        if !IsNumber(Factor)
            throw TypeError("Expected a Number for 'Factor'", -1, Factor)
        return TimeSpan(this.TotalMilliseconds * Factor)
    }

    /**
     * Returns a new TimeSpan whose value is the negated value of this instance.
     * @returns {(TimeSpan)}
     */
    Negate() => TimeSpan(-this.TotalMilliseconds)

    /**
     * Returns a new TimeSpan whose value is the absolute value of this instance.
     * @returns {(TimeSpan)}
     */
    Duration() => TimeSpan(Abs(this.TotalMilliseconds))

    /**
     * Converts the current TimeSpan to a string.
     * Defaults to "{:d}d {:02d}:{:02d}:{:02d}.{:03d}" when FormatStr is omitted.
     * Supports custom format tokens: d, hh/h, mm/MM/m/M, ss/s, fff/ff/f, and 'literal' text.
     * @param {(String)} FormatStr
     * Optional format specifier (e.g., "hh:MM:ss.fff" or "d'd' hh:mm:ss").
     * @returns {(String)}
     */
    ToString(FormatStr := "") {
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
            if RegExMatch(FormatStr, "G)'([^']*)'|d+|h+|m+|s+|f+", &tok, pos) {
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
}
