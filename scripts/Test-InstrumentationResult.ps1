$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'Assert-InstrumentationResult.ps1'
$log = [IO.Path]::GetTempFileName()

function Successful-Log([int]$count) {
    $lines = @()
    for ($i = 1; $i -le $count; $i++) {
        $lines += "INSTRUMENTATION_STATUS: numtests=$count", 'INSTRUMENTATION_STATUS_CODE: 1',
            "INSTRUMENTATION_STATUS: numtests=$count", 'INSTRUMENTATION_STATUS_CODE: 0'
    }
    $noun = if ($count -eq 1) { 'test' } else { 'tests' }
    return ($lines + "OK ($count $noun)" + 'INSTRUMENTATION_CODE: -1') -join "`n"
}

function Assert-Result([string]$text, [bool]$accepted) {
    [IO.File]::WriteAllText($log, $text)
    try {
        & $script -LogPath $log | Out-Null
    } catch {
        if ($accepted) { throw }
        return
    }
    if (!$accepted) { throw 'Expected malformed or failing instrumentation to be rejected.' }
}

try {
    foreach ($count in @(1, 26, 30, 31)) { Assert-Result (Successful-Log $count) $true }
    $valid = Successful-Log 30
    Assert-Result ($valid.Replace("`n", "`r`n")) $true
    Assert-Result '' $false
    Assert-Result "INSTRUMENTATION_STATUS: numtests=0`nOK (0 tests)`nINSTRUMENTATION_CODE: -1" $false
    Assert-Result ($valid.Replace('OK (30 tests)', 'OK (26 tests)')) $false
    Assert-Result ($valid.Replace('INSTRUMENTATION_CODE: -1', '')) $false
    Assert-Result ($valid.Replace('INSTRUMENTATION_STATUS_CODE: 0', '')) $false
    Assert-Result ($valid.Replace('INSTRUMENTATION_STATUS_CODE: 1', '')) $false
    Assert-Result ($valid.Replace('OK (30 tests)', '')) $false
    Assert-Result ($valid + "`nOK (30 tests)") $false
    Assert-Result ($valid + "`nINSTRUMENTATION_STATUS: numtests=31") $false
    Assert-Result ($valid + "`nINSTRUMENTATION_STATUS_CODE: -2`nFAILURES!!!") $false
    Assert-Result ($valid + "`nINSTRUMENTATION_STATUS_CODE: -3") $false
    Assert-Result ($valid + "`nINSTRUMENTATION_RESULT: shortMsg=Process crashed") $false
    Assert-Result ($valid + "`nINSTRUMENTATION_ABORTED") $false
    Write-Output 'Instrumentation result checks passed.'
} finally {
    Remove-Item -LiteralPath $log
}
