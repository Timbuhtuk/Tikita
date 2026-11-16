$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$webDir = Join-Path $repoRoot 'organizer-web'
$storybookDir = Join-Path $repoRoot 'design-system'
$outputDir = Join-Path $repoRoot '.demo-pages'
$expectedOutput = [System.IO.Path]::GetFullPath((Join-Path $repoRoot '.demo-pages'))
$storybookCli = Join-Path $storybookDir 'node_modules\storybook\bin\index.cjs'
$viteCli = Join-Path $storybookDir 'node_modules\vite\bin\vite.js'

if ([System.IO.Path]::GetFullPath($outputDir) -ne $expectedOutput -or
    -not $expectedOutput.StartsWith($repoRoot + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase))
{
    throw 'Demo output path is outside the Tikita repository.'
}

if (-not (Test-Path -LiteralPath $storybookCli) -or -not (Test-Path -LiteralPath $viteCli))
{
    throw 'Install design-system dependencies with npm ci before building the demo.'
}

Push-Location $storybookDir
try
{
    node $storybookCli build
    if ($LASTEXITCODE -ne 0) { throw 'Storybook build failed.' }
}
finally { Pop-Location }

Push-Location $webDir
try
{
    node $viteCli build
    if ($LASTEXITCODE -ne 0) { throw 'Organizer web build failed.' }
}
finally { Pop-Location }

if (Test-Path -LiteralPath $outputDir)
{
    Remove-Item -LiteralPath $outputDir -Recurse -Force
}

New-Item -ItemType Directory -Path $outputDir | Out-Null
Copy-Item -Path (Join-Path $webDir 'dist\*') -Destination $outputDir -Recurse
$storybookOutput = Join-Path $outputDir 'storybook'
New-Item -ItemType Directory -Path $storybookOutput | Out-Null
Copy-Item -Path (Join-Path $storybookDir 'storybook-static\*') -Destination $storybookOutput -Recurse
New-Item -ItemType File -Path (Join-Path $outputDir '.nojekyll') -Force | Out-Null

Write-Host "Demo Pages bundle: $outputDir"
