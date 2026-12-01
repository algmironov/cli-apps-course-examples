param([Parameter(Mandatory)][string] $Executable)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$exe = (Resolve-Path -LiteralPath $Executable).Path
$err = [IO.Path]::GetTempFileName()
try {
    $output = & $exe --help 2> $err
    if ($LASTEXITCODE -ne 0 -or ($output -join "`n") -notmatch '\bscan\b') { throw 'Help smoke test failed.' }
    $output = & $exe echo --text 'hello world' 2> $err
    if ($LASTEXITCODE -ne 0 -or ($output -join "`n").Trim() -cne 'hello world') { throw 'Echo smoke test failed.' }
    $output = & $exe fail 2> $err
    if ($LASTEXITCODE -ne 2 -or -not (Get-Content -Raw -LiteralPath $err).Contains('Requested failure.')) { throw 'Fail smoke test failed.' }
    Write-Host 'Published executable smoke tests passed.'
}
finally { Remove-Item -LiteralPath $err -ErrorAction SilentlyContinue }

exit 0
