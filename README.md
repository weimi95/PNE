# PNE - Playnite 汉化插件

Playnite 第三方插件的简体中文本地化补丁集合：术语统一、缺失补齐、可回滚分发，并跟踪上游版本变动。

## 这是什么

PNE 不是翻译替代品，也不是插件的二次分发。**只维护语言文件层**（`Localization/zh_CN.xaml`）与一份统一术语表，用于解决三个实际问题：

1. **术语不一致**：同一概念在不同插件里被译成「库 / 资料库 / 游戏库」「元数据 / 中介数据 / 附加信息」，界面观感割裂。
2. **上游缺项**：上游新增 key 后中文缺失，界面露出英文或空白。
3. **覆盖即失联**：手工覆盖 `zh_CN.xaml` 后，上游换版就丢；没有版本锚点，无法回滚。

## 工作方式

```
上游插件 (tag + commit)
        │  tools/fetch-upstream.ps1 按 meta.json 锁定版本拉取
        ▼
   .upstream/ 缓存 ── tools/diff-report.ps1 ──► 差异报告 (added / removed / changed)
        │                                          │
        │                                    有差异 → Issue（不自动覆盖人工译文）
        ▼
plugins/<addonId>/Localization/zh_CN.xaml  ← 人工校订，术语取自 glossary/
        │
        └─ tools/build-pext-patch.ps1 → 可回滚的覆盖包（覆盖前自动 .bak 备份）
```

## 目录结构

| 路径 | 说明 |
| --- | --- |
| `plugins/<addonId>/meta.json` | 上游坐标：`repo` + `tag` + `commit` + 语言文件相对路径 |
| `plugins/<addonId>/Localization/zh_CN.xaml` | 校订后的简体中文语言文件 |
| `glossary/zh_CN-terms.csv` | 全库统一术语表（唯一译名来源） |
| `tools/fetch-upstream.ps1` | 按锁定版本下载上游源码包并解出语言文件 |
| `tools/diff-report.ps1` | 上游语言文件 vs 本仓文件的 key 差异报告 |
| `tools/build-pext-patch.ps1` | 生成覆盖包并备份原文件 |
| `.github/workflows/sync.yml` | 每日比对上游，有变动自动开 Issue |

## 安装补丁（手工，推荐先备份）

1. 找到 Playnite 的扩展目录（安装版通常为 `<Playnite 安装目录>\Extensions`，便携版同目录）。
2. 进入目标插件目录，例如 `Extensions\\<AddonId>\\`。
3. 备份原 `Localization\\zh_CN.xaml`（脚本会自动生成 `.bak`）。
4. 用本仓对应文件覆盖。

或直接运行：

```powershell
.\tools\build-pext-patch.ps1 -AddonId <AddonId> -ExtensionsRoot "D:\Playnite\Extensions"
```

回滚：把同目录下的 `zh_CN.xaml.bak` 改回原名即可。

## 上游授权与免责

- 本仓**不包含**任何插件的二进制、`.pext` 安装包或源码主体，仅含语言文件与工具脚本。
- 语言文件版权归各上游作者；本仓改动以补丁形式提供，遵循上游各自的许可协议。
- 若上游作者不希望被收录，提 Issue 即可移除。
- 使用覆盖方式修改文件，Playnite 或插件更新后可能被还原，属预期行为。

## 已收录插件

| 插件 | AddonId | 上游基准 | 状态 | 说明 |
| --- | --- | --- | --- | --- |
| Steam Search | `SteamSearch_78c7912a` | 2026.12.03_a9425d91 / v1.12 | reviewed | 上游 15 个 key 中 3 个未翻译，已补齐；统一「在网页中打开」 |
| Steam Wishlist Discount Notifier | `SteamWishlistDiscountNotifier_d5825a82` | 2026.12.03_a9425d91 / v1.42 | reviewed | 上游 64 个 key 中 23 个未翻译，已补齐；修正「在网络打开」「日期已添加」「总体评论」等误译 |
| Xbox Metadata | `XboxMetadata_7a663fbb` | 2026.12.03_a9425d91 / v1.5 | reviewed | 上游 zh_CN 全部为英文（11/11），本条目为完整译文 |

状态含义：`seed` 原样收录基线，`reviewed` 已按术语表校订，`stale` 上游已更新待同步。

## 术语表优先

任何译名冲突以 `glossary/zh_CN-terms.csv` 为准。新增术语请先改术语表，再改语言文件，避免各插件各自为政。

## 参与

见 `plugins/README.md` 的 `meta.json` 规范。提交前请跑一次 `tools/diff-report.ps1`，确认没有把上游新增 key 漏掉。
