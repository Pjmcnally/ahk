<#
.SYNOPSIS
    Writes selected Idle Wizard save fields to a file as "name=value" lines.
.DESCRIPTION
    The save is Base64-encoded, Gzip-compressed JSON. Large numbers stored as
    Mantissa/Exponent pairs are reduced to their exponent. Arrays are comma separated.
.PARAMETER Fields
    Comma separated top-level field names.
#>
param(
    [Parameter(Mandatory)] [string] $Path,
    [Parameter(Mandatory)] [string] $Fields,
    [Parameter(Mandatory)] [string] $OutFile
)

$ErrorActionPreference = 'Stop'

function Read-Save {
    # Share everything so the game can still write or replace the save while it is open
    $file = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite, Delete')
    try { $encoded = (New-Object IO.StreamReader($file)).ReadToEnd() }
    finally { $file.Dispose() }

    $compressed = New-Object IO.MemoryStream(, [Convert]::FromBase64String($encoded))
    $gzip = New-Object IO.Compression.GZipStream($compressed, [IO.Compression.CompressionMode]::Decompress)
    try { (New-Object IO.StreamReader($gzip)).ReadToEnd() | ConvertFrom-Json }
    finally { $gzip.Dispose() }
}

# The game may be partway through writing, so retry before giving up
for ($attempt = 1; ; $attempt++) {
    try { $save = Read-Save; break }
    catch {
        if ($attempt -ge 5) { throw }
        Start-Sleep -Milliseconds 200
    }
}

$lines = foreach ($name in $Fields -split ',') {
    if (-not $save.PSObject.Properties[$name]) { throw "Save field not found: $name" }
    $value = $save.$name
    if ($value.PSObject.Properties['Exponent']) { $value = $value.Exponent }
    "$name=$(@($value) -join ',')"
}
[IO.File]::WriteAllLines($OutFile, [string[]] @($lines))
