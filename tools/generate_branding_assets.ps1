param([string]$SourcePath = (Join-Path $PSScriptRoot '..\assets\branding\app_icon.png'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$workspace = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$source = [System.Drawing.Image]::FromFile([System.IO.Path]::GetFullPath($SourcePath))

function Save-Icon([string]$RelativePath, [int]$Size, [double]$Scale = 1, [bool]$Transparent = $false) {
    $target = [System.IO.Path]::GetFullPath((Join-Path $workspace $RelativePath))
    if (-not $target.StartsWith($workspace + [System.IO.Path]::DirectorySeparatorChar)) {
        throw 'Asset path must stay in the project.'
    }
    [System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target)) | Out-Null
    $bitmap = New-Object System.Drawing.Bitmap($Size, $Size)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        if ($Transparent) { $graphics.Clear([System.Drawing.Color]::Transparent) }
        else { $graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#F4F8FF')) }
        $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $edge = [int][Math]::Round($Size * $Scale)
        $offset = [int][Math]::Round(($Size - $edge) / 2)
        $graphics.DrawImage($source, $offset, $offset, $edge, $edge)
        $bitmap.Save($target, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

try {
    $densities = @{mdpi=1; hdpi=1.5; xhdpi=2; xxhdpi=3; xxxhdpi=4}
    foreach ($density in $densities.Keys) {
        $factor = $densities[$density]
        Save-Icon "android/app/src/main/res/mipmap-$density/ic_launcher.png" ([int](48 * $factor)) 1 $true
        Save-Icon "android/app/src/main/res/drawable-$density/ic_launcher_foreground.png" ([int](108 * $factor)) (2.0 / 3) $true
        Save-Icon "android/app/src/main/res/drawable-$density/splash_logo.png" ([int](180 * $factor)) 1 $true
        Save-Icon "android/app/src/main/res/drawable-$density/splash_android12.png" ([int](288 * $factor)) (2.0 / 3) $true
    }
    $catalog = Get-Content (Join-Path $workspace 'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json') -Raw | ConvertFrom-Json
    foreach ($entry in $catalog.images) {
        $points = [double]::Parse($entry.size.Split('x')[0], [Globalization.CultureInfo]::InvariantCulture)
        $scale = [int]$entry.scale.TrimEnd('x')
        Save-Icon "ios/Runner/Assets.xcassets/AppIcon.appiconset/$($entry.filename)" ([int]($points * $scale))
    }
    Save-Icon 'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage.png' 180 1 $true
    Save-Icon 'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@2x.png' 360 1 $true
    Save-Icon 'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png' 540 1 $true
    Write-Output 'Generated Android launcher, adaptive icon, splash and iOS assets.'
} finally {
    $source.Dispose()
}
