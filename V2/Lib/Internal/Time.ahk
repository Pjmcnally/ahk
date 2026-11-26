/**
 * Represents a time interval (duration) with utilities for unit conversion,
 * arithmetic, and string formatting.
 */
class TimeSpan {
    /**
     * Initializes a new instance of the TimeSpan class.
     * @param {Number} ms The duration in milliseconds. Defaults to 0.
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
     * @param {Number} sec A number of seconds.
     * @returns {TimeSpan}
     */
    static FromSeconds(sec) => TimeSpan(sec * 1000)

    /**
     * Returns a TimeSpan that represents a specified number of minutes.
     * @param {Number} min A number of minutes.
     * @returns {TimeSpan}
     */
    static FromMinutes(min) => TimeSpan(min * 60000)

    /**
     * Returns a TimeSpan that represents a specified number of hours.
     * @param {Number} hr A number of hours.
     * @returns {TimeSpan}
     */
    static FromHours(hr) => TimeSpan(hr * 3600000)

    /**
     * Returns a TimeSpan that represents a specified number of days.
     * @param {Number} days A number of days.
     * @returns {TimeSpan}
     */
    static FromDays(days) => TimeSpan(days * 86400000)

    /**
     * Calculates the duration between two YYYYMMDDHH24MISS timestamps (date2 - date1).
     * @param {String} date1 The start timestamp in YYYYMMDDHH24MISS format.
     * @param {String} date2 The end timestamp in YYYYMMDDHH24MISS format.
     * @returns {TimeSpan}
     */
    static Between(date1, date2) {
        return TimeSpan(DateDiff(date2, date1, "Seconds") * 1000)
    }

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
     * Gets the days component of the time interval represented by the current TimeSpan.
     * @type {Integer}
     */
    Days => Integer(this.TotalMilliseconds // 86400000)

    /**
     * Gets the hours component (0–23) of the time interval represented by the current TimeSpan.
     * @type {Integer}
     */
    Hours => Mod(Integer(this.TotalMilliseconds // 3600000), 24)

    /**
     * Gets the minutes component (0–59) of the time interval represented by the current TimeSpan.
     * @type {Integer}
     */
    Minutes => Mod(Integer(this.TotalMilliseconds // 60000), 60)

    /**
     * Gets the seconds component (0–59) of the time interval represented by the current TimeSpan.
     * @type {Integer}
     */
    Seconds => Mod(Integer(this.TotalMilliseconds // 1000), 60)

    /**
     * Gets the milliseconds component (0–999) of the time interval represented by the current TimeSpan.
     * @type {Integer}
     */
    Milliseconds => Mod(Integer(this.TotalMilliseconds), 1000)

    /**
     * Returns a new TimeSpan object whose value is the sum of the specified TimeSpan and this instance.
     * @param {TimeSpan} otherSpan The time interval to add.
     * @returns {TimeSpan}
     */
    Add(otherSpan) => TimeSpan(this.TotalMilliseconds + otherSpan.TotalMilliseconds)

    /**
     * Returns a new TimeSpan object whose value is the difference between this instance and the specified TimeSpan.
     * @param {TimeSpan} otherSpan The time interval to subtract.
     * @returns {TimeSpan}
     */
    Subtract(otherSpan) => TimeSpan(this.TotalMilliseconds - otherSpan.TotalMilliseconds)

    /**
     * Converts the value of the current TimeSpan object to its equivalent string representation (`0d 00:00:00.000`).
     * @returns {String}
     */
    ToString() => Format("{:d}d {:02d}:{:02d}:{:02d}.{:03d}", this.Days, this.Hours, this.Minutes, this.Seconds, this.Milliseconds)
}
