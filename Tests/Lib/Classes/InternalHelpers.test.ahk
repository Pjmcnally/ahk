/*
Purpose:
    Exercises internal System, Image, Logger, Mouse, and Timers helpers with
    temporary files and controlled timer callbacks.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Image.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Logger.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\System.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Timers.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

Tick() {
    global tickCount
    tickCount += 1
}

FailImmediately() {
    throw Error("Expected callback failure")
}

OneShot() {
    global oneShotFinished
    Sleep(60)
    oneShotFinished := true
}

CancelOneShot() {
    Timers.ToggleFunc(OneShot, "cancel", TimeSpan.FromMilliseconds(-100), , , false)
}

StopImmediately() {
    Timers.ToggleFunc(StopImmediately, "self-stop", TimeSpan.FromMilliseconds(30), , , false)
}

SlowStart() {
    global slowRunning, slowOverlap, stoppedDuringCallback
    if slowRunning {
        slowOverlap := true
        return
    }
    slowRunning := true
    Sleep(150)
    stoppedDuringCallback := !Timers.ActiveTimers.Has("slow")
    slowRunning := false
}

BadMessage() {
    throw Error("Expected message failure")
}

CountdownCallback() {
    global countdownCallbackRan
    countdownCallbackRan := true
}

CaptureCountdown(Text) {
    global countdownText
    countdownText := Text
}

FailOnSecondCheck() {
    global checkCount
    checkCount += 1
    if checkCount > 1
        throw Error("Expected countdown failure")
    return false
}

FakeFind(This, X1, Y1, X2, Y2, ImagePath, MaxTryCount, MustFind) {
    return {
        success: true,
        x: 10,
        y: 20
    }
}

FakeClickWait(This, X, Y, ClickCount, Wait) {
    global observedMouseMode, failClick
    observedMouseMode := A_CoordModeMouse
    if failClick
        throw Error("Expected click failure")
}

CreateBitmap(Path) {
    bitmap := Buffer(70, 0)
    NumPut("UShort", 0x4D42, bitmap, 0)
    NumPut("UInt", 70, bitmap, 2)
    NumPut("UInt", 54, bitmap, 10)
    NumPut("UInt", 40, bitmap, 14)
    NumPut("Int", 2, bitmap, 18)
    NumPut("Int", 2, bitmap, 22)
    NumPut("UShort", 1, bitmap, 26)
    NumPut("UShort", 24, bitmap, 28)
    NumPut("UInt", 16, bitmap, 34)
    file := FileOpen(Path, "w")
    file.RawWrite(bitmap)
    file.Close()
}

;@region Tests
class InternalHelpersTest {
    RunChecks() {
        global tickCount, oneShotFinished, observedMouseMode, failClick, slowRunning, slowOverlap, stoppedDuringCallback, countdownCallbackRan, checkCount, countdownText
        tickCount := 0
        oneShotFinished := false
        observedMouseMode := ""
        failClick := false
        slowRunning := false
        slowOverlap := false
        stoppedDuringCallback := false
        countdownCallbackRan := false
        checkCount := 0
        testDir := A_Temp "\ahk-internal-tests-" DllCall("GetCurrentProcessId") "-" A_TickCount
        samplePath := testDir "\sample.txt"
        imagePath := testDir "\sample.bmp"
        todayPath := testDir "\" FormatTime(A_Now, "yyyy-MM-dd") ".log"
        oldPath := testDir "\2000-01-01.log"
        try {
            DirCreate(testDir)
            FileAppend("sample", samplePath)
            CreateBitmap(imagePath)

            TestAssert.That(System.GetRandomFile(testDir, "sample", "txt") = samplePath, "System must load its Array extension")
            TestAssert.That(System.GetRandomFiles(testDir, "sample", "txt", 1).Length = 1, "System sample failed")
            TestAssert.Throws(() => System.GetRandomFile(samplePath), ValueError)
            TestAssert.Throws(() => Image.Click(0, 0, 1, 1, samplePath, 24), ValueError)
            TestAssert.Throws(() => Image.Find(0, 0, 1, 1, imagePath, 0), ValueError)
            TestAssert.Throws(() => Mouse.ToggleFastClick(TimeSpan.FromMilliseconds(100), false, 0), ValueError)
            result := Image.Find(0, 0, 0, 0, imagePath)
            TestAssert.That(!result.success && result.x = "" && result.y = "", "An image miss must return empty coordinates")
            missed := false
            try Image.Find(0, 0, 0, 0, imagePath, 1, true)
            catch Error as err {
                TestAssert.That(err.Message = "Image not found after [1] attempts. " imagePath, "Image search reported the wrong attempt count")
                missed := true
            }
            TestAssert.That(missed, "MustFind must throw when the image is not found")
            missed := false
            try Image.Find(0, 0, 0, 0, imagePath, 2, true)
            catch Error as err {
                TestAssert.That(err.Message = "Image not found after [2] attempts. " imagePath, "Image search reported the wrong retry count")
                missed := true
            }
            TestAssert.That(missed, "MustFind must throw after the configured retries")

            Logger.Init(LoggerSettings(true, testDir, "yyyy-MM-dd HH:mm:ss", "INFO"))
            TestAssert.That(Logger.LogFullPath = todayPath, "Log folder must not need a trailing separator")
            Logger.WriteInfo("first")
            Logger.WriteInfo("second")
            logText := FileRead(todayPath, "UTF-8")
            StrReplace(logText, "Log started.", "", , &startupCount)
            TestAssert.That(startupCount = 1, "Ordinary writes must not restart the log")

            Logger.FileObject.Close()
            FileAppend("old log`n", oldPath)
            FileSetTime(A_Now, oldPath)
            Logger.LogFileName := "2000-01-01.log"
            Logger.LogFullPath := oldPath
            Logger.FileObject := FileOpen(oldPath, "a", "UTF-8-RAW")
            Logger.WriteInfo("after rollover")
            TestAssert.That(Logger.LogFullPath = todayPath, "Rollover must use the log date, not its modification time")
            TestAssert.That(InStr(FileRead(todayPath, "UTF-8"), "after rollover"), "Rollover must write to today's log")
            Logger.WriteError("error", Error("error detail"))
            Logger.MinimumLogLevel := "FATAL"
            Logger.WriteFatal("fatal", Error("fatal detail"))
            logText := FileRead(todayPath, "UTF-8")
            TestAssert.That(InStr(logText, "ERROR Message error detail"), "ERROR details must retain their level")
            TestAssert.That(InStr(logText, "FATAL Message fatal detail"), "FATAL details must retain their level")
            Logger.FileObject.Close()

            Timers.ToggleFunc(Tick, "first", TimeSpan.FromMilliseconds(30), , , false)
            Timers.ToggleFunc(Tick, "second", TimeSpan.FromMilliseconds(30), , , false)
            TestAssert.That(Timers.ActiveTimers["first"] != Timers.ActiveTimers["second"], "Named timers must have distinct callbacks")
            Timers.ToggleFunc(Tick, "first", TimeSpan.FromMilliseconds(30), , , false)
            before := tickCount
            Sleep(150)
            TestAssert.That(tickCount > before, "Stopping one name must not stop another timer using the same function")
            Timers.StopAll()

            failed := false
            try Timers.ToggleFunc(FailImmediately, "failure", TimeSpan.FromMilliseconds(30), , , false)
            catch Error as err {
                TestAssert.That(err.Message = "Expected callback failure", "Unexpected callback error")
                failed := true
            }
            TestAssert.That(failed && !Timers.ActiveTimers.Has("failure"), "A failed initial callback must propagate and not leave a timer running")
            Timers.ToggleFunc(StopImmediately, "self-stop", TimeSpan.FromMilliseconds(30), TimeSpan.FromMilliseconds(100), , false)
            TestAssert.That(!Timers.ActiveTimers.Has("self-stop") && !Timers.ActiveStopTimers.Has("self-stop"), "Self-stopping callback must not schedule an auto-stop")
            Timers.ToggleFunc(SlowStart, "slow", TimeSpan.FromMilliseconds(20), TimeSpan.FromMilliseconds(40), , false)
            TestAssert.That(!slowOverlap && stoppedDuringCallback && !Timers.ActiveTimers.Has("slow"), "Initial callback must not overlap and auto-stop must start immediately")
            TestAssert.Throws(() => Timers.ToggleFunc(Tick, "bad-once", TimeSpan.FromMilliseconds(-4294967296), , , false), ValueError)
            TestAssert.That(!Timers.ActiveTimers.Has("bad-once"), "An invalid one-shot interval must not leave a tracked timer")
            TestAssert.Throws(() => Timers.ToggleFunc(Tick, "bad-duration", TimeSpan.FromMilliseconds(30), TimeSpan.FromMilliseconds(4294967296), , false), ValueError)
            TestAssert.That(!Timers.ActiveTimers.Has("bad-duration") && !Timers.ActiveStopTimers.Has("bad-duration"), "An invalid duration must not leave a tracked timer")

            Timers.ToggleFunc(OneShot, "once", TimeSpan.FromMilliseconds(-30), , true, false)
            TestAssert.That(oneShotFinished, "Wait must not return before the one-shot callback finishes")
            oneShotFinished := false
            SetTimer(CancelOneShot, -30)
            Timers.ToggleFunc(OneShot, "cancel", TimeSpan.FromMilliseconds(-100), , true, false)
            Sleep(150)
            TestAssert.That(!oneShotFinished, "Cancelled one-shot callback must not run")

            failed := false
            try Timers.TooltipCountdown(TimeSpan.FromMilliseconds(50), BadMessage, TimeSpan.FromMilliseconds(100), false, CountdownCallback)
            catch Error as err {
                TestAssert.That(err.Message = "Expected message failure", "Unexpected countdown error")
                failed := true
            }
            Sleep(150)
            TestAssert.That(failed && !countdownCallbackRan, "A failed initial countdown update must stop its timer")

            failed := false
            try Timers.TooltipCountdown(TimeSpan.FromSeconds(1), "", TimeSpan.FromMilliseconds(50), true, , , , , FailOnSecondCheck)
            catch Error as err {
                TestAssert.That(err.Message = "Expected countdown failure", "Unexpected asynchronous countdown error")
                failed := true
            }
            TestAssert.That(failed && checkCount = 2, "A timer-thread countdown error must reach the waiting caller")
            Sleep(100)
            TestAssert.That(checkCount = 2, "A failed countdown must stop subsequent updates")
            failed := false
            try Timers.TooltipCountdown(TimeSpan.Zero, , , true, FailImmediately)
            catch Error as err {
                TestAssert.That(err.Message = "Expected callback failure", "Unexpected countdown callback error")
                failed := true
            }
            TestAssert.That(failed, "A countdown callback error must reach the waiting caller")

            countdownText := ""
            Timers.TooltipCountdown(
                TimeSpan.FromMilliseconds(100), "Step [{}]", TimeSpan.FromMilliseconds(30),
                true, , , , , , , , CaptureCountdown
            )
            TestAssert.That(RegExMatch(countdownText, "^Step \[0d 00:00:00\.\d{3}\]$"),
                "A countdown without a shared clock must retain its default format: " countdownText)
            clock := CountdownClock(TimeSpan.FromMilliseconds(1500))
            countdownText := ""
            Timers.TooltipCountdown(
                TimeSpan.FromMilliseconds(150), "Step [{}], total [{}]", TimeSpan.FromMilliseconds(30),
                true, , , , , , , , CaptureCountdown, clock
            )
            TestAssert.That(RegExMatch(countdownText, "^Step \[0d 00:00:00\.\d{3}\], total \[0d 00:00:01\.\d{3}\]$"),
                "A shared total must be formatted alongside the step: " countdownText)
            afterFirst := clock.TotalRemaining.TotalMilliseconds
            Sleep(150)
            beforePause := clock.TotalRemaining.TotalMilliseconds
            clock.SetPaused(true)
            pausedRemaining := clock.TotalRemaining.TotalMilliseconds
            Sleep(150)
            TestAssert.That(clock.TotalRemaining.TotalMilliseconds = pausedRemaining && beforePause < afterFirst - 100,
                "The shared total must count gaps but freeze between steps when paused")
            clock.SetPaused(false)
            Timers.TooltipCountdown(
                TimeSpan.FromMilliseconds(150), "Step [{}], total [{}]", TimeSpan.FromMilliseconds(30),
                true, , , , , , , , CaptureCountdown, clock
            )
            TestAssert.That(clock.TotalRemaining.TotalMilliseconds < pausedRemaining - 100,
                "The next countdown must continue the same total")
            expiredClock := CountdownClock(TimeSpan.Zero)
            Timers.TooltipCountdown(
                TimeSpan.FromMilliseconds(30), "Step [{}], total [{}]", TimeSpan.FromMilliseconds(30),
                true, , , , , , , , CaptureCountdown, expiredClock
            )
            TestAssert.That(InStr(countdownText, "total [0d 00:00:00.000]"),
                "The total must clamp to zero without stopping a step")

            Image.DefineProp("Find", {
                Call: FakeFind
            })
            Mouse.DefineProp("ClickWait", {
                Call: FakeClickWait
            })
            CoordMode("Pixel", "Screen")
            CoordMode("Mouse", "Client")
            Image.Click(0, 0, 1, 1, imagePath)
            TestAssert.That(observedMouseMode = "Screen" && A_CoordModeMouse = "Client", "Click must use pixel coordinates and restore mouse mode")
            failClick := true
            failed := false
            try Image.Click(0, 0, 1, 1, imagePath)
            catch Error as err {
                TestAssert.That(err.Message = "Expected click failure", "Unexpected click error")
                failed := true
            }
            TestAssert.That(failed && A_CoordModeMouse = "Client", "Click must propagate errors and restore mouse mode")

        } finally {
            Timers.StopAll()
            if FileExist(samplePath)
                FileDelete(samplePath)
            if FileExist(imagePath)
                FileDelete(imagePath)
            if FileExist(todayPath)
                FileDelete(todayPath)
            if FileExist(oldPath)
                FileDelete(oldPath)
            if DirExist(testDir)
                DirDelete(testDir)
        }
    }
}
;@endregion Tests
