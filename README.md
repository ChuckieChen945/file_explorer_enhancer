# File Explorer Enhancer

个人使用的基于 AutoHotkey v2 的 Windows 实用工具：管理 OneCommander 和 Edge 窗口，并通过本机 DLX 将混合中英文文本翻译成英文。

## 运行要求

- Windows、AutoHotkey v2
- 本机 DLX 服务，默认接口为 `http://127.0.0.1:1188/translate`

用 AutoHotkey v2 运行 `enhancer.ahk`。它仍是项目唯一入口，功能代码拆分在 `src\`。默认使用 `Win+Z` 切换 Edge 窗口。

## Caps Lock 翻译

在任意支持标准剪贴板快捷键的文本输入框中按 **Caps Lock**：

1. 有选区时复制选区；没有选区时在当前输入框执行 `Ctrl+A` 并复制全部文本。
2. 将内容发送到配置的本机 DLX 接口，自动检测源语言并翻译为英文。
3. 成功后用译文替换选区，通常可以用宿主应用的 `Ctrl+Z` 撤回。
4. 原文、译文分别追加到 `english_learning\<年份>\` 中对应日期的 `.original.yaml` 和 `.translated.yaml` 文件。

操作结束后恢复原剪贴板内容。接口失败、空译文或记录写入失败时不会替换输入文本，并会显示托盘提示；详情写入 `debug.log`。为符合 DLX 匿名请求的 1500 UTF-16 字符上限，长文本会按段落/标点拆成不超过 1400 字符的请求块。

此功能依赖当前控件支持 `Ctrl+C`、`Ctrl+A` 和 `Ctrl+V`。非文本控件或不支持这些快捷键的应用无法翻译。

## 配置

编辑 `config.ini` 的 `[Settings]` 节。缺少的设置会在启动时补齐。

| 设置                 | 默认值                            | 说明                                                    |
| -------------------- | --------------------------------- | ------------------------------------------------------- |
| `OneCmdProcess`      | `onecommander.exe`                | OneCommander 进程名                                     |
| `QuickLookProcess`   | `QuickLook.exe`                   | QuickLook 预览窗口进程名；鼠标悬停时不隐藏 OneCommander |
| `EdgeProcess`        | `msedge.exe`                      | Edge 进程名                                             |
| `EdgeUrl`            | `https://claude.ai/new`           | 首次启动时打开的 URL                                    |
| `EdgeHotkey`         | `#z`                              | 切换 Edge 的 AutoHotkey 热键                            |
| `CheckInterval`      | `300`                             | 窗口/显示器检查间隔，单位毫秒                           |
| `StartupDelay`       | `2000`                            | 窗口初始化延迟，单位毫秒                                |
| `WindowReadyTimeout` | `10`                              | 查找窗口的超时，单位秒                                  |
| `TranslationTimeout` | `15000`                           | DLX 请求超时，单位毫秒                                  |
| `DlxUrl`             | `http://127.0.0.1:1188/translate` | 本地 DLX 接口地址                                       |
| `DlxToken`           | 空                                | 兼容受保护端点时使用的可选 Bearer token                 |
| `LogLevel`           | `INFO`                            | `ERROR`、`WARN`、`INFO` 或 `DEBUG`                      |
| `DebugMode`          | `false`                           | 启用调试日志和窗口状态提示                              |

OneCommander 侧栏及其 2 像素触发区始终跟随物理位置最靠左的已连接显示器，支持热插拔。旧的 `TargetMonitor` 设置会自动移除。脚本不会自动请求管理员权限；如果 OneCommander 以管理员身份运行，Windows 可能阻止非提权脚本控制它。

日志默认记录运行状态并按 2 MB 滚动，保留三个备份；日志不会写入待翻译文本。学习 YAML 文件会包含原文和译文，请勿提交敏感内容。

## 学习记录格式

每个日期文件由 `---` 分隔的 YAML 文档组成。原文和译文文件中的对应记录共享 `id`、时间戳和来源应用，字段沿用现有格式：`id`、`ts`、`app`、`text`，便于在 VS Code 中比较复习。

## 开发与验证

- `tests\DlxClientTests.ahk` 覆盖 JSON 编码/解码、响应校验、UTF-16 安全分块、成对 YAML 写入及配置迁移。
- 在测试脚本路径后传入 `integration`，可向配置的本机 DLX 发送一条无敏感内容的测试句。
- 使用 AutoHotkey v2 的 `/Validate` 参数检查脚本语法。
