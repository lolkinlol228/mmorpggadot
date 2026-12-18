param(
    [string]$Godot = $env:GODOT,   # путь к Godot_v4.7.2-stable_win64_console.exe
    [switch]$Legacy
)
$ErrorActionPreference = 'Stop'
$project = (Resolve-Path -LiteralPath "$PSScriptRoot\..\..\..\..").Path
$frames = Join-Path $env:TEMP ("burnt-review-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $frames | Out-Null
Write-Output $frames
$env:BURNT_REVIEW_FRAMES = $frames.Replace('\','/')
$arguments = @('--path', '.', '--fixed-fps', '60', '--disable-vsync', '--rendering-method', 'gl_compatibility',
    '--position','-20000,-20000','--audio-driver','Dummy','--quit-after','1050',
    '--script', 'res://art/native-production/burnt/review/record.gd', '--', '--autotest','--background','--day')
if ($Legacy) { $arguments += '--legacy' }
$proc = Start-Process -FilePath $Godot -WorkingDirectory $project -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru `
    -RedirectStandardOutput "$frames\record.log" -RedirectStandardError "$frames\record.err"
Get-Content "$frames\record.log" -Tail 10
Get-Content "$frames\record.err" -First 15
if ($proc.ExitCode -ne 0 -or (Select-String -Quiet -Path "$frames\record.err" -Pattern 'ERROR|FAIL') -or
    !(Select-String -Quiet -Path "$frames\record.log" -SimpleMatch 'OK burnt review')) {
    throw 'Godot capture failed'
}
$dest = if ($Legacy) { $frames } else { $PSScriptRoot }
foreach ($m in @(@('burnt',1),@('burnt-slow',4))) {
    $rate = [int]$m[1]
    $name = $m[0]
    $filters = "settb=1/300,setpts=$rate*PTS,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=none"
    & ffmpeg -hide_banner -loglevel error -y -framerate 30 -i "$frames\%03d.png" -filter_complex $filters -fps_mode passthrough -loop 0 "$dest\$name.gif"
    if ($LASTEXITCODE -ne 0) { throw 'GIF encode failed' }
    Get-Item "$dest\$name.gif" | Select-Object FullName,Length
}
