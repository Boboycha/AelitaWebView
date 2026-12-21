param([string]$BDS = "${env:ProgramFiles(x86)}\Embarcadero\Studio\37.0")
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    foreach ($cpu in '32','64') {
        $out = "$PSScriptRoot\bin\Win$cpu"
        New-Item -ItemType Directory -Force -Path $out | Out-Null
        & "$BDS\bin\dcc$cpu.exe" -B -Q "-LE$out" "-LN$out" "-N0$out" "-U$BDS\lib\win$cpu\release" dclAelitaWebView.dpk
        if ($LASTEXITCODE) { throw "Win$cpu package build failed" }
    }
} finally {
    Pop-Location
}
