param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$root = 'HKCU:\Software\Embarcadero\BDS\37.0'
$dest = Join-Path $env:LOCALAPPDATA 'AelitaWebView\Delphi37'
$src = (Resolve-Path "$PSScriptRoot\..\src").Path
$paths = @("$src\Core", "$src\FMX", "$src\Platforms")
$targets = @('Win32','Win64','Linux64','OSXARM64')
if (Get-Process bds -ErrorAction SilentlyContinue) { throw 'Close Delphi first.' }
$packages = @{'Win32'='Known Packages'; 'Win64'='Known Packages x64'}
foreach ($target in $targets) {
    $key = Get-Item -LiteralPath "$root\Library\$target"
    if ($key.GetValueKind('Search Path') -ne 'String') { throw "Unexpected Search Path type for $target" }
}
foreach ($arch in $packages.Keys) {
    $key = Get-Item -LiteralPath "$root\$($packages[$arch])"
    $other = $key.GetValueNames() | Where-Object {
        $_ -like '*\dclAelitaWebView.bpl' -and $_ -ne "$dest\$arch\dclAelitaWebView.bpl"
    }
    if (!$Uninstall -and $other) { throw "Another package is registered: $other" }
    if (!$Uninstall -and !(Test-Path "$PSScriptRoot\bin\$arch\dclAelitaWebView.bpl")) {
        throw "Build $arch first."
    }
}
$manifest = "$dest\paths.json"
if (Test-Path $manifest) {
    $added = Get-Content -Raw -LiteralPath $manifest | ConvertFrom-Json
    if ($added.Source -ne $src) { throw 'Use the original checkout for removal.' }
} elseif ($Uninstall) {
    throw 'Installation manifest is missing.'
} else {
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $added = @{Source=$src}
    foreach ($target in $targets) {
        $current = (Get-Item "$root\Library\$target").GetValue('Search Path') -split ';'
        $added[$target] = @($paths | Where-Object { $_ -notin $current })
    }
    $added | ConvertTo-Json | Set-Content -LiteralPath $manifest -Encoding UTF8
}
foreach ($arch in $packages.Keys) {
    $key = "$root\$($packages[$arch])"
    $file = "$dest\$arch\dclAelitaWebView.bpl"
    if ($Uninstall) {
        if ((Get-Item $key).GetValueNames() -contains $file) {
            Remove-ItemProperty -LiteralPath $key -Name $file
        }
    } else {
        New-Item -ItemType Directory -Force -Path "$dest\$arch" | Out-Null
        Copy-Item -LiteralPath "$PSScriptRoot\bin\$arch\dclAelitaWebView.bpl" -Destination $file
        Set-ItemProperty -LiteralPath $key -Name $file -Value 'Aelita WebView for FireMonkey'
        if (!(Get-Item $key).GetValue($file)) { throw "Registration failed: $arch" }
    }
    Write-Output "$arch $file"
}
foreach ($target in $targets) {
    $key = "$root\Library\$target"
    $current = @((Get-Item $key).GetValue('Search Path') -split ';')
    if ($Uninstall) {
        $current = @($current | Where-Object { $_ -notin $added.$target })
    } else {
        $current += @($paths | Where-Object { $_ -notin $current })
    }
    Set-ItemProperty -LiteralPath $key -Name 'Search Path' -Value ($current -join ';')
    if ((Get-Item $key).GetValue('Search Path') -ne ($current -join ';')) { throw "Path verification failed: $target" }
    Write-Output "$target Library Path verified"
}
