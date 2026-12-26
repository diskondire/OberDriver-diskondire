# Offline preview of the actual phone sprite stream. Windows PowerShell 7.
# The native game controls final brightness, resolution and colour.
using namespace System.Drawing
using namespace System.Drawing.Imaging
using namespace System.Drawing.Drawing2D
param([switch]$Hud, [string]$Only, [switch]$NoLabels, [switch]$Developer, [switch]$Landing, [switch]$MissingMenu, [switch]$LinearMenu)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$out = Join-Path $root 'dist/phone'
$null = New-Item -ItemType Directory -Force -Path $out
$pages = @('splash','drivers','home','ride-types','activity','career','memberships','benefits','pickup','dispatch','guide','settings','ride-types-middle','ride-types-last',
  'developer','continue','updates-focus','updates','footer','earnings','insights','fuel-focus','activity-focus',
  'milestones','achievements','diamond','safety','wanted','cooldown','suspended','safety-history','recent-rides','ride-history','career-drivers','group-ride','help-centre','help-answer','configuration','booking-basic','booking-gold','booking-benefits','booking-info','pool-insights','pool-history','pool-receipt','pool-protection','pool-priority','ride-performance','request-group','request-pool')
if ($Developer) {
    $out = Join-Path $root 'dist/developer'
    $null = New-Item -ItemType Directory -Force -Path $out
    $pages = @('scenario','driver','runtime','review','passengers','presets','pool','booking','service','distance','demand','purpose','direction','airport','membership','rating','timing','diagnostics','policy','reset','locked','long','long-review','locked-review','locked-driver')
}
if ($Landing) {
    $out = Join-Path $root 'dist/landing'
    $null = New-Item -ItemType Directory -Force -Path $out
    $pages = @('offline','scenario-focus','activity-focus','diagnostics-focus','runtime','pending','online','stop','confirm','locked','locked-runtime',
        'wanted','unknown','mission','seat','vehicle','accent','glyph-coverage','service','empty-rating','long','long-session','offer','ride','ending','paused','cjk','long-booking','long-booking-session','diamond-start','diamond-settings','diamond-session','unavailable','long-ride')
}
if ($Hud) {
    $out = Join-Path $root 'dist/hud'
    $null = New-Item -ItemType Directory -Force -Path $out
    $pages = @('solo','group','pool','pickup','due','grace','late','boarding','comfort','rough','fuel','penalty','journey','exit','accepted','earned','rating','storage',
        'cancelled','missed','declined','unavailable','second','onboard','rider','skipped','rider-waiting',
        'rollover','offline','wanted','cooldown','clear','destroyed','repair','waiting','delayed','short','long','stress')
}
$textures = @{}
Push-Location -LiteralPath $root
try {
    $flag = if ($Hud) { '--hud-sprites' } else { '--phone-sprites' }
    $options = @(if ($Developer) { "--developer-sprites" } if ($NoLabels) { "--no-labels" } if ($Landing) { "--landing-sprites" } if ($MissingMenu) { "--missing-menu" })
    $stream = node tests/run.mjs $flag @options
    if ($LASTEXITCODE -ne 0) { throw 'Phone checks failed' }
    for ($i=0; $i -lt $pages.Length; $i++) {
        if ($Only -and $pages[$i] -notlike $Only) { continue }
        $width,$height,$ox,$oy,$gamma,$tag = 690,1206,0,0,(1/2.2),$i
        if ($Developer) { $tag = 52+$i }
        if ($Landing) { $tag = 77+$i }
        if ($Hud) {
            $tag = $pages[$i]
            $crop = if ($i -lt 3 -or $tag -in "short","long","stress") { 332 } else { 84 }
            $width,$height,$ox,$oy,$gamma = 3840,2160,49,(1619-2*$crop),1
            $bitmap = [Bitmap]::new(640,2*$crop)
        } else { $bitmap = [Bitmap]::new(690,1206) }
        $canvas = [Graphics]::FromImage($bitmap)
        $canvas.InterpolationMode = [InterpolationMode]::HighQualityBicubic
        $canvas.PixelOffsetMode = [PixelOffsetMode]::Half
        $attrs = [ImageAttributes]::new()
        try {
            foreach ($line in $stream) {
                if (!$line.StartsWith("SPRITE $tag ")) { continue }
                $fields = $line.Split(' ')
                $name = $fields[2]
                if (!$textures.ContainsKey($name)) {
                    $folder = if ($name -eq 'rdyeme_mark') { 'branding' }
                              elseif ($name -in 'rdyeme_icon','rdyeme_menu','rdyeme_ui','rdyeme_timer') { 'icons' }
                              # Includes optional rdyeme_labels and original glyphs.
                              else { '.' }
                    $textures[$name] = [Bitmap]::FromFile((Join-Path $root "scripts/rydeme/media/$folder/$name.png"))
                    # Sensitivity check for the bright phone target. Apply the display
                    # transfer to both menu RGB and tint, leaving coverage unchanged.
                    # This does not simulate exposure, bloom or the game's tone mapper.
                    if ($LinearMenu -and !$Hud -and $name -eq 'rdyeme_menu') {
                        $source = $textures[$name]
                        $mapped = [Bitmap]::new($source.Width, $source.Height)
                        $gfx = [Graphics]::FromImage($mapped)
                        $transfer = [ImageAttributes]::new()
                        try {
                            $transfer.SetGamma($gamma)
                            $gfx.CompositingMode = [CompositingMode]::SourceCopy
                            $bounds = [Rectangle]::new(0,0,$source.Width,$source.Height)
                            $gfx.DrawImage($source,$bounds,0,0,$source.Width,$source.Height,[GraphicsUnit]::Pixel,$transfer)
                            $textures[$name] = $mapped
                        } finally {
                            $transfer.Dispose()
                            $gfx.Dispose()
                            $source.Dispose()
                        }
                    }
                }
                $texture = $textures[$name]
                $x,$y,$w,$h,$r,$g,$b,$a,$u,$v,$u2,$v2 = [double[]]$fields[3..14]
                $tone = [ColorMatrix]::new()
                $tone.Matrix00 = [Math]::Pow($r/255,$gamma)
                $tone.Matrix11 = [Math]::Pow($g/255,$gamma)
                $tone.Matrix22 = [Math]::Pow($b/255,$gamma)
                $tone.Matrix33 = $a/255
                $attrs.SetColorMatrix($tone)
                $left = [int](($x-$w/2)*$width)-$ox
                $top = [int](($y-$h/2)*$height)-$oy
                $right = [int](($x+$w/2)*$width)-$ox
                $bottom = [int](($y+$h/2)*$height)-$oy
                $target = [Rectangle]::FromLTRB($left,$top,$right,$bottom)
                $canvas.DrawImage($texture,$target, [single]($u*$texture.Width), [single]($v*$texture.Height),
                    [single](($u2-$u)*$texture.Width), [single](($v2-$v)*$texture.Height),[GraphicsUnit]::Pixel,$attrs)
            }
            $bitmap.Save((Join-Path $out ($pages[$i]+'.png')),[ImageFormat]::Png)
        } finally {
            $attrs.Dispose()
            $canvas.Dispose()
            $bitmap.Dispose()
        }
    }
} finally {
    foreach ($texture in $textures.Values) { $texture.Dispose() }
    Pop-Location
}
Write-Output "Offline previews saved to $out"
