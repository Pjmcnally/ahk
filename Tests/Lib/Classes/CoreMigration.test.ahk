/*
Purpose:
    Verifies migrated mouse, keyboard, timer, and callback behavior using fake
    implementations that avoid direct input and timing dependencies.

Usage:
    Run this test from the VS Code Testing view using the AHKUnit extension.
*/

;@region Directives
#Requires AutoHotkey v2.0
#SingleInstance Off
;@endregion Directives

;@region Includes
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Keyboard.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Mouse.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\Timers.ahk"
#Include "%A_LineFile%\..\..\..\..\Lib\Classes\TestAssert.ahk"
;@endregion Includes

;@region TestHelpers

;@ahkunit-ignore
class FakeMouse extends Mouse {
    static Events := []
    static FailSleep := false

    static _GetPosition(&X, &Y) {
        X := 10
        Y := 20
    }

    static _Move(X, Y) => this.Events.Push(Format("move:{},{}", X, Y))
    static _Click(Options) => this.Events.Push("click:" Options)
    static _Sleep(Milliseconds) {
        this.Events.Push("sleep:" Milliseconds)
        if this.FailSleep
            throw Error("Simulated sleep failure")
    }
}

;@ahkunit-ignore
class FakeKeyboard extends Keyboard {
    static Events := []

    static _Send(Keys, Literal) => this.Events.Push({
        Keys: Keys,
        Literal: Literal
    })
    static _Sleep(Wait) => this.Events.Push(Wait.TotalMilliseconds)
}

;@ahkunit-ignore
class FakeTimers extends Timers {
    static Arguments := []
    static Message := ""

    static Measure(Callback, Args*) {
        this.Arguments := Args
        return TimeSpan.FromSeconds(90061)
    }

    static _ShowElapsed(Text) => this.Message := Text
}

MeasureCallback(First, Second) {
    global measuredArguments := [
        First,
        Second
    ]
    Sleep(30)
}

FailCallback(*) {
    throw Error("Simulated callback failure")
}
;@endregion TestHelpers

;@region Tests
class CoreMigrationTest {
    RunChecks() {
        global measuredArguments
        FakeMouse.Events := []
        FakeMouse.ClickAndReturn(30, 40, 5)
        TestAssert.That(FakeMouse.Events.Length = 5 && FakeMouse.Events[1] = "move:30,40"
            && FakeMouse.Events[2] = "click:Down" && FakeMouse.Events[3] = "sleep:10"
            && FakeMouse.Events[4] = "click:Up" && FakeMouse.Events[5] = "move:10,20",
            "ClickAndReturn must click and return to the original position")
        FakeMouse.Events := []
        FakeMouse.FailSleep := true
        TestAssert.Throws(() => FakeMouse.ClickAndReturn(30, 40), Error)
        TestAssert.That(FakeMouse.Events.Length = 5 && FakeMouse.Events[4] = "click:Up"
            && FakeMouse.Events[5] = "move:10,20", "ClickAndReturn must release and restore on failure")
        FakeMouse.Events := []
        TestAssert.Throws(() => FakeMouse.ClickAndReturn("bad", 40), TypeError)
        TestAssert.That(FakeMouse.Events.Length = 0, "Invalid coordinates must fail before moving")

        FakeKeyboard.Events := []
        FakeKeyboard.SendLines([
            "a",
            "b"
        ], TimeSpan.FromMilliseconds(50), true)
        events := FakeKeyboard.Events
        TestAssert.That(events.Length = 8 && events[1].Keys = "a" && events[1].Literal
            && events[2] = 50 && events[3].Keys = "{Enter}" && !events[3].Literal && events[4] = 50
            && events[5].Keys = "b" && events[5].Literal && events[6] = 50
            && events[7].Keys = "{Enter}" && !events[7].Literal && events[8] = 50,
            "SendLines must send each line and Enter with the requested delay")
        FakeKeyboard.Events := []
        FakeKeyboard.SendLines([
            "a"
        ])
        TestAssert.That(FakeKeyboard.Events.Length = 4 && !FakeKeyboard.Events[1].Literal
            && FakeKeyboard.Events[2] = 0 && FakeKeyboard.Events[4] = 0,
            "SendLines must default to normal mode and zero delay")
        FakeKeyboard.Events := []
        FakeKeyboard.SendLines(Map("key", "value"))
        TestAssert.That(FakeKeyboard.Events[1].Keys = "value", "SendLines must send enumerable values rather than keys")
        FakeKeyboard.Events := []
        TestAssert.Throws(() => FakeKeyboard.SendLines([
            "a"
        ], TimeSpan.FromMilliseconds(-1)), ValueError)
        TestAssert.That(FakeKeyboard.Events.Length = 0, "An invalid delay must fail before sending")
        TestAssert.Throws(() => FakeKeyboard.SendWait("a", TimeSpan.Zero), ValueError)

        measuredArguments := []
        duration := Timers.Measure(MeasureCallback, "one", "two")
        TestAssert.That(measuredArguments.Length = 2 && measuredArguments[1] = "one" && measuredArguments[2] = "two"
            && duration is TimeSpan && duration.TotalMilliseconds >= 15,
            "Measure must pass arguments and return the elapsed time")
        TestAssert.Throws(() => Timers.Measure(FailCallback), Error)
        TestAssert.Throws(() => Timers.Measure("not callable"), TypeError)
        FakeTimers.TimerWrapper(MeasureCallback, "argument")
        TestAssert.That(FakeTimers.Arguments.Length = 1 && FakeTimers.Arguments[1] = "argument"
            && FakeTimers.Message = "25:01:01", "TimerWrapper must show total hours and pass its argument")
        FakeTimers.TimerWrapper(MeasureCallback)
        TestAssert.That(FakeTimers.Arguments.Length = 1 && FakeTimers.Arguments[1] = "",
            "TimerWrapper must pass the original default argument")
    }
}
;@endregion Tests
