# Konverterer raw.json (Overpass, out geom) til kompakt map.json for spillet
param([string]$In = "$PSScriptRoot\raw.json", [string]$Out = "$PSScriptRoot\..\map.json")
$ErrorActionPreference = 'Stop'
$raw = Get-Content $In -Raw -Encoding UTF8 | ConvertFrom-Json
$S = 59.8024; $Wd = 10.2431; $Nn = 59.8184; $E = 10.2791
$mLat = 111320.0; $mLon = 111320.0 * [Math]::Cos(($S + $Nn) / 2 * [Math]::PI / 180)
$Wm = [int](($E - $Wd) * $mLon); $Hm = [int](($Nn - $S) * $mLat)
function PX($lon) { [Math]::Round(($lon - $Wd) * $mLon) }
function PY($lat) { [Math]::Round(($Nn - $lat) * $mLat) }
function Flat($geom) {
  $o = New-Object System.Collections.Generic.List[int]
  $lx = $null; $ly = $null
  foreach ($g in $geom) {
    if ($null -eq $g) { continue }
    $x = PX $g.lon; $y = PY $g.lat
    if ($x -eq $lx -and $y -eq $ly) { continue }
    $o.Add($x); $o.Add($y); $lx = $x; $ly = $y
  }
  return , $o
}
$names = New-Object System.Collections.Generic.List[string]
function NameIdx($n) { if (-not $n) { return -1 }; $i = $names.IndexOf($n); if ($i -lt 0) { $names.Add($n); $i = $names.Count - 1 }; return $i }

$roads = @(); $areas = @(); $blds = @(); $pois = @()
$roadCls = @{ motorway = 0; trunk = 0; primary = 0; secondary = 0; tertiary = 0; motorway_link = 0; trunk_link = 0; primary_link = 0; secondary_link = 0; tertiary_link = 0;
  residential = 1; unclassified = 1; living_street = 1; road = 1; service = 2; footway = 3; path = 3; cycleway = 3; pedestrian = 3; steps = 3; bridleway = 3; track = 4 }
# områdetyper: 1 skog 2 åker 3 frukthage 4 gress 5 boligfelt 6 vann 7 idrett/park 8 parkering 9 industri/handel 10 gravlund 11 myr/kratt
function AreaKind($t) {
  if ($t.natural -eq 'water' -or $t.landuse -eq 'reservoir' -or $t.landuse -eq 'basin' -or $t.waterway -eq 'riverbank') { return 6 }
  if ($t.landuse -eq 'forest' -or $t.natural -eq 'wood') { return 1 }
  if ($t.landuse -eq 'orchard') { return 3 }
  if ($t.landuse -eq 'farmland' -or $t.landuse -eq 'farmyard' -or $t.landuse -eq 'plant_nursery' -or $t.landuse -eq 'greenhouse_horticulture') { return 2 }
  if ($t.landuse -in 'grass', 'meadow', 'village_green', 'recreation_ground' -or $t.natural -in 'grassland', 'heath') { return 4 }
  if ($t.natural -in 'scrub', 'wetland') { return 11 }
  if ($t.landuse -eq 'residential') { return 5 }
  if ($t.leisure -in 'pitch', 'park', 'playground', 'sports_centre', 'track', 'garden', 'golf_course') { return 7 }
  if ($t.amenity -eq 'parking') { return 8 }
  if ($t.landuse -in 'industrial', 'retail', 'commercial', 'construction', 'brownfield') { return 9 }
  if ($t.landuse -eq 'cemetery' -or $t.amenity -eq 'grave_yard') { return 10 }
  if ($t.amenity -in 'school', 'kindergarten') { return 7 }
  return 0
}
$houseTypes = 'house', 'detached', 'semidetached_house', 'residential', 'terrace', 'apartments', 'farm', 'bungalow', 'cabin'
foreach ($el in $raw.elements) {
  $t = $el.tags
  if ($el.type -eq 'node') {
    if ($t.name) {
      $k = if ($t.amenity) { $t.amenity } else { 'shop' }
      $pois += , @((PX $el.lon), (PY $el.lat), (NameIdx $t.name), $k)
    }
    continue
  }
  $geoms = @()
  if ($el.type -eq 'way') { $geoms = , $el.geometry }
  else { foreach ($m in $el.members) { if ($m.type -eq 'way' -and $m.role -ne 'inner' -and $m.geometry) { $geoms += , $m.geometry } } }
  foreach ($g in $geoms) {
    $f = Flat $g
    if ($f.Count -lt 4) { continue }
    if ($t.building) {
      if ($f.Count -lt 6) { continue }
      $h = if ($t.building -in $houseTypes) { 1 } else { 0 }
      $blds += , (@($h) + $f.ToArray())
    }
    elseif ($t.highway -and $el.type -eq 'way') {
      if (-not $roadCls.ContainsKey($t.highway)) { continue }
      $roads += , (@($roadCls[$t.highway], (NameIdx $t.name)) + $f.ToArray())
    }
    elseif ($t.waterway -in 'river', 'stream', 'ditch', 'canal' -and $el.type -eq 'way') {
      $roads += , (@(5, (NameIdx $t.name)) + $f.ToArray())
    }
    else {
      $k = AreaKind $t
      if ($k -gt 0 -and $f.Count -ge 6) {
        $areas += , (@($k) + $f.ToArray())
        if ($t.name -and $k -in 7, 10, 6 -or ($t.amenity -in 'school', 'kindergarten' -and $t.name)) {
          $cx = 0; $cy = 0; $n = $f.Count / 2
          for ($i = 0; $i -lt $f.Count; $i += 2) { $cx += $f[$i]; $cy += $f[$i + 1] }
          $kk = if ($t.amenity) { $t.amenity } elseif ($t.leisure) { $t.leisure } else { 'area' }
          $pois += , @([int]($cx / $n), [int]($cy / $n), (NameIdx $t.name), $kk)
        }
      }
    }
  }
}
# sorter områder: store først så små tegnes oppå
$areas = $areas | Sort-Object { $a = $_; $minx = 1e9; $maxx = -1e9; $miny = 1e9; $maxy = -1e9; for ($i = 1; $i -lt $a.Count; $i += 2) { if ($a[$i] -lt $minx) { $minx = $a[$i] }; if ($a[$i] -gt $maxx) { $maxx = $a[$i] }; if ($a[$i + 1] -lt $miny) { $miny = $a[$i + 1] }; if ($a[$i + 1] -gt $maxy) { $maxy = $a[$i + 1] } }; - (($maxx - $minx) * ($maxy - $miny)) }
$obj = [ordered]@{ w = $Wm; h = $Hm; src = 'OpenStreetMap (ODbL)'; names = $names; areas = @($areas); roads = @($roads); blds = @($blds); pois = @($pois) }
$json = $obj | ConvertTo-Json -Depth 5 -Compress
[IO.File]::WriteAllText($Out, $json, (New-Object System.Text.UTF8Encoding $false))
"w=$Wm h=$Hm areas=$($areas.Count) roads=$($roads.Count) blds=$($blds.Count) pois=$($pois.Count) bytes=$($json.Length)"
