param(
    [Parameter(Mandatory)][string] $ArtifactsDir,
    [Parameter(Mandatory)][string] $Tag,
    [Parameter(Mandatory)][string] $OutputDir
)
$ErrorActionPreference = 'Stop'
if ($Tag -cnotmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') { throw 'Invalid stable version tag.' }
if (Test-Path -LiteralPath $OutputDir) { throw 'Output directory already exists.' }
New-Item -ItemType Directory -Path $OutputDir | Out-Null
$entries = @(@('win-x64', 'zip'), @('linux-x64', 'tar.gz'), @('osx-arm64', 'tar.gz'))
$allFiles = @(Get-ChildItem -LiteralPath $ArtifactsDir -File -Recurse)
if ($allFiles.Count -ne 6) { throw 'Expected exactly three archives and three checksum files.' }
$checksums = foreach ($entry in $entries) {
    $name = "mycli-$Tag-$($entry[0]).$($entry[1])"
    $dir = Join-Path $ArtifactsDir "release-$($entry[0])"
    $archive = Join-Path $dir $name
    $sidecar = "$archive.sha256"
    if (-not (Test-Path -LiteralPath $archive -PathType Leaf) -or -not (Test-Path -LiteralPath $sidecar -PathType Leaf)) { throw "Missing $name or checksum." }
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash.ToLowerInvariant()
    $expected = "$hash  $name"
    if ((Get-Content -Raw -LiteralPath $sidecar).TrimEnd() -cne $expected) { throw "Checksum mismatch: $name" }
    $destination = Join-Path $OutputDir $name
    Copy-Item -LiteralPath $archive -Destination $destination
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $destination).Hash.ToLowerInvariant() -cne $hash) { throw "Copied archive checksum mismatch: $name" }
    $expected
}
[IO.File]::WriteAllText((Join-Path (Resolve-Path $OutputDir).Path 'SHA256SUMS'), (($checksums -join "`n") + "`n"), [Text.UTF8Encoding]::new($false))
Write-Host 'All release archives verified.'
