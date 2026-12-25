# Run from the repository root with PowerShell 7 on Windows. Raw captures stay
# in the ignored source directory. Review the rendered pages before publishing.
using namespace System.Drawing
using namespace System.Drawing.Drawing2D
param([string] $Sources = 'work/showcase-source', [string] $Output = 'dist/showcase')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$gallery = Join-Path $Output 'gallery'
New-Item -ItemType Directory -Force -Path $gallery | Out-Null
$captures = Get-ChildItem -LiteralPath $Sources -Filter '??-*.png' | Sort-Object Name
if ($captures.Count -ne 10) { throw 'Expected the ten numbered captures listed in .previews/README.md' }
for ($i=0; $i -lt 10; $i++) {
    if (!$captures[$i].Name.StartsWith(('{0:00}-' -f $i))) { throw 'Capture sequence mismatch' }
}

function Get-Ink($hex) { [ColorTranslator]::FromHtml("#$hex") }
function Write-Label($value,$x,$y,$size,$color,$face='Segoe UI',$align='Near') {
    $font = [Font]::new($face,[single]$size,[FontStyle]::Regular,[GraphicsUnit]::Pixel)
    $brush = [SolidBrush]::new((Get-Ink $color))
    $format = [StringFormat]::new()
    $format.Alignment = $align
    $g.DrawString($value,$font,$brush,[PointF]::new($x,$y),$format)
    $format.Dispose(); $font.Dispose(); $brush.Dispose()
}
function Add-Rule($x,$y,$x2,$y2,$hex,$width=1) {
    $pen = [Pen]::new((Get-Ink $hex),$width)
    $g.DrawLine($pen,[single]$x,[single]$y,[single]$x2,[single]$y2)
    $pen.Dispose()
}
function Add-Diamond($x,$y,$r,$hex) {
    $brush = [SolidBrush]::new((Get-Ink $hex))
    $g.FillPolygon($brush,[PointF[]]@([PointF]::new($x,($y-$r)),[PointF]::new(($x+$r),$y),
        [PointF]::new($x,($y+$r)),[PointF]::new(($x-$r),$y)))
    $brush.Dispose()
}
function Add-Art($path,$cx,$cy,$width,$height,$frame=$false) {
    # Place the complete capture in its original proportions.
    $asset = [Image]::FromFile((Resolve-Path -LiteralPath $path).Path)
    $scale = [Math]::Min($width/$asset.Width,$height/$asset.Height)
    $w = [int]($asset.Width*$scale); $h = [int]($asset.Height*$scale)
    $x = [int]($cx-$w/2); $y = [int]($cy-$h/2)
    if ($frame) {
        $underlay = [SolidBrush]::new((Get-Ink '07171B'))
        $rim = [Pen]::new((Get-Ink 'BB9959'),2)
        $g.FillRectangle($underlay,($x-10),($y-10),($w+20),($h+20))
        $g.DrawRectangle($rim,($x-10),($y-10),($w+20),($h+20))
        foreach ($a in ($x-10),($x+$w+10)) {
            foreach ($b in ($y-10),($y+$h+10)) { Add-Diamond $a $b 7 'F6D896' }
        }
        $underlay.Dispose(); $rim.Dispose()
    }
    $g.DrawImage($asset,$x,$y,$w,$h)
    $asset.Dispose()
}
function Add-Sky($cx,$cy) {
    $fill = [LinearGradientBrush]::new([Rectangle]::new(0,0,1600,900),(Get-Ink '0B1A2A'),(Get-Ink '040D17'),65.0)
    $g.FillRectangle($fill,0,0,1600,900); $fill.Dispose()
    $circle = [GraphicsPath]::new()
    $circle.AddEllipse(($cx-1050),($cy-850),2100,1700)
    $glow = [PathGradientBrush]::new($circle)
    $glow.CenterColor = Get-Ink '17554C'; $glow.SurroundColors = [Color[]]@([Color]::Transparent)
    $g.FillPath($glow,$circle); $glow.Dispose(); $circle.Dispose()
    $rng = [Random]::new(114)
    $stars = [SolidBrush]::new([Color]::FromArgb(110,156,217,208))
    for ($i=0; $i -lt 520; $i++) {
        $s=$rng.Next(1,4); $g.FillEllipse($stars,$rng.Next(1600),$rng.Next(900),$s,$s)
    }
    $stars.Dispose()
    $orbit = [Pen]::new([Color]::FromArgb(75,107,183,159),1.25)
    foreach ($r in 339,359,422,427,506) { $g.DrawEllipse($orbit,($cx-$r),($cy-$r),($r*2),($r*2)) }
    for ($i=0; $i -lt 120; $i++) {
        $a=$i*[Math]::PI/60; $dx=[Math]::Cos($a); $dy=[Math]::Sin($a)
        $radius=if ($i%5) {415} else {398}
        $g.DrawLine($orbit,($cx+$radius*$dx),($cy+$radius*$dy),($cx+422*$dx),($cy+422*$dy))
        if ($i%10 -eq 0) { Add-Diamond ($cx+427*$dx) ($cy+427*$dy) 6 'B09866' }
    }
    $orbit.Dispose()
    foreach ($y in 34,866) {
        Add-Rule 60 $y 1540 $y '7D7153'
        foreach ($x in 56,1544) { Add-Diamond $x $y 5 'E7CA8E' }
    }
}
function Write-Page($index,$kicker,$lines,$copy,$command,$portrait=$false) {
    $cx=if ($portrait) {1150} else {1038}
    Add-Sky $cx 450
    Add-Art 'Assets/Logo-wordmark.png' 245 116 400 100
    Write-Label $kicker 76 253 22 '6FE5B0' 'Segoe UI Semibold'
    $y=295
    foreach ($line in $lines) { Write-Label $line 70 $y 70 'FFF1D5' 'Georgia'; $y+=81 }
    $y+=24
    Add-Diamond 87 $y 6 'EAC780'; Add-Rule 100 $y 267 $y 'BFA369'
    $y+=29
    foreach ($line in $copy) { Write-Label $line 74 $y 30 'DAE7E8'; $y+=43 }
    Write-Label $command 76 750 25 'EAC780' 'Consolas'
    Write-Label ('WOW FOREVER     /     {0:00}' -f $index) 76 807 19 '8EB3B8' 'Segoe UI Semibold'
    if ($portrait) {
        Add-Art $captures[$index].FullName $cx 450 724 736 $true
    } else {
        Add-Art $captures[$index].FullName $cx 450 970 710 $true
    }
}
function Write-Cover {
    Add-Sky 1110 450
    Add-Art 'Assets/Logo-wordmark.png' 335 247 642 162
    Write-Label 'A modular UI for' 87 365 56 'FFF1D5' 'Georgia'
    Write-Label 'WoW Forever' 84 429 70 'FFF1D5' 'Georgia'
    Add-Diamond 104 553 7 '6FE5B0'; Add-Rule 120 553 452 553 '548778'
    Write-Label 'BY DELUXIZ' 92 583 24 '83DFB7' 'Segoe UI Semibold'
    Write-Label '/fs' 90 730 32 'F2D18B' 'Consolas'
    Write-Label 'Open the Control Center' 174 732 27 'DDECE9'
    Add-Art $captures[3].FullName 1065 365 824 520 $true
    Add-Art 'Assets/Themes/03-Crest.png' 1065 111 300 80
    Add-Art $captures[2].FullName 1224 619 572 368 $true
}
function Write-Themes {
    Add-Sky 800 440
    Write-Label 'FOREVERSUITE     /     APPEARANCE' 800 110 23 '6FE5B0' 'Segoe UI Semibold' 'Center'
    Write-Label 'Choose your HUD style' 800 162 68 'FFF1D5' 'Georgia' 'Center'
    $names='Celestial Titan','Void Forge','Emerald Dream','Die-Hard Minimalist'
    for ($n=1; $n -le 4; $n++) {
        $cx=260+360*($n-1)
        Add-Art "Assets/Minimap/0$n-Round.png" $cx 459 274 274
        Add-Art "Assets/Themes/0$n-Arrow.png" $cx 459 130 130
        Add-Art "Assets/Themes/0$n-Crest.png" $cx 313 168 42
        Write-Label $names[$n-1] $cx 625 30 'FFF1D5' 'Georgia' 'Center'
    }
    Write-Label 'Open Themes in Quick Links to preview a style or switch back to Legacy.' 800 757 28 'D5E6E6' 'Segoe UI' 'Center'
}
for ($i=0; $i -le 10; $i++) {
    $social=$i -eq 10
    $page=if ($social) { [Bitmap]::new(1280,640) } else { [Bitmap]::new(1600,900) }
    $g=[Graphics]::FromImage($page)
    $g.SmoothingMode=[SmoothingMode]::AntiAlias
    $g.InterpolationMode=[InterpolationMode]::HighQualityBicubic
    $g.TextRenderingHint=[System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    if ($social) { $g.TranslateTransform(0,-40); $g.ScaleTransform(.8,.8) }
    switch ($i) {
        0 { Write-Cover }
        1 { Write-Page 1 'CONTROL CENTER' @('Keep tools','in reach') @('Pin your favorite tools.','Resume a route or return','to your talent build.') '/fs' }
        2 { Write-Page 2 'INVENTORY' @('Find items','by category') @('Use Vault to group gear,','ammo and materials.','Search across your bags.') 'Bags  /  Vault' }
        3 { Write-Page 3 'TALENT ADVISOR' @('Plan your','next point') @('Choose a build and see','planned ranks inside','your talent trees.') '/fs talents' }
        4 { Write-Page 4 'LOOT FEED     /     DEMO' @('See what','you gained') @('Follow drops, money and reputation','as you play. Open History to check','what came in earlier.') '/fs lootfeed' $true }
        5 { Write-Page 5 'QUEST OBJECTIVES' @('Track the','next objective') @('Check progress and distance.','Use Map beside a quest to see','where to go next.') 'Tools  /  Quest log' $true }
        6 { Write-Themes }
        7 { Write-Page 7 'GUIDED SETUP' @('Preview your','first layout') @('Compare themes before saving.','Choose the recommended settings','or adjust your setup step by step.') '/fs setup' $true }
        8 { Write-Page 8 'MODULES' @('Choose','your tools') @('Enable modules one by','one. Open a card to','adjust its settings.') '/fs  /  Modules' }
        9 { Write-Page 9 'GEAR PLANNER' @('Plan upgrades','as you level') @('Compare options for each slot','using your level and build. Track','an item for your next run.') 'Tools  /  Gear Planner' $true }
        10 { Write-Cover }
    }
    $path=if ($social) { Join-Path $Output 'social-preview.png' } else { Join-Path $gallery $captures[$i].Name }
    $page.Save([IO.Path]::GetFullPath($path),[Imaging.ImageFormat]::Png)
    $g.Dispose(); $page.Dispose()
    $limit=if ($social) {1000000} else {2000000}
    if ((Get-Item -LiteralPath $path).Length -ge $limit) { throw "Review size of $path" }
}

# The offline viewer and project copy travel with the media kit only.
$titles = 'Overview','Control Center','Inventory','Talent Advisor','Loot Feed','Quests','Themes','Setup','Modules','Gear Planner'
$links = for ($i=0; $i -lt $titles.Count; $i++) {
    '<a href="#page-{0}">{1}</a>' -f $i,$titles[$i]
}
$pages = for ($i=0; $i -lt $titles.Count; $i++) {
    '<a id="page-{0}" href="gallery/{1}"><img width="1600" height="900" src="gallery/{1}" alt="ForeverSuite — {2}"></a>' -f $i,$captures[$i].Name,$titles[$i]
}
@"
<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>ForeverSuite · WoW Forever</title>
<style>
body{background:#050e17;color:#dceded;font:16px/1.5 "Segoe UI",sans-serif;margin:0}
nav{position:sticky;top:0;background:#091923fa;border-bottom:1px solid #3b574e;display:flex;overflow:auto;white-space:nowrap;gap:1.6em;padding:1em 4vw}
a{color:#bcddd4;text-decoration:none}a:hover,a:focus{color:#ffdc91;text-decoration:underline}
main{width:min(94vw,148vh,1600px);margin:2em auto}main a{display:block;scroll-margin-top:5em;margin-bottom:2em}
img{display:block;width:100%;height:auto;border:1px solid #28483f}p{text-align:center;color:#abc4c2}
</style>
<nav aria-label="Gallery">$($links -join ' ')</nav>
<main>$($pages -join [Environment]::NewLine)
<p>ForeverSuite by DeluxiZ · Captured before the Quick Links expansion. Loot Feed shows sample data.</p>
</main></html>
"@ | Set-Content -LiteralPath (Join-Path $Output 'index.html') -Encoding utf8
Copy-Item -LiteralPath '.github/CURSEFORGE.md' -Destination $Output
(Get-Content -Raw -LiteralPath '.previews/README.md').Replace('../.github/RELEASE_MEDIA.md','https://github.com/Bovahkiin/ForeverSuite/blob/main/.github/RELEASE_MEDIA.md') |
    Set-Content -LiteralPath (Join-Path $gallery 'README.md') -Encoding utf8
