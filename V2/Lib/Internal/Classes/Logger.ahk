; TODO: Polish and add validation for input parameters using Validate class
; TODO: Review this for any ideas to implement: https://www.autohotkey.com/boards/viewtopic.php?t=59127

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Class LoggerSettings
/**
 * A data object class for Logger settings. This is used to configure the Logger class when initializing it with the {@link Logger.Init} method.
 * @property {Boolean} Enabled
 * Whether logging is enabled. If false, the Logger will not write any log entries and will ignore all calls to write to the log. This can be used to disable logging without having to change the log level or other settings.
 * @property {String} FolderPath
 * The path to the folder where log files will be stored. A trailing separator is optional.
 * @property {String} DateFormat
 * The format for dates in the log. This uses the same format specifiers as the {@link https://www.autohotkey.com/docs/v2/lib/FormatTime.htm|FormatTime} function.
 * @property {String} MinimumLogLevel
 * The minimum level of messages to log. The levels are (in order of severity): "TRACE", "DEBUG", "INFO", "WARN", "ERROR", "FATAL", "OVER".
 * Any messages with a log level that has a numeric value less than the numeric value of the MinimumLogLevel will not be logged.
 */
class LoggerSettings {
    /**
     * Creates settings for the Logger.
     * @param {Boolean} Enabled Whether logging is enabled.
     * @param {String} FolderPath The folder where log files will be stored. A trailing separator is optional.
     * @param {String} DateFormat The date format to use in log entries.
     * @param {String} MinimumLogLevel The minimum severity to write: "TRACE", "DEBUG", "INFO", "WARN", "ERROR", "FATAL", or "OVER".
     * @example settings := LoggerSettings(true, A_ScriptDir . "\logs\", "yyyy-MM-dd HH:mm:ss", "INFO") ; -> LoggerSettings instance
     */
    __New(Enabled, FolderPath, DateFormat, MinimumLogLevel) {
        this.Enabled := Enabled
        this.FolderPath := FolderPath
        this.DateFormat := DateFormat
        this.MinimumLogLevel := MinimumLogLevel
    }
}
;@endregion Class LoggerSettings

;@region Class Logger
/**
 * A static class for writing to a log file.
 * This class is static and should not be instantiated. All methods and properties are static and can be accessed directly from the class.
 * This class does need to be initialized with the {@link Logger.Init} method before it can be used. This will setup the log file and folder based on the provided settings.
 * If the log file already exists, it will be appended to. If it does not exist, it will be created.
 * If the class is not initialized, calls to write to the log will be ignored and no logging will occur. Any failures will happen silently.
 * See {@link LoggerSettings} for the settings that can be used to configure the Logger.
 * @property {Boolean} IsEnabled
 * Indicates whether logging is enabled.
 * Default = False
 * @property {Map} LogLevels
 * A map of log levels to their corresponding numeric values for comparison. Higher numeric values indicate higher severity.
 * The levels are: "TRACE"=1, "DEBUG"=2, "INFO"=3, "WARN"=4, "ERROR"=5, "FATAL"=6, "OVER"=7.
 * OVER (short for "Override") is a special log level that is above all other levels and will always be logged regardless of the MinimumLogLevel setting.
 * It can be used for important messages that should always be logged but are not errors, such as startup messages or critical configuration information.
 */
class Logger {
    static IsEnabled := false
    static LogLevels := Map(
        "TRACE", 1,
        "DEBUG", 2,
        "INFO",  3,
        "WARN",  4,
        "ERROR", 5,
        "FATAL", 6,
        "OVER",  7
    )

    __Call() {
        throw Error("This class is static and cannot be called.", -1)
    }

    __New() {
        throw Error("This class is static and cannot be instantiated.", -1)
    }

    /**
     * Static method to initialize the logger with the specified settings. See {@link LoggerSettings} for the settings that can be used to configure the Logger.
     * @param {LoggerSettings} Settings The settings for the logger.
     */
    static Init(Settings) {
        static cleanupCallback := ObjBindMethod(Logger, "Cleanup")

        if (Settings and (Settings is LoggerSettings)) {
            this._ReadSettings(Settings)
            if (this.IsEnabled)
                this._CreateLogFile()
        } else {
            this.IsEnabled := false
        }

        OnExit(cleanupCallback)
    }

    /**
     * Static internal method to read the settings for the logger. See {@link LoggerSettings} for the settings that can be used to configure the Logger.
     * @param {LoggerSettings} Settings The settings for the logger.
     */
    static _ReadSettings(Settings) {
        this.IsEnabled := Settings.HasProp("Enabled") ? Settings.Enabled : false
        this.DateFormat := Settings.HasProp("DateFormat") ? Settings.DateFormat : ""
        this.LogFolderPath := Settings.HasProp("FolderPath") ? Settings.FolderPath : ""
        this.MinimumLogLevel := Settings.HasProp("MinimumLogLevel") ? Settings.MinimumLogLevel : ""
    }

    /**
     * Static internal method to create a new log file and any required directories for the provided path. If the log file already exists new data will be appended.
     */
    static _CreateLogFile() {
        ; Setup folder and file for logging
        this.LogFileName := FormatTime(A_Now, "yyyy-MM-dd") . ".log"
        this.LogFullPath := RTrim(this.LogFolderPath, "\/") . "\" . this.LogFileName
        if (!DirExist(this.LogFolderPath)) {
            DirCreate(this.LogFolderPath)
        }

        ; Create file object
        this.FileObject := FileOpen(this.LogFullPath, "a", "UTF-8-RAW")
        this._WriteLine("Log started. Minimum Log level=[" . this.MinimumLogLevel . "]. Log Location=[" . this.LogFullPath . "]", "OVER")
    }

    /**
     * Static internal method to roll over the log file when the calendar date changes.
     */
    static _RollLogFile() {
        if (this.FileObject and this.LogFileName != FormatTime(A_Now, "yyyy-MM-dd") . ".log") {
            this.FileObject.Close()
            this.FileObject := "" ; Release closed file object reference
            this._CreateLogFile()
        }
    }

    /**
     * Static internal method to add a line to the log file. This is only used internally. For public use try {@link Logger.WriteLog}.
     * @param {String} Text The text to add to the log file.
     * @param {String} Level The log level of the line to add.
     * Because this method writes directly to the log it will add lines even if the log level is below the MinimumLogLevel.
     * That is one reason why this should not be used publicly. Instead use `WriteLog`
     */
    static _WriteLine(Text, Level) {
        timeString := FormatTime(A_Now, this.DateFormat)
        logLevel := Format("{:-5}", Level)
        output := timeString . " " . logLevel . " " . Text . "`r`n"

        this.FileObject.Write(output)
        this.FileObject.Read(0) ; Flush the file buffer to ensure the log is written to disk immediately
    }

    /**
     * Writes data to the log file.
     * @param {String} Text The text to add to the log file.
     * @param {String} Level The log level to write. If it is below `MinimumLogLevel`, the message is ignored.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     */
    static WriteLog(Text, Level) {
        if (this.IsEnabled && (this.LogLevels[Level] >= this.LogLevels[this.MinimumLogLevel])) {
            this._RollLogFile()
            this._WriteLine(Text, Level)
        }
    }

    /**
     * Writes data to the log file with an log level of "TRACE".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     */
    static WriteTrace(Text) {
        this.WriteLog(Text, "TRACE")
    }

    /**
     * Writes data to the log file with an log level of "DEBUG".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     */
    static WriteDebug(Text) {
        this.WriteLog(Text, "DEBUG")
    }

    /**
     * Writes data to the log file with an log level of "INFO".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     */
    static WriteInfo(Text) {
        this.WriteLog(Text, "INFO")
    }

    /**
     * Writes data to the log file with an log level of "WARN".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     */
    static WriteWarn(Text) {
        this.WriteLog(Text, "WARN")
    }

    /**
     * Writes data to the log file with an log level of "ERROR".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     * @param {Error} [E] Optional AutoHotkey error whose details are also written when ERROR messages are enabled.
     */
    static WriteError(Text, E := "") {
        this.WriteLog(Text, "ERROR")
        if (E && this.IsEnabled && (this.LogLevels["ERROR"] >= this.LogLevels[this.MinimumLogLevel])) {
            this._WriteErrorDetail(E, "ERROR")
        }
    }

    /**
     * Writes data to the log file with an log level of "FATAL".
     * If this log level is less than the minimum log level the call will be disregarded and nothing will be written to the log.
     * If the logger is not enabled the call will be disregarded and nothing will be written to the log file.
     * @param {String} Text The text to add to the log file.
     * @param {Error} [E] Optional AutoHotkey error whose details are also written when FATAL messages are enabled.
     */
    static WriteFatal(Text, E := "") {
        this.WriteLog(Text, "FATAL")

        if (E && this.IsEnabled && (this.LogLevels["FATAL"] >= this.LogLevels[this.MinimumLogLevel])) {
            this._WriteErrorDetail(E, "FATAL")
        }
    }

    /**
     * Writes data to the log file with an log level of "OVER".
     * This log level is special and will always be written to the log as long as the logger is enabled.
     * @param {String} Text The text to add to the log file.
     */
    static WriteOver(Text) {
        this.WriteLog(Text, "OVER")
    }

    /**
     * Internal static function that writes AutoHotkey errors (with all internal parts) to the log file.
     * @param {Error} E The AutoHotkey error whose details should be written.
     * @param {String} Level The log level to use for the error details.
     */
    static _WriteErrorDetail(E, Level) {
        if (E.Message) {
            this._WriteLine("Message " . E.Message, Level)
        }
        if (E.What) {
            this._WriteLine("What " . E.What, Level)
        }
        if (E.Extra) {
            this._WriteLine("Extra " . E.Extra, Level)
        }
        if (E.File  E.Line) {
            this._WriteLine(E.File . " " . E.Line, Level)
        }
    }

    /**
     * Static method to release the file handler from the logger class. This is typically called as a Callback to the OnExit function.
     */
    static Cleanup(*) {
        try{
            this.FileObject.Close()
        } catch Error as e {
            ; If we fail to close the file, there's not much we can do about it at this point since we're already exiting. Just swallow the error to prevent any unhandled exceptions during script exit.
        }
    }
}
;@endregion Class Logger
