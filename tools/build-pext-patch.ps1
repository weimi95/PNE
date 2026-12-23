<#
.SYNOPSIS
  把仓内校订后的语言文件覆盖到本地 Playnite 扩展目录，覆盖前自动备份。

.DESCRIPTION
  这不是安装包生成器——PNE 不重新打包第三方插件，只替换语言文件。
  覆盖前会把原文件另存为 zh_CN.xaml.bak（同名覆盖，天然可回滚）。

.EXAMPLE
  .\tools\build-pext-patch.ps1 -AddonId b7c2b8f0-... -ExtensionsRoot "D:\Playnite\Extensions"
  .\tools\build-pext-patch.ps1 -All -ExtensionsRoot "D:\Playnite\Extensions" -WhatIf
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$AddonId,
  [switch]$All,
  [Parameter(Mandatory = $true)][string]$ExtensionsRoot,
  [string]$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path $ExtensionsRoot)) { throw "扩展目录不存在: $ExtensionsRoot" }

$pluginDir = Join-Path $RepoRoot 'plugins'
$targets = Get-ChildItem -Path $pluginDir -Directory | Where-Object { $_.Name -notin @('_template') } | ForEach-Object {
  $metaPath = Join-Path $_.FullName 'meta.json'
  if (-not (Test-Path $metaPath)) { return }
  $meta = Get-Content $metaPath -Raw -Encoding UTF8 | ConvertFrom-Json
  [pscustomobject]@{ Dir = $_.FullName; Meta = $meta }
}

if ($AddonId) { $targets = $targets | Where-Object { $_.Meta.addonId -eq $AddonId } }
elseif (-not $All) { throw '请指定 -AddonId <id> 或 -All' }
if (-not $targets) { throw "未找到匹配插件: $AddonId" }

foreach ($t in $targets) {
  $src = Join-Path $t.Dir 'Localization\zh_CN.xaml'
  if (-not (Test-Path $src)) { Write-Warning ("{0}: 仓内无语言文件，跳过" -f $t.Meta.name); continue }

  $ext = Join-Path (Join-Path $ExtensionsRoot $t.Meta.addonId) 'Localization'
  if (-not (Test-Path $ext)) { Write-Warning ("{0}: 扩展未安装或路径不符，跳过 ({1})" -f $t.Meta.name, $ext); continue }
  $dst = Join-Path $ext 'zh_CN.xaml'

  if (Test-Path $dst) {
    $bak = "$dst.bak"
    if (-not (Test-Path $bak)) {
      Copy-Item $dst $bak -Force
      Write-Host ("  备份 -> {0}" -f $bak)
    } else {
      Write-Host ("  已有备份，保留原 .bak 不覆盖")
    }
  }

  if ($PSCmdlet.ShouldProcess($dst, '覆盖语言文件')) {
    Copy-Item $src $dst -Force
    Write-Host ("[OK] {0} -> {1}" -f $t.Meta.name, $dst)
  }
}

Write-Host '`n提示：Playnite 关闭状态下覆盖更稳妥；回滚只需把 .bak 改回原名。'
