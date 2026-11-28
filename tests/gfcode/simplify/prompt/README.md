# (gfcode simplify prompt) 模块函数分类索引

`(gfcode simplify prompt)` 提供代码简化提示词构建能力（对齐
pi-extensions/packages/pi-simplify 的 prompt-builder.ts）：唯一一份
apply 语义提示词，只含 scope 文件列表，不嵌入代码内容。

使用时导入：

```scheme
(import (gfcode simplify prompt))
```

## 查看函数文档

使用以下命令查看函数文档和测试用例：

```bash
gf doc pi-build-simplify-prompt
```

## 函数分类索引

### 提示词构建
- `pi-build-simplify-prompt` - 构建代码简化提示词（apply 语义，纯 scope 列表）