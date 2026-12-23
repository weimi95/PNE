# plugins 目录规范

每个插件一个子目录，目录名 = Playnite 的 **AddonId**（扩展 GUID，见插件 `extension.yaml` 的 `Id` 字段）。

```
plugins/<AddonId>/
  meta.json                 上游坐标与同步信息
  Localization/zh_CN.xaml   校订后的语言文件
```

## meta.json

```json
{
  "addonId": "b7c2b8f0-0000-0000-0000-000000000000",
  "name": "Example Metadata",
  "author": "someone",
  "upstream": {
    "repo": "owner/repo",
    "tag": "1.2.3",
    "commit": "0123456789abcdef0123456789abcdef01234567",
    "path": "source/Metadata/Example/Localization/zh_CN.xaml"
  },
  "pne": {
    "status": "reviewed",
    "baseVersion": "1.2.3",
    "lastSynced": "2026-12-23",
    "note": "校订术语 12 处，补齐新增 key 5 个"
  }
}
```

字段约定：

| 字段 | 说明 |
| --- | --- |
| `addonId` | 必须与插件 `extension.yaml` 的 `Id` 一致 |
| `upstream.repo` | `owner/repo`，公开仓库 |
| `upstream.tag` | 锁定版本标签，同步基线 |
| `upstream.commit` | 锁定提交，防止 tag 被移动 |
| `upstream.path` | 语言文件在上游仓库中的相对路径 |
| `pne.status` | `seed`（仅原样收录）/ `reviewed`（已校订）/ `stale`（上游已更新待同步） |

## 收录标准

1. 上游必须公开可访问，语言文件为 `xaml` 资源字典格式。
2. 不改动 key 名，只改 value。
3. 新增 key 必须在上游存在（禁止自造 key，否则插件加载时可能报错）。
4. 译名必须与 `glossary/zh_CN-terms.csv` 一致；术语表没有的，先补术语表再落文件。

`_template/` 为示例，不参与构建。
