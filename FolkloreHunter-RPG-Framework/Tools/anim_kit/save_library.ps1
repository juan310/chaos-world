# Claude, 2026-12-09: saves the game's animations as a library of clip packs, to put on other characters.
# Each pack is an FBX holding only a skeleton and its clips (Tools/slim/clip_pack.py); it fits any body whose bones have
# the same names and parents. Written to <project>\AnimLibrary (outside Assets: Unity does not import it), with
# library.json listing every pack's skeleton and clips (copied to Docs/Assets/anim-library.json for git).
#   powershell -ExecutionPolicy Bypass -File Tools\anim_kit\save_library.ps1
$p = 'C:\Users\juana\Documents\FolkloreHunter-RPG-Framework'
$blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$pack = "$p\Tools\slim\clip_pack.py"
$lib = "$p\AnimLibrary"; $work = "$lib\_work"
New-Item -ItemType Directory -Force "$lib\Humanoid", "$lib\Quadruped", $work | Out-Null

function Blend([string[]]$a) {
    $out = & $blender -b --python $pack '--' @a 2>&1 | ForEach-Object { "$_" }
    $out | Where-Object { $_ -match '^PACK_' }
}

# what goes in: [folder, pack name, body, the body's own pack worn first (its fixed clips), what it is]
$items = @(
    @('Humanoid', 'SlimHunter_Male', "$p\Assets\Resources\Models\Hunter_Male_Slim.fbx", "$p\Assets\Resources\Models\Hunter_Male_Slim_Clips.fbx",
      'The male hunter''s clips on the slim skeleton (hips..toes, hand slots): every weapon set, gaits, rolls, riding, gathering.'),
    @('Humanoid', 'SlimHunter_Female', "$p\Assets\Resources\Models\Hunter_Female_Slim.fbx", "$p\Assets\Resources\Models\Hunter_Female_Slim_Clips.fbx",
      'The female hunter''s clips on the slim skeleton (her proportions).'),
    @('Quadruped', 'Mount', "$p\Assets\Resources\Models\Wolf.fbx", '',
      'The mount''s clips (Tools/anim_kit/quadruped.py) on the wolf''s skeleton: root, hips, spine, chest, neck, neck_2, head, jaw, tail_1..6, fore_upper/lower/paw, hind_upper/lower/meta/paw/toes, saddle.')
)
$manifest = @()
foreach ($it in $items) {
    $folder, $name, $body, $own, $what = $it
    if (-not (Test-Path $body)) { "SKIP $name (no $body)"; continue }
    $src = $body
    if ($own -and (Test-Path $own)) {
        $worn = "$work\$name.worn.fbx"
        Blend @('wear', $body, $own, $worn) | Where-Object { $_ -match 'PACK_WORN|PACK_ERROR|PACK_NOTE' }
        if (Test-Path $worn) { $src = $worn }
    }
    $dest = "$lib\$folder\${name}_AllClips.fbx"
    Blend @('pack', $src, $dest, 'all') | Where-Object { $_ -match 'PACK_MADE|PACK_ERROR' } | ForEach-Object { $_.Substring(0, [math]::Min(160, $_.Length)) }
    $list = Blend @('list', $dest) | Where-Object { $_ -match '^PACK_LIST ' } | Select-Object -First 1
    if (-not $list) { "FAILED $name"; continue }
    $info = $list.Substring(10) | ConvertFrom-Json
    $manifest += [ordered]@{ pack = "AnimLibrary/$folder/${name}_AllClips.fbx"; kind = $folder; from = [IO.Path]::GetFileName($body);
                             withPack = $(if ($src -ne $body) { [IO.Path]::GetFileName($own) } else { $null }); about = $what;
                             bones = $info.bones; clips = $info.clips; count = $info.clips.Count }
    "SAVED $name : $($info.clips.Count) clips, $($info.bones) bones"
}
Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
$json = [ordered]@{ made = (Get-Date -Format 'yyyy-MM-dd'); howTo = 'Docs/ANIMATION_KIT.md'; packs = $manifest } | ConvertTo-Json -Depth 5
Set-Content -Encoding UTF8 "$lib\library.json" $json
New-Item -ItemType Directory -Force "$p\Docs\Assets" | Out-Null
Set-Content -Encoding UTF8 "$p\Docs\Assets\anim-library.json" $json
"LIBRARY $lib ($($manifest.Count) packs)"
