param([Parameter(Mandatory)][string]$LogPath)

$ErrorActionPreference = 'Stop'
$text = Get-Content -LiteralPath $LogPath -Raw
if ($text -match 'FAILURES!!!|INSTRUMENTATION_FAILED|INSTRUMENTATION_ABORTED|shortMsg=|Process crashed|(?m)^INSTRUMENTATION_STATUS_CODE: -') {
    throw 'Instrumentation reported a failure, skipped test or crash.'
}
$counts = @([regex]::Matches($text, '(?m)^INSTRUMENTATION_STATUS: numtests=([0-9]+)\r?$') |
    ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
if ($counts.Count -ne 1 -or $counts[0] -notmatch '^[1-9][0-9]*$') {
    throw 'Instrumentation must discover a consistent, nonzero test count.'
}
$expected = [int]$counts[0]
$started = [regex]::Matches($text, '(?m)^INSTRUMENTATION_STATUS_CODE: 1\r?$').Count
$passed = [regex]::Matches($text, '(?m)^INSTRUMENTATION_STATUS_CODE: 0\r?$').Count
$summaries = [regex]::Matches($text, '(?m)^OK \(([0-9]+) tests?\)\r?$')
$finished = [regex]::Matches($text, '(?m)^INSTRUMENTATION_CODE: -1\r?$').Count
if ($started -ne $expected -or $passed -ne $expected -or $summaries.Count -ne 1 -or
        [int]$summaries[0].Groups[1].Value -ne $expected -or $finished -ne 1) {
    throw "Incomplete instrumentation result: discovered $expected, started $started, passed $passed, success summaries $($summaries.Count), completion markers $finished."
}
Write-Output "Instrumentation passed all $expected discovered tests."
