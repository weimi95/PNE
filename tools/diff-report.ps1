<#
.SYNOPSIS
  对比上游语言文件与仓内语言文件，输出 key 级差异（added / removed / changed）。

.DESCRIPTION
  用于上游换版后判断需要补哪些 key。不会修改任何文件。
  - added   : 上游有、本仓没有（需补译）
  - removed : 本仓有、上游没有（上游删了，本仓应删）
  - changed : key 相同但 value 已在上游变化（需决定是否跟随）

.EXAMPLE
  .\tools\diff-report.ps1
  .\tools\diff-report.ps1 -Format json
#>
[CmdletBinding()]
param(
  [string]$AddonId,
  [ValidateSet('table','json','markdown')]
  [string]$Format = 'table',
  [string]$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path,
  [string]$CacheRoot = ""
)

$ErrorActionPreference = 'Stop'
if (-not $CacheRoot) { $CacheRoot = Join-Path $RepoRoot '.upstream' }

function Get-XamlKeys([string]$path) {
  if (-not (Test-Path $path)) { return $null }
  $xml = [xml](Get-Content $path -Raw -Encoding UTF8)
  $map = @{}
  foreach ($node in $xml.SelectNodes('//*[@x:Key]')) {
    $name = $node.GetAttribute('Key', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if (-not $name) { $name = $node.Attributes['x:Key'].Value }
    $map[$name] = $node.InnerText
  }
  return $map
}

$results = @()
$pluginDir = Join-Path $RepoRoot 'plugins'
Get-ChildItem -Path $pluginDir -Directory | Where-Object { $_.Name -notin @('_template') } | ForEach-Object {
  $metaPath = Join-Path $_.FullName 'meta.json'
  if (-not (Test-Path $metaPath)) { return }
  $meta = Get-Content $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if ($AddonId -and $meta.addonId -ne $AddonId) { return }

  $up = Get-XamlKeys (Join-Path (Join-Path $CacheRoot $meta.addonId) 'Localization\zh_CN.xaml')
  $local = Get-XamlKeys (Join-Path $_.FullName 'Localization\zh_CN.xaml')
  if ($null -eq $up) { Write-Warning ("{0}: 缺上游缓存，先跑 fetch-upstream.ps1" -f $meta.name); return }
  if ($null -eq $local) { Write-Warning ("{0}: 仓内语言文件缺失" -f $meta.name); return }

  $added = @($up.Keys | Where-Object { -not $local.ContainsKey($_) })
  $removed = @($local.Keys | Where-Object { -not $up.ContainsKey($_) })
  $changed = @($up.Keys | Where-Object { $local.ContainsKey($_) -and $local[$_] -ne $up[$_] })

  $results += [pscustomobject]@{
    addonId = $meta.addonId
    name    = $meta.name
    tag     = $meta.upstream.tag
    total   = $local.Count
    added   = $added
    removed = $removed
    changed = $changed
  }
}

if (-not $results) { Write-Host '没有可比较的插件。'; return }

switch ($Format) {
  'json' { $results | ConvertTo-Json -Depth 5 }
  'markdown' {
    Write-Output '| 插件 | 基准版本 | 总 key | 新增 | 删除 | 变化 |'
    Write-Output '| --- | --- | --- | --- | --- | --- |'
    foreach ($r in $results) {
      Write-Output ('| {0} | {1} | {2} | {3} | {4} | {5} |' -f $r.name, $r.tag, $r.total, $r.added.Count, $r.removed.Count, $r.changed.Count)
    }
  }
  default {
    foreach ($r in $results) {
      $mark = if (($r.added.Count + $r.removed.Count + $r.changed.Count) -gt 0) { '!' } else { '=' }
      Write-Host ("{0} {1} (base {2}) 总 key {3} | 新增 {4} 删除 {5} 变化 {6}" -f $mark, $r.name, $r.tag, $r.total, $r.added.Count, $r.removed.Count, $r.changed.Count)
      $r.added   | ForEach-Object { Write-Host ("     + {0}" -f $_) }
      $r.removed | ForEach-Object { Write-Host ("     - {0}" -f $_) }
      $r.changed | ForEach-Object { Write-Host ("     ~ {0}" -f $_) }
    }
  }
}
