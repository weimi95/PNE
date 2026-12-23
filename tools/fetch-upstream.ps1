<#
.SYNOPSIS
  按 plugins/*/meta.json 锁定的版本，从上游仓库拉取语言文件到 .upstream 缓存。

.EXAMPLE
  .\tools\fetch-upstream.ps1
  .\tools\fetch-upstream.ps1 -AddonId b7c2b8f0-...
#>
[CmdletBinding()]
param(
  [string]$AddonId,
  [string]$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path,
  [string]$CacheRoot = ""
)

$ErrorActionPreference = 'Stop'
if (-not $CacheRoot) { $CacheRoot = Join-Path $RepoRoot '.upstream' }
if (-not $env:GITHUB_TOKEN -and -not $env:GH_TOKEN) {
  Write-Warning '未检测到 GITHUB_TOKEN，匿名请求受限（60 次/小时），大批量同步请设置环境变量。'
}
$token = if ($env:GITHUB_TOKEN) { $env:GITHUB_TOKEN } else { $env:GH_TOKEN }
$headers = @{ 'User-Agent' = 'PNE-sync'; 'Accept' = 'application/vnd.github.raw+json' }
if ($token) { $headers['Authorization'] = "Bearer $token" }

$pluginDir = Join-Path $RepoRoot 'plugins'
$metas = Get-ChildItem -Path $pluginDir -Directory |
  Where-Object { $_.Name -notin @('_template') } |
  ForEach-Object {
    $m = Join-Path $_.FullName 'meta.json'
    if (Test-Path $m) { [pscustomobject]@{ Dir = $_.FullName; Meta = (Get-Content $m -Raw -Encoding UTF8 | ConvertFrom-Json) } }
  }

if ($AddonId) { $metas = $metas | Where-Object { $_.Meta.addonId -eq $AddonId } }
if (-not $metas) { Write-Host '没有待处理的插件。'; return }

foreach ($item in $metas) {
  $meta = $item.Meta
  $ref = if ($meta.upstream.commit) { $meta.upstream.commit } else { $meta.upstream.tag }
  $outDir = Join-Path (Join-Path $CacheRoot $meta.addonId) 'Localization'
  New-Item -ItemType Directory -Force -Path $outDir | Out-Null

  $url = ('https://api.github.com/repos/{0}/contents/{1}?ref={2}' -f $meta.upstream.repo, $meta.upstream.path, $ref)
  $target = Join-Path $outDir 'zh_CN.xaml'
  try {
    Invoke-WebRequest -Uri $url -Headers $headers -OutFile $target -TimeoutSec 60
    $hash = (Get-FileHash $target -Algorithm SHA256).Hash.Substring(0, 12)
    Write-Host ("[OK]   {0} <- {1}@{2} sha256:{3}" -f $meta.name, $meta.upstream.repo, $ref.Substring(0,7), $hash)
  } catch {
    Write-Warning ("[FAIL] {0}: {1}" -f $meta.name, $_.Exception.Message)
  }
}

Write-Host ("`n缓存目录: {0}" -f $CacheRoot)
