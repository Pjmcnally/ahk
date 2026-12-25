/*
Purpose:
    Checks DateTime parsing, formatting, arithmetic, comparisons, leap-year rules,
    date ranges, and local/UTC clock properties.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Time.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region Tests
class DateTimeTest {
    RunChecks() {
        date := DateTime.Parse("2024-02-29 12:34:56.123")
        TestAssert.That(date.Timestamp = "20240229123456", "Timestamp must use AutoHotkey format")
        TestAssert.That(date.Year = 2024 && date.Month = 2 && date.Day = 29, "Date components must match")
        TestAssert.That(date.Hour = 12 && date.Minute = 34 && date.Second = 56 && date.Millisecond = 123, "Time components must match")
        TestAssert.That(date.DayOfWeek = 5 && date.DayOfYear = 60, "Calendar properties must match")
        TestAssert.That(date.Date.ToString() = "2024-02-29 00:00:00.000", "Date must be midnight")
        TestAssert.That(date.TimeOfDay.TotalMilliseconds = 45296123, "TimeOfDay must preserve milliseconds")
        TestAssert.That(DateTime("20240229").ToString() = "2024-02-29 00:00:00.000", "Compact dates must parse")
        TestAssert.That(DateTime("20240229123456.01").Millisecond = 10, "Fractional seconds must be scaled")
        TestAssert.That(DateTime("2024-02-29T12:34:56.1").Millisecond = 100, "ISO timestamps must parse")
        TestAssert.That(date.ToString("yyyy/MM/dd HH:mm:ss.fff") = "2024/02/29 12:34:56.123", "Custom formatting must include milliseconds")
        TestAssert.That(date.ToString("yyyy-MM-dd 'fff' HH:mm:ss.f") = "2024-02-29 fff 12:34:56.1", "Quoted milliseconds must remain literal")
        TestAssert.That(date.ToString("ff") = "12", "Fraction formatting must preserve leading digits")
        TestAssert.That(date.ToString("'before'fff'after'") = "before123after", "Fraction formatting must work beside quoted literals")
        TestAssert.That(date.ToString("'it''s 'fff") = "it's 123", "FormatTime quote escaping must be preserved")
        TestAssert.That(date.ToString("yyyy-MM-dd'T'HH:mm:ss.fff") = "2024-02-29T12:34:56.123", "ISO-style formatting must preserve quoted separators")
        TestAssert.That(date.ToString("'" Chr(0xE000) "'fff") = Chr(0xE000) "123", "Format placeholders must not alter user literals")
        TestAssert.That(DateTime.TryParse(date.ToString(), &parsed) && parsed.IsEqual(date), "Default formatting must round-trip")
        TestAssert.That(!DateTime.TryParse("2023-02-29", &parsed) && parsed = "", "TryParse must reject invalid dates")
        TestAssert.That(!DateTime.TryParse(42, &parsed) && parsed = "", "TryParse must reject invalid types")
        TestAssert.Throws(() => DateTime(""), ValueError)
        TestAssert.Throws(() => DateTime("2024-01-01T00:00:00Z"), ValueError)
        TestAssert.Throws(() => DateTime("1600-12-31"), ValueError)
        TestAssert.Throws(() => DateTime("2024-01-01 24:00:00"), ValueError)
        TestAssert.Throws(() => DateTime("2024-04-31"), ValueError)
        TestAssert.Throws(() => DateTime("2024-01-01 00:00:00.1234"), ValueError)
        TestAssert.Throws(() => DateTime.FromParts(2023, 2, 29), ValueError)
        TestAssert.Throws(() => DateTime.FromParts(2024, 1, 1, 0, 0, 0, 1000), ValueError)
        TestAssert.Throws(() => date.ToString("ffff"), ValueError)
        TestAssert.Throws(() => date.ToString("'missing"), ValueError)

        TestAssert.That(date.AddMilliseconds(877).ToString() = "2024-02-29 12:34:57.000", "Addition must carry milliseconds")
        TestAssert.That(date.AddMilliseconds(-124).ToString() = "2024-02-29 12:34:55.999", "Subtraction must borrow milliseconds")
        TestAssert.That(date.Add(TimeSpan.FromMilliseconds(1500)).Subtract(date).TotalMilliseconds = 1500, "Date differences must preserve milliseconds")
        TestAssert.That(date.Subtract(date.AddMilliseconds(1)).TotalMilliseconds = -1, "Negative differences must preserve milliseconds")
        TestAssert.That(date.Subtract(TimeSpan.FromMilliseconds(124)).ToString() = "2024-02-29 12:34:55.999", "Subtract must accept a TimeSpan")
        TestAssert.That(date.AddSeconds(0.001).Subtract(date).TotalMilliseconds = 1, "Fractional seconds must retain milliseconds")
        TestAssert.That(date.AddMinutes(1).Subtract(date).TotalMilliseconds = 60000, "Minute addition must use TimeSpan units")
        TestAssert.That(date.AddHours(1).Subtract(date).TotalMilliseconds = 3600000, "Hour addition must use TimeSpan units")
        TestAssert.That(date.AddDays(1).ToString() = "2024-03-01 12:34:56.123", "Days must cross leap day")
        TestAssert.That(DateTime("2024-01-31").AddMonths(1).ToString() = "2024-02-29 00:00:00.000", "Month addition must clamp")
        TestAssert.That(DateTime("2024-03-31").AddMonths(-1).Day = 29, "Negative month addition must clamp")
        TestAssert.That(date.AddYears(1).ToString() = "2025-02-28 12:34:56.123", "Year addition must clamp leap day")
        TestAssert.That(date.IsLessThan(date.AddMilliseconds(1)) && date.IsGreaterThan(date.AddMilliseconds(-1)), "Comparison must include milliseconds")
        TestAssert.That(date.IsLessThanOrEqual(date) && date.IsGreaterThanOrEqual(date), "Comparison must include equality")
        TestAssert.That(DateTime.IsLeapYear(2000) && !DateTime.IsLeapYear(1900), "Leap years must follow Gregorian rules")
        TestAssert.That(DateTime.DaysInMonth(2024, 2) = 29 && DateTime.DaysInMonth(2023, 2) = 28, "Month lengths must follow leap years")
        TestAssert.Throws(() => DateTime("1601-01-01").AddMilliseconds(-1), ValueError)
        TestAssert.Throws(() => DateTime("9999-12-31 23:59:59.999").AddMilliseconds(1), ValueError)
        TestAssert.Throws(() => DateTime("1601-01-01").AddMonths(-1), ValueError)
        TestAssert.Throws(() => DateTime("9999-12-31").AddYears(1), ValueError)
        TestAssert.Throws(() => date.Add(1), TypeError)
        TestAssert.Throws(() => date.CompareTo("20240229"), TypeError)
        earliest := DateTime("1601-01-01")
        latest := DateTime("9999-12-31 23:59:59.999")
        TestAssert.That(earliest.Add(latest.Subtract(earliest)).IsEqual(latest), "Arithmetic must support the full date range")
        TestAssert.That(latest.Add(earliest.Subtract(latest)).IsEqual(earliest), "Negative arithmetic must support the full date range")

        now := DateTime.Now
        utc := DateTime.UtcNow
        TestAssert.That(Abs(DateDiff(now.Timestamp, A_Now, "Seconds")) <= 2, "Now must use the local clock")
        TestAssert.That(Abs(DateDiff(utc.Timestamp, A_NowUTC, "Seconds")) <= 2, "UtcNow must use the UTC clock")
        TestAssert.That(DateTime().Subtract(now).TotalMilliseconds >= -2000, "Default constructor must use the local clock")
        TestAssert.That(DateTime.Today.TimeOfDay.TotalMilliseconds = 0, "Today must be at midnight")
    }
}
;@endregion Tests
