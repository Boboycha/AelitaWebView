param(
    [string]$Version = '1.0.4314.35'
)
$ErrorActionPreference = 'Stop'
$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$cache = Join-Path $projectRoot ".deps\WebView2-$Version"
$output = Join-Path $projectRoot 'examples\NativeWebViewProbe\bin\Win64\Release'
New-Item -ItemType Directory -Path $cache, $output -Force | Out-Null
$archive = Join-Path $cache 'package.zip'
$uri = "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$Version/microsoft.web.webview2.$Version.nupkg"
if (-not (Test-Path -LiteralPath $archive)) {
    Invoke-WebRequest -Uri $uri -OutFile $archive -UseBasicParsing
}
Expand-Archive -LiteralPath $archive -DestinationPath $cache -Force
$loader = Join-Path $cache 'build\native\x64\WebView2Loader.dll'
$signature = Get-AuthenticodeSignature -LiteralPath $loader
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
    throw 'WebView2Loader Microsoft signature validation failed.'
}
Copy-Item -LiteralPath $loader -Destination $output -Force
Write-Output "Verified Microsoft WebView2Loader $Version deployed to $output"
