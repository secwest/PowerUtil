$InputFile  = "sourcepath"
$ChunkSize  = 50GB
$BufferSize = 256MB
$Buffer     = New-Object byte[] $BufferSize

$BaseName = [System.IO.Path]::GetFileName($InputFile)
$DirName  = (Get-Location).Path

$reader = [System.IO.File]::Open(
    $InputFile,
    [System.IO.FileMode]::Open,
    [System.IO.FileAccess]::Read,
    [System.IO.FileShare]::Read
)

$TotalSize = $reader.Length
$Processed = 0L
$part = 0
$bytesWritten = 0
$writer = $null
$sw = [System.Diagnostics.Stopwatch]::StartNew()

try {
    while (($read = $reader.Read($Buffer, 0, $Buffer.Length)) -gt 0) {
        if (-not $writer -or $bytesWritten -ge $ChunkSize) {
            if ($writer) { $writer.Dispose() }
            $OutFile = Join-Path $DirName ("{0}.part{1:D4}" -f $BaseName, $part)
            $writer = [System.IO.File]::Open(
                $OutFile,
                [System.IO.FileMode]::Create,
                [System.IO.FileAccess]::Write,
                [System.IO.FileShare]::None
            )
            $part++
            $bytesWritten = 0
        }

        $writer.Write($Buffer, 0, $read)
        $bytesWritten += $read
        $Processed += $read

        # Progress bar
        $percent = [math]::Round(($Processed / $TotalSize) * 100, 2)
        $elapsed = $sw.Elapsed.TotalSeconds
        $rate = if ($elapsed -gt 0) { $Processed / $elapsed } else { 0 }
        $remaining = if ($rate -gt 0) { ($TotalSize - $Processed) / $rate } else { 0 }
        Write-Progress -Activity "Splitting $BaseName" `
            -Status "$percent% complete, ETA $([TimeSpan]::FromSeconds($remaining))" `
            -PercentComplete $percent
    }
}
finally {
    if ($writer) { $writer.Dispose() }
    $reader.Dispose()
    $sw.Stop()
}
