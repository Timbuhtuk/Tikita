$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$serverDir = Join-Path $repoRoot 'server'
$jarSource = Join-Path $serverDir 'build\libs\tikita-server-1.0.0-supabase-demo.jar'
if (-not (Test-Path -LiteralPath $jarSource))
{
    $jarSource = Join-Path $serverDir 'build\libs\tikita-server-1.0.0.jar'
}
if (-not (Test-Path -LiteralPath $jarSource)) { throw 'Build the Java server JAR first.' }

$javaExe = Join-Path $serverDir '.build-tools\jdk-17.0.21+9\bin\java.exe'
if (-not (Test-Path -LiteralPath $javaExe))
{
    $javaExe = (Get-Command java -ErrorAction Stop).Source
}

$running = Get-NetTCPConnection -LocalPort 8081 -State Listen -ErrorAction SilentlyContinue
if ($running) { throw 'Port 8081 is already in use.' }

$securePassword = Read-Host 'Supabase Tikita database password' -AsSecureString
$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try
{
    $env:SUPABASE_DB_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
    $env:SUPABASE_DB_URL = 'jdbc:postgresql://aws-0-eu-west-1.pooler.supabase.com:5432/postgres?sslmode=require'
    $env:SUPABASE_DB_USER = 'postgres.kwmpiwtjormbwsdwvgyw'
    $env:SPRING_PROFILES_ACTIVE = 'supabase'
    $env:TIKITA_DEMO_MODE = 'true'
    $env:TIKITA_SCHEMA = 'tikita_demo'
    $env:TIKITA_CORS_ORIGIN = 'https://timbuhtuk.github.io'
    $env:TIKITA_SERVER_ADDRESS = '127.0.0.1'
    $env:PORT = '8081'

    $jarCopy = Join-Path $serverDir 'build\supabase-demo-live.jar'
    Copy-Item -LiteralPath $jarSource -Destination $jarCopy -Force
    $process = Start-Process -FilePath $javaExe -ArgumentList '-jar','build/supabase-demo-live.jar' -WorkingDirectory $serverDir -WindowStyle Hidden -RedirectStandardOutput (Join-Path $serverDir 'build\supabase-demo.out.log') -RedirectStandardError (Join-Path $serverDir 'build\supabase-demo.err.log') -PassThru
    Set-Content -LiteralPath (Join-Path $serverDir 'build\supabase-demo.pid') -Value $process.Id
    Write-Host "Supabase demo server started on port 8081 (PID $($process.Id))."
    Write-Host "Check: http://127.0.0.1:8081/api/v1/health"
}
finally
{
    Remove-Item Env:SUPABASE_DB_PASSWORD -ErrorAction SilentlyContinue
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
}
