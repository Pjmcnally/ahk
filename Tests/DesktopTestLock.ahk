/*
Purpose:
    Serializes tests that use the shared desktop or Windows clipboard.
*/

;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Class DesktopTestLock
class DesktopTestLock {
    __New() {
        this.Handle := DllCall("CreateMutexW", "Ptr", 0, "Int", false,
            "Str", "Local\AhkRepositoryTestsDesktop", "Ptr")
        if !this.Handle
            throw OSError(A_LastError)

        result := DllCall("WaitForSingleObject", "Ptr", this.Handle, "UInt", 60000, "UInt")
        if (result != 0 && result != 0x80) {
            errorCode := A_LastError
            DllCall("CloseHandle", "Ptr", this.Handle)
            if (result = 0xFFFFFFFF)
                throw OSError(errorCode)
            throw Error("Timed out waiting for the desktop test lock.")
        }
    }

    Release() {
        if !DllCall("ReleaseMutex", "Ptr", this.Handle)
            throw OSError(A_LastError)
        if !DllCall("CloseHandle", "Ptr", this.Handle)
            throw OSError(A_LastError)
    }
}
;@endregion Class DesktopTestLock
