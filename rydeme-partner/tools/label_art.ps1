# Rebuild the optional white masks on Windows with the same sampling as preview_phone.ps1.
using namespace System.Drawing
using namespace System.Drawing.Drawing2D
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $raw = node tools/label_runs.mjs
    if ($LASTEXITCODE) { throw 'Failed to capture glyphs' }
    $runs = $raw | ConvertFrom-Json
    $phone = 'scripts/rydeme/lib/ui/phone.luau'
    $source = Get-Content $phone -Raw
    $region = '(?s)-- BEGIN label artwork.*?-- END label artwork'
    if ($source -notmatch $region) { throw 'Missing generated region' }
    $media = 'scripts/rydeme/media'
    $sheet = [Bitmap]::FromFile((Resolve-Path "$media/rdyeme_glyphs.png"))
    $width = 1024
    # Shelf pack with a transparent gutter at every edge.
    foreach ($run in $runs) {
        $boxes = foreach ($quad in $run.glyphs) {
            $l,$t,$r,$b = [int[]]$quad[0..3]
            [Rectangle]::FromLTRB($l,$t,$r,$b)
        }
        $bounds = $boxes[0]
        foreach ($box in $boxes) { $bounds = [Rectangle]::Union($bounds,$box) }
        $run | Add-Member -NotePropertyMembers @{bounds=$bounds;boxes=$boxes}
    }
    $rows = @()
    $bottom = 0
    foreach ($run in ($runs | Sort-Object -Stable -Descending { $_.bounds.Height },{ $_.bounds.Width })) {
        $w,$h = ($run.bounds.Width+4), ($run.bounds.Height+4)
        if ($w -gt $width) { throw "Oversize label $($run.text)" }
        $row = $rows | Where-Object { $_.x+$w -le $width } | Sort-Object x -Descending | Select-Object -First 1
        if (!$row) {
            $row = @{x=0;y=$bottom}
            $rows += $row
            $bottom += $h
        }
        $run | Add-Member -NotePropertyMembers @{px=($row.x+2);py=($row.y+2)}
        $row.x += $w
    }
    $height = [int]([Math]::Ceiling($bottom/16)*16)
    if ($width*$height*4 -gt 2MB) { throw "Atlas exceeds 2 MiB at $width x $height" }
    $atlas = [Bitmap]::new($width,$height)
    $g = [Graphics]::FromImage($atlas)
    $g.CompositingMode = [CompositingMode]::SourceCopy
    $lines = @('-- BEGIN label artwork (tools/label_art.ps1)',"local LABEL_W, LABEL_H = $width, $height",
        'local LABELS: {[string]: LabelGroup} = {')
    foreach ($group in ($runs | Group-Object id)) {
        $a = $group.Group[0]
        $lines += '    '+$a.id+' = { face="'+$a.face+'", size='+$a.size+', align="'+$a.align+'", scale='+$a.scale+', words={'
        foreach ($run in $group.Group) {
            $b=$run.bounds
            $x,$y=$run.px,$run.py
            # Draw in label-local coordinates to avoid position-dependent GDI+ rounding.
            $tile = [Bitmap]::new($b.Width,$b.Height)
            $canvas = [Graphics]::FromImage($tile)
            $canvas.InterpolationMode = [InterpolationMode]::HighQualityBicubic
            $canvas.PixelOffsetMode = [PixelOffsetMode]::Half
            for ($i=0; $i -lt $run.boxes.Count; $i++) {
                $dest = $run.boxes[$i]
                $dest.Offset(-$b.X,-$b.Y)
                $u,$v,$u2,$v2 = $run.glyphs[$i][4..7]
                $canvas.DrawImage($sheet,$dest,[single]($u*$sheet.Width),[single]($v*$sheet.Height),
                    [single](($u2-$u)*$sheet.Width),[single](($v2-$v)*$sheet.Height),[GraphicsUnit]::Pixel)
            }
            $canvas.Dispose()
            $g.DrawImageUnscaled($tile,$x,$y)
            $tile.Dispose()
            $dx=$b.X-[int]($run.x*$run.scale)
            $dy=$b.Y-[int]($run.y*$run.scale)
            $lines += '        ["'+$run.text+'"] = {'+(@($x,$y,$b.Width,$b.Height,$dx,$dy) -join ',')+'},'
        }
        $lines += '    }},'
    }
    $lines += '}','-- END label artwork'
    $g.Dispose()
    $g=$null
    # Straight-alpha tint masks must be white even outside the ink. Otherwise
    # linear sampling at fractional HUD scales can mix in black transparent texels.
    $area = [Rectangle]::new(0,0,$width,$height)
    $data = $atlas.LockBits($area,[Imaging.ImageLockMode]::ReadWrite,[Imaging.PixelFormat]::Format32bppArgb)
    try {
        $pixels = [byte[]]::new($data.Stride*$height)
        [Runtime.InteropServices.Marshal]::Copy($data.Scan0,$pixels,0,$pixels.Length)
        for ($i=0; $i -lt $pixels.Length; $i+=4) { $pixels[$i]=$pixels[$i+1]=$pixels[$i+2]=255 }
        [Runtime.InteropServices.Marshal]::Copy($pixels,0,$data.Scan0,$pixels.Length)
    } finally { $atlas.UnlockBits($data) }
    $atlas.Save((Join-Path $PWD "$media/rdyeme_labels.png"),[Imaging.ImageFormat]::Png)
    $replacement = $lines -join "`r`n"
    Set-Content $phone ([regex]::Replace($source,$region,$replacement)) -Encoding utf8 -NoNewline
    Write-Output "$($runs.Count) masks, $width x $height RGBA8"
} finally {
    if ($g) { $g.Dispose() }
    if ($atlas) { $atlas.Dispose() }
    if ($sheet) { $sheet.Dispose() }
    Pop-Location
}
