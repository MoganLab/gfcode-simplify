# (gfcode simplify command) 模块函数分类索引

`(gfcode simplify command)` 提供 TUI `/simplify` 命令入口（对齐
pi-extensions/packages/pi-simplify 的 simplify-command.ts）。

使用时导入：

```scheme
(import (gfcode simplify command))
```

## 查看函数文档

使用以下命令查看函数文档和测试用例：

```bash
gf doc pi-parse-simplify-args
gf doc pi-simplify-command
```

## 函数分类索引

### 参数解析
- `pi-parse-simplify-args` - 解析命令参数（--staged / --full / --ref=<v> / 文件路径）

### 命令 handler
- `pi-simplify-command` - 收集变更并返回带工具的会话请求（或 no-files）