;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

;; 简化提示词，逐段对齐 pi-extensions/packages/pi-simplify 的
;; prompt-builder.ts：唯一一份 apply 语义 prompt，只含 scope 文件
;; 列表（路径+行号），不嵌入任何代码内容——agent 自己用工具读。
(define-library (gfcode simplify prompt)
  (import (scheme base) (liii string) (liii list) (gfcode simplify scope))
  (export pi-build-simplify-prompt)
  (begin

    (define (pi-build-simplify-prompt files)
      (string-append "Review the following recently changed files and apply simplification improvements.\n"
        "\n"
        "## Principles\n"
        "\n"
        "- **Preserve functionality**: Never change what the code does. All existing tests must continue to pass.\n"
        "- **Apply project standards**: Follow any conventions from CLAUDE.md or AGENTS.md in this project.\n"
        "- **Enhance clarity**: Reduce unnecessary complexity and nesting, eliminate redundant code and abstractions, improve variable and function names, and consolidate related logic. Keep valuable comments that explain design rationale, business rules, non-obvious behaviour, or intent. Remove only truly redundant noise, such as `// increment i` above `i++`. Avoid nested ternary operators: prefer switch statements or if/else chains for multiple conditions.\n"
        "- **Maintain balance**: Do not over-simplify. Avoid overly clever solutions that are hard to understand. Do not combine too many concerns into single functions. Do not remove helpful abstractions. Prioritize readability over fewer lines.\n"
        "\n"
        "## Scope\n"
        "\n"
        "Only review and modify the changed lines listed below. Changed line numbers refer to\n"
        "the current file contents. You may read surrounding code for context, but must not\n"
        "edit it. For added files, the entire file is considered changed.\n"
        (pi-build-scope-lines files)
        "\n"
        "\n"
        "## Process\n"
        "\n"
        "1. Read each file listed above and inspect its changed lines\n"
        "2. Identify concrete improvements within those lines (dead code, unclear names, redundant logic, inconsistent patterns)\n"
        "3. Apply changes one file at a time, keeping every edit within the listed line ranges\n"
        "4. After all changes, run existing tests to verify nothing is broken\n"
        "5. Summarize what you changed and why\n"
        "\n"
        "Do NOT add new features, change public APIs, or refactor code outside the listed\n"
        "line ranges. If a worthwhile simplification would require editing unchanged code,\n"
        "leave it alone and mention it in the summary instead."
      ) ;string-append
    ) ;define

  ) ;begin
) ;define-library
