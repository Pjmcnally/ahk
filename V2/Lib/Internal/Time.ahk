/**
 * Represents a time interval (duration) with utilities for unit conversion,
 * arithmetic, and string formatting.
 */
class TimeSpan {
    /**
     * Initializes a new instance of the TimeSpan class.
     * @param {(Number)} ms
     * The duration in milliseconds. Defaults to 0.
     */
    __New(ms := 0) {
        /**
         * Gets or sets the value of the current TimeSpan expressed in whole and fractional milliseconds.
         * @type {Number}
         */
        this.TotalMilliseconds := ms
    }

    /**
     * Returns a TimeSpan that represents a specified number of seconds.
     * @param {(Number)} Sec
     * The number of seconds.
     * @returns {TimeSpan}
     */
    static FromSeconds(Sec) => TimeSpan(Sec * 1000)

    /**
     * Returns a TimeSpan that represents a specified number of minutes.
     * @param {(Number)} Min
     * The number of minutes.
     * @returns {TimeSpan}
     */
    static FromMinutes(Min) => TimeSpan(Min * 60000)

    /**
     * Returns a TimeSpan that represents a specified number of hours.
     * @param {(Number)} Hr
     * The number of hours.
     * @returns {TimeSpan}
     */
    static FromHours(Hr) => TimeSpan(Hr * 3600000)

    /**
     * Returns a TimeSpan that represents a specified number of days.
     * @param {(Number)} Days
     * The number of days.
     * @returns {(TimeSpan)}
     */
    static FromDays(Days) => TimeSpan(Days * 86400000)

    /**
     * Calculates the duration between two YYYYMMDDHH24MISS timestamps (date2 - date1).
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
     * Compares the current TimeSpan with another TimeSpan.
     * @param {(TimeSpan)} Other
     * The TimeSpan to compare with.
     * @returns {(Number)}
     * -1 if this < Other, 0 if equal, 1 if this > Other
     */
    CompareTo(Other) {
        if !(Other is TimeSpan)
            throw TypeError("Expected a TimeSpan instance.", -1)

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
     * Gets the days component of the time interval represented by the current TimeSpan.
     * @type {(Integer)}
     */
    Days => Integer(this.TotalMilliseconds // 86400000)

    /**
     * Gets the hours component (0–23) of the time interval represented by the current TimeSpan.
     * @type {(Integer)}
     */
    Hours => Mod(Integer(this.TotalMilliseconds // 3600000), 24)

    /**
     * Gets the minutes component (0–59) of the time interval represented by the current TimeSpan.
     * @type {(Integer)}
     */
    Minutes => Mod(Integer(this.TotalMilliseconds // 60000), 60)

    /**
     * Gets the seconds component (0–59) of the time interval represented by the current TimeSpan.
     * @type {(Integer)}
     */
    Seconds => Mod(Integer(this.TotalMilliseconds // 1000), 60)

    /**
     * Gets the milliseconds component (0–999) of the time interval represented by the current TimeSpan.
     * @type {(Integer)}
     */
    Milliseconds => Mod(Integer(this.TotalMilliseconds), 1000)

    /**
     * Returns a new TimeSpan object whose value is the sum of the specified TimeSpan and this instance.
     * @param {(TimeSpan)} OtherSpan
     * The time interval to add.
     * @returns {(TimeSpan)}
     */
    Add(OtherSpan) => TimeSpan(this.TotalMilliseconds + OtherSpan.TotalMilliseconds)

    /**
     * Returns a new TimeSpan object whose value is the difference between this instance and the specified TimeSpan.
     * @param {(TimeSpan)} OtherSpan
     * The time interval to subtract.
     * @returns {(TimeSpan)}
     */
    Subtract(OtherSpan) => TimeSpan(this.TotalMilliseconds - OtherSpan.TotalMilliseconds)

    /**
     * Converts the value of the current TimeSpan object to its equivalent string representation.
     * The format will vary depending on the components of the TimeSpan (days, hours, minutes, seconds, milliseconds).
     * If it has days & also milliseconds, the format will be `Xd HH:MM:SS.mmm`.
     * If it has days but no milliseconds, the format will be `Xd HH:MM:SS`.
     * If it has milliseconds but no days, the format will be `HH:MM:SS.mmm`.

     * Otherwise, the format will be `HH:MM:SS`.
     * @returns {(String)}
     */
    ToString() { ; Returns the string representation of the TimeSpan object
        if (this.Days > 0 and this.Milliseconds > 0)
            return Format("{:d}d {:02d}:{:02d}:{:02d}.{:03d}", this.Days, this.Hours, this.Minutes, this.Seconds, this.Milliseconds)
        else if (this.Days > 0)
            return Format("{:d}d {:02d}:{:02d}:{:02d}", this.Days, this.Hours, this.Minutes, this.Seconds)
        else if (this.Milliseconds > 0)
            return Format("{:02d}:{:02d}:{:02d}.{:03d}", this.Hours, this.Minutes, this.Seconds, this.Milliseconds)
        else
            return Format("{:02d}:{:02d}:{:02d}", this.Hours, this.Minutes, this.Seconds)
    }
}

/**
 * Sleeps for the specified duration represented by a TimeSpan object.
 * @param {(TimeSpan)} Duration
 * The duration to sleep.
 */
SleepTimeSpan(Duration) {
    Sleep(Duration.TotalMilliseconds)
}
