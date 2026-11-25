# gfcode-simplify

Pi coding agent 的代码简化（simplify）插件，从 [gfcode](https://github.com/MoganLab/gfcode)
内置插件迁出，独立维护。

模块统一组织在 `(gfcode simplify ...)` 命名空间下：

- `(gfcode simplify index)` — 扩展入口：注册 `--simplify` / `--apply` flags、
  `/simplify` 命令、参数校验器与 simplify flow
- `(gfcode simplify modes)` — simplify 运行流程
- `(gfcode simplify ranges)` — 变更文件与 diff 范围收集
- `(gfcode simplify scope)` — 审查范围行构建与格式化
- `(gfcode simplify prompt)` — 审查/应用提示词构建
- `(gfcode simplify parse)` — 建议 JSON 解析与记录类型
- `(gfcode simplify format)` — 建议结果展示格式化

> 注：本插件依赖 gfcode 主仓的 `(liii pi code ...)` / `(liii pi agent ...)` 库，
> 独立运行方式待后续接入，目前仅保证代码与单元测试的迁移维护。

## 目录结构

```
gfcode/simplify/          源码（含 resources 无）
tests/gfcode/simplify/    单元测试（与 gfcode 主仓插件测试布局一致）
tests/fixtures/simplify/  测试 fixtures
```

## 测试

```bash
gf test tests/gfcode
```

## 格式化

```bash
gf fmt
gf fmt --check
```
