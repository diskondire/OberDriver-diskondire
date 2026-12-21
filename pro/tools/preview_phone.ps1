# Offline preview of the actual phone sprite stream. Windows PowerShell 7.
# The native game controls final brightness, resolution and colour.
using namespace System.Drawing
using namespace System.Drawing.Imaging
using namespace System.Drawing.Drawing2D
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$out = Join-Path $root 'dist/phone'
$null = New-Item -ItemType Directory -Force -Path $out
$pages = @('splash','drivers','home','ride-types','activity','career','memberships','benefits','pickup','dispatch','guide','settings','ride-types-middle','ride-types-last',
  'developer','continue','updates-focus','updates','footer','earnings','insights','fuel-focus','activity-focus',
  'milestones','achievements','diamond','safety','wanted','cooldown','suspended','safety-history','recent-rides','activity-footer')
$textures = @{}
Push-Location -LiteralPath $root
try {
    $stream = node tests/run.mjs --phone-sprites
    if ($LASTEXITCODE -ne 0) { throw 'Phone checks failed' }
    for ($i=0; $i -lt $pages.Length; $i++) {
        $bitmap = [Bitmap]::new(690,1206)
        $canvas = [Graphics]::FromImage($bitmap)
        $canvas.InterpolationMode = [InterpolationMode]::HighQualityBicubic
        $canvas.PixelOffsetMode = [PixelOffsetMode]::Half
        $attrs = [ImageAttributes]::new()
        try {
            foreach ($line in $stream) {
                if (!$line.StartsWith("SPRITE $i ")) { continue }
                $fields = $line.Split(' ')
                $name = $fields[2]
                if (!$textures.ContainsKey($name)) {
                    $textures[$name] = [Bitmap]::FromFile((Join-Path $root "scripts/media/$name.png"))
                }
                $texture = $textures[$name]
                $x,$y,$w,$h,$r,$g,$b,$a,$u,$v,$u2,$v2 = [double[]]$fields[3..14]
                $tone = [ColorMatrix]::new()
                $tone.Matrix00 = [Math]::Pow($r/255,1/2.2)
                $tone.Matrix11 = [Math]::Pow($g/255,1/2.2)
                $tone.Matrix22 = [Math]::Pow($b/255,1/2.2)
                $tone.Matrix33 = $a/255
                $attrs.SetColorMatrix($tone)
                $left = [int](($x-$w/2)*690)
                $top = [int](($y-$h/2)*1206)
                $right = [int](($x+$w/2)*690)
                $bottom = [int](($y+$h/2)*1206)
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
Write-Output "Offline phone previews saved to $out"
