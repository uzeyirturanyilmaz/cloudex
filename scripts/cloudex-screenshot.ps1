<#
cloudex: captures an HTML page in headless Edge or Chrome for design review.
  & cloudex-screenshot.ps1 -Html C:\...\index.html -Out C:\...\shot.png -W 1280 -H 900
  & cloudex-screenshot.ps1 -Html C:\...\index.html -Out C:\...\shot.png -W 390 -H 844     # phone
  -Full : full desktop page (up to 6000 px tall)
At phone widths, capture the page in an iframe at the requested width because the browser window cannot shrink that far.
Requires Edge or Chrome, plus Python with Pillow.
#>
param([Parameter(Mandatory)][string]$Html, [Parameter(Mandatory)][string]$Out, [int]$W = 1280, [int]$H = 900, [switch]$Full)
try { [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false) } catch {}
$OutputEncoding = [Text.UTF8Encoding]::new($false)

$browser = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
             "$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") |
           Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { 'ERROR: Edge or Chrome was not found'; exit 1 }
$url = ([Uri](Resolve-Path -LiteralPath $Html -ErrorAction Stop).ProviderPath).AbsoluteUri
$shotId = [guid]::NewGuid().ToString('N')
$prof = Join-Path ([IO.Path]::GetTempPath()) "cloudex-shot-$shotId"
$wrap = $null
$tmp = "$Out.tmp.png"
try {
    if ($W -lt 600) {
        $wrap = Join-Path ([IO.Path]::GetTempPath()) "cloudex-wrap-$shotId.html"
        $escapedUrl = [Net.WebUtility]::HtmlEncode($url)
        "<html><body style='margin:0;background:#888'><iframe src='$escapedUrl' style='border:0;width:${W}px;height:${H}px;display:block'></iframe></body></html>" |
            Set-Content -LiteralPath $wrap -Encoding UTF8
        $target = ([Uri]$wrap).AbsoluteUri; $winW = 800; $winH = $H
    } else {
        $target = $url; $winW = $W; $winH = if ($Full) { 6000 } else { $H }
    }
    $p = Start-Process $browser -ArgumentList '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
         "--user-data-dir=`"$prof`"", "--window-size=$winW,$winH", '--virtual-time-budget=4000', "--screenshot=`"$tmp`"", "`"$target`"" -PassThru -WindowStyle Hidden
    $p | Wait-Process -Timeout 40 -ErrorAction SilentlyContinue
    if (-not (Test-Path -LiteralPath $tmp -PathType Leaf)) { 'ERROR: could not capture the screenshot'; exit 1 }
    if ($W -lt 600) {
        python -c "import sys; from PIL import Image; Image.open(sys.argv[1]).crop((0,0,$W,$H)).save(sys.argv[2])" $tmp $Out
        if ($LASTEXITCODE -ne 0) { 'ERROR: could not crop the screenshot'; exit 1 }
    } else {
        Move-Item -LiteralPath $tmp -Destination $Out -Force -ErrorAction Stop
    }
    "OK $Out"
} finally {
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    if ($wrap) { Remove-Item -LiteralPath $wrap -Force -ErrorAction SilentlyContinue }
    if ([IO.Directory]::Exists($prof)) {
        try { [IO.Directory]::Delete($prof, $true) }
        catch { Write-Warning "Could not remove browser profile '$prof': $($_.Exception.Message)" }
    }
}
