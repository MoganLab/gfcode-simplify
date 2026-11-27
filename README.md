# gfcode-simplify

Pi coding agent 的代码简化（simplify）**外部插件**（Goldfish Scheme 实现），
从 [gfcode](https://github.com/MoganLab/gfcode) 内置插件迁出，独立开发维护。

## 模块

模块统一组织在 `(gfcode simplify ...)` 命名空间下：

- `(gfcode simplify index)` — 扩展入口：注册 `--simplify` / `--apply` flags、
  `/simplify` 命令、参数校验器与 simplify flow
- `(gfcode simplify modes)` — simplify 运行流程
- `(gfcode simplify ranges)` — 变更文件与 diff 范围收集
- `(gfcode simplify scope)` — 审查范围行构建与格式化
- `(gfcode simplify prompt)` — 审查/应用提示词构建
- `(gfcode simplify parse)` — 建议 JSON 解析与记录类型
- `(gfcode simplify format)` — 建议结果展示格式化

## 外部插件包契约

本仓库是标准多文件扩展包，由宿主 pi（`gf pi`）在运行时发现并加载：

- 入口：`gfcode/simplify/index.scm`，导出 `(extension api . opt-context)` 工厂
- 宿主提供 `(liii pi code ...)` / `(liii pi agent ...)` / `(liii pi ai ...)` 库；
  本仓库只自带 `(gfcode simplify ...)` 子库
- 加载时宿主把包 root 加入 `*load-path*`，子库 import 由包内解析

## 安装（开发联调）

用 `gf pi link` 把本仓库链接到扩展发现目录（Windows 用 junction，免管理员）：

```bash
gf pi link ~/git/gfcode-simplify              # 用户级：~/.gf/gfcode/simplify
gf pi link --local ~/git/gfcode-simplify      # 项目级：{cwd}/.gf/gfcode/simplify
```

链接后 `gf pi` 启动即自动发现并注册 `--simplify` / `--apply` / `/simplify`。
改源码即时生效，无需重新安装。目标已存在时命令报错，先手动移除旧链接。

> 注：`gf pi link` 需要包含该命令的 gfcode 构建（开发模式下在 gfcode 仓内运行
> `gf pi` 即用工作树源码）。旧版本可手动建链接：
>
> ```cmd
> cmd /c mklink /J "%USERPROFILE%\.gf\gfcode\simplify" "%USERPROFILE%\git\gfcode-simplify\gfcode\simplify"
> ```

## 目录结构

```
gfcode/simplify/          插件源码（多文件扩展包）
tests/gfcode/simplify/    单元测试（与 gfcode 主仓插件测试布局一致）
tests/fixtures/simplify/  测试 fixtures
verify-registration.scm   注册闭环验证脚本
plan.md                   外部插件化改造规划
```

## 测试

`gfproject.json` 声明了 host 域（`../gfcode/code|agent|ai`），约定 gfcode 主仓
与本仓库同级摆放（`~/git/gfcode`、`~/git/gfcode-simplify`），测试即可独立运行：

```bash
gf test tests/gfcode
```

注册闭环验证（在 gfcode 仓内，验证插件能被发现、加载并注册全部扩展项）：

```bash
cd ~/git/gfcode
gf -I code ~/git/gfcode-simplify/verify-registration.scm
```

## 检查与格式化

```bash
gf check
gf fmt
```
