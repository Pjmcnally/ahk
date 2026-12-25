;@region Directives
#Requires AutoHotkey v2.0
;@endregion Directives

;@region Class Audio
/**
 * Inspects audio output from processes through Windows Core Audio.
 */
class Audio {
    /**
     * Returns whether any process with the given executable name is producing audio.
     * @param {String} processName Executable name, such as "Pandora.exe".
     * @returns {Boolean} True when an associated audio session has a nonzero peak.
     */
    static IsProcessAudible(processName) {
        processIds := this._ProcessIds(processName)
        if !processIds.Count
            return false

        ; Enumerate render endpoints and inspect the meter of each matching session.
        deviceEnumerator := ComObject("{BCDE0395-E52F-467C-8E3D-C4579291692E}",
            "{A95664D2-9614-4F35-A746-DE8DB63617E6}")
        ComCall(3, deviceEnumerator, "Int", 0, "UInt", 1, "Ptr*", &deviceCollectionPtr := 0)
        devices := ComValue(13, deviceCollectionPtr)
        ComCall(3, devices, "UInt*", &deviceCount := 0)
        managerId := Buffer(16)
        DllCall("ole32\CLSIDFromString", "WStr", "{77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F}",
            "Ptr", managerId, "HRESULT")

        Loop deviceCount {
            ComCall(4, devices, "UInt", A_Index - 1, "Ptr*", &devicePtr := 0)
            device := ComValue(13, devicePtr)
            ComCall(3, device, "Ptr", managerId, "UInt", 23, "Ptr", 0, "Ptr*", &managerPtr := 0)
            manager := ComValue(13, managerPtr)
            ComCall(5, manager, "Ptr*", &sessionsPtr := 0)
            sessions := ComValue(13, sessionsPtr)
            ComCall(3, sessions, "Int*", &sessionCount := 0)

            Loop sessionCount {
                ComCall(4, sessions, "Int", A_Index - 1, "Ptr*", &sessionPtr := 0)
                session := ComValue(13, sessionPtr)
                control := ComObjQuery(session, "{BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D}")
                ComCall(14, control, "UInt*", &processId := 0)
                if !processIds.Has(processId)
                    continue
                ComCall(3, control, "Int*", &state := 0)
                if (state != 1)
                    continue
                meter := ComObjQuery(session, "{C02216F6-8C67-4B5B-9D00-D008E73E0064}")
                ComCall(3, meter, "Float*", &peak := 0.0)
                if (peak > 0)
                    return true
            }
        }
        return false
    }

    /**
     * Finds all processes with the given executable name.
     * @param {String} processName Executable name.
     * @returns {Map} Process IDs keyed by ID.
     */
    static _ProcessIds(processName) {
        processIds := Map()
        snapshot := DllCall("kernel32\CreateToolhelp32Snapshot", "UInt", 2, "UInt", 0, "Ptr")
        if (snapshot = -1)
            throw OSError(A_LastError)

        try {
            ; PROCESSENTRY32W has different size and name offsets on 32-bit and 64-bit.
            entry := Buffer(A_PtrSize = 8 ? 568 : 556, 0)
            NumPut("UInt", entry.Size, entry)
            if !DllCall("kernel32\Process32FirstW", "Ptr", snapshot, "Ptr", entry)
                throw OSError(A_LastError)
            loop {
                name := StrGet(entry.Ptr + (A_PtrSize = 8 ? 44 : 36), "UTF-16")
                if (StrLower(name) = StrLower(processName))
                    processIds[NumGet(entry, 8, "UInt")] := true
                if !DllCall("kernel32\Process32NextW", "Ptr", snapshot, "Ptr", entry) {
                    if (A_LastError != 18)
                        throw OSError(A_LastError)
                    break
                }
            }
        } finally {
            DllCall("kernel32\CloseHandle", "Ptr", snapshot)
        }
        return processIds
    }
}
;@endregion Class Audio
