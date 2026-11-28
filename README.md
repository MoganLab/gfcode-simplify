# gfcode-simplify

Pi coding agent 的代码简化（simplify）**外部插件**（Goldfish Scheme 实现），
行为对齐 [pi-extensions/packages/pi-simplify](https://github.com/MattDevy/pi-extensions/tree/main/packages/pi-simplify)
（TypeScript 参照实现）。

simplify 即**应用修改**：收集最近变更的文件与行范围，交给带全部工具的
agent 在变更行内做保持行为的简化（消除冗余、改善命名、降低复杂度），
逐文件修改、跑测试验证、输出总结。无只读建议模式。

与 TS 的行为差异：CLI 默认采用 verbose 实时事件输出（gfcode CLI 约定）；
新增 `--full` 选项（TS 无）：忽略 git 历史，整文件在简化范围内。

## 用法

### CLI

```bash
gf pi --simplify                          # 简化所有未提交变更
gf pi --simplify --staged                 # 只看已暂存变更
gf pi --simplify --ref main               # 与指定 ref 比较（默认 HEAD）
gf pi --simplify src/foo.ts src/bar.ts    # 指定文件
gf pi --simplify --full src/foo.ts        # 整文件简化，不管 git 历史（需显式文件）
gf pi --simplify --mode json              # JSON 事件流
gf pi --simplify --mode text              # 静默，只出最终总结
```

默认 verbose：实时展示 turn/思考/工具事件，结束后打印总结。
无变更文件时提示 "No changed files found. Specify file paths or make some changes first."。
`--simplify` 与 `--code-review` 互斥。

### TUI

```
/simplify                                 # 简化所有未提交变更
/simplify --staged                        # 只看已暂存变更
/simplify --ref=main                      # 与指定 ref 比较（仅 = 形式）
/simplify src/foo.ts src/bar.ts           # 指定文件
/simplify --full src/foo.ts               # 整文件简化，不管 git 历史（需显式文件）
```

注入当前会话执行，agent 可读周边代码作上下文，但编辑严格限制在变更行
范围内；新增文件整个在范围内。值得做但越界的简化会写进总结。
`--full` 时不跑任何 git 命令，指定文件全部标 `(full file in scope)`，
prompt 改用全文件措辞；未指定文件时 CLI 报错（TUI 退回常规 diff 收集）。

## 模块

模块统一组织在 `(gfcode simplify ...)` 命名空间下：

- `(gfcode simplify index)` — 扩展入口：注册 `--simplify` flag、
  `/simplify` 命令、参数校验器与 CLI flow
- `(gfcode simplify command)` — TUI 命令入口：参数解析与 handler
- `(gfcode simplify modes)` — CLI 执行流程（默认 verbose）
- `(gfcode simplify ranges)` — 变更文件与 diff 行范围收集
- `(gfcode simplify scope)` — scope 文件列表行构建与格式化
- `(gfcode simplify prompt)` — 简化提示词构建（apply 语义，纯 scope 列表）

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

链接后 `gf pi` 启动即自动发现并注册 `--simplify` / `/simplify`。
改源码即时生效，无需重新安装。目标已存在时命令报错，先手动移除旧链接。

> 注：旧版本可手动建链接：
>
> ```cmd
> cmd /c mklink /J "%USERPROFILE%\.gf\gfcode\simplify" "%USERPROFILE%\git\gfcode-simplify\gfcode\simplify"
> ```

## 测试

`gfproject.json` 声明了 host 域（`../gfcode/code|agent|ai`），约定 gfcode 主仓
与本仓库同级摆放（`~/git/gfcode`、`~/git/gfcode-simplify`），测试即可独立运行：

```bash
gf test tests/gfcode
```

## 检查与格式化

```bash
gf check
gf fmt
```