param(
    [Parameter(Mandatory)][string] $PublishDir,
    [Parameter(Mandatory)][string] $OutputDir,
    [Parameter(Mandatory)][ValidateSet('win-x64', 'linux-x64', 'osx-arm64')][string] $Rid,
    [Parameter(Mandatory)][string] $Tag
)
$ErrorActionPreference = 'Stop'
if ($Tag -cnotmatch '^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$') { throw 'Invalid stable version tag.' }
$source = (Resolve-Path -LiteralPath $PublishDir).Path
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$dest = (Resolve-Path -LiteralPath $OutputDir).Path
$name = "mycli-$Tag-$Rid"
$archive = if ($Rid -eq 'win-x64') { Join-Path $dest "$name.zip" } else { Join-Path $dest "$name.tar.gz" }
if (Test-Path -LiteralPath $archive) { throw "Archive already exists: $archive" }
if ($Rid -eq 'win-x64') {
    Compress-Archive -Path (Join-Path $source '*') -DestinationPath $archive
} else {
    & tar -czf $archive -C $source .
    if ($LASTEXITCODE -ne 0) { throw 'tar failed.' }
}
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash.ToLowerInvariant()
[IO.File]::WriteAllText("$archive.sha256", "$hash  $([IO.Path]::GetFileName($archive))`n", [Text.UTF8Encoding]::new($false))
Write-Host "Created $archive"
