<#
cloudex: captures an HTML page in headless Edge or Chrome for design review.
  & cloudex-screenshot.ps1 -Html C:\...\index.html -Out C:\...\shot.png -W 1280 -H 900
  & cloudex-screenshot.ps1 -Html C:\...\index.html -Out C:\...\shot.png -W 390 -H 844     # phone
  -Full : full desktop page (up to 6000 px tall)
At phone widths, capture the page in an iframe at the requested width because the browser window cannot shrink that far.
Requires Edge or Chrome, plus Python with Pillow.
#>
param([Parameter(Mandatory)][string]$Html, [Parameter(Mandatory)][string]$Out, [int]$W = 1280, [int]$H = 900, [switch]$Full)
$browser = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
             "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") |
           Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { 'ERROR: Edge or Chrome was not found'; exit 1 }
$url = ([Uri](Resolve-Path $Html).Path).AbsoluteUri
$prof = Join-Path ([IO.Path]::GetTempPath()) "cloudex-shot-$(Get-Random)"
$wrap = $null
if ($W -lt 600) {
    $wrap = Join-Path ([IO.Path]::GetTempPath()) "cloudex-wrap-$(Get-Random).html"
    "<html><body style='margin:0;background:#888'><iframe src='$url' style='border:0;width:${W}px;height:${H}px;display:block'></iframe></body></html>" |
        Set-Content -Encoding UTF8 $wrap
    $target = ([Uri]$wrap).AbsoluteUri; $winW = 800; $winH = $H
} else {
    $target = $url; $winW = $W; $winH = if ($Full) { 6000 } else { $H }
}
$tmp = "$Out.tmp.png"
$p = Start-Process $browser -ArgumentList '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
     "--user-data-dir=$prof", "--window-size=$winW,$winH", '--virtual-time-budget=4000', "--screenshot=$tmp", $target -PassThru -WindowStyle Hidden
$p | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue
if ($W -lt 600) { python -c "from PIL import Image; Image.open(r'$tmp').crop((0,0,$W,$H)).save(r'$Out')" }
else { Move-Item $tmp $Out -Force }
Remove-Item $tmp, $prof -Recurse -Force -ErrorAction SilentlyContinue
if ($wrap) { Remove-Item $wrap -Force -ErrorAction SilentlyContinue }
if (Test-Path $Out) { "OK $Out" } else { 'ERROR: could not capture the screenshot'; exit 1 }
