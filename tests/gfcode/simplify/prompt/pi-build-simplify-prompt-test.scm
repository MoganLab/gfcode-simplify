;; pi-build-simplify-prompt
;; 构建代码简化提示词（对齐 pi-simplify prompt-builder.ts，apply 语义）。
;;
;; 语法
;; ----
;; (pi-build-simplify-prompt files)
;;
;; 参数
;; ----
;; files : list?
;; 变更文件列表，每项含 path/status/ranges/ranges-available?。
;;
;; 返回值
;; ----
;; string?
;; 提示词文本：四原则 + Scope 文件列表 + Process 5 步 + Do NOT 段。
;; 不嵌入任何代码内容（agent 用工具自行读取）。
;; 含 --full 文件（status "full"，本仓库扩展）时改用全文件措辞。

(import (liii check) (liii string) (gfcode simplify prompt))

(check-set-mode! 'report-failed)

(define (file path status ranges available?)
  (list (cons 'path path)
    (cons 'status status)
    (cons 'ranges ranges)
    (cons 'ranges-available? available?)
  ) ;list
) ;define

;; 四原则 + Scope + Process + Do NOT；只含文件列表，不嵌代码。
(let* ((files
         (list
           (file "src/foo.ts" "modified" '(((start . 2) (end . 3))) #t)
           (file "src/bar.ts" "added" #f #t)
         ) ;list
       ) ;files
       (p (pi-build-simplify-prompt files))
      ) ;
  ;; 开头即 apply 语义
  (check-true (string-contains? p
                "Review the following recently changed files and apply simplification improvements."
              ) ;string-contains?
  ) ;check-true
  ;; 四原则
  (check-true (string-contains? p "**Preserve functionality**"))
  (check-true (string-contains? p "**Apply project standards**"))
  (check-true (string-contains? p "**Enhance clarity**"))
  (check-true (string-contains? p "**Maintain balance**"))
  ;; clarity 条示例与 ternary 建议（TS 文案）
  (check-true (string-contains? p "`// increment i` above `i++`"))
  (check-true (string-contains? p "prefer switch statements or if/else chains"))
  ;; 保留有价值注释 / 项目规范 / 平衡
  (check-true (string-contains? p "Keep valuable comments"))
  (check-true (string-contains? p "design rationale"))
  (check-true (string-contains? p "business rules"))
  (check-true (string-contains? p "non-obvious behaviour"))
  (check-true (string-contains? p "CLAUDE.md or AGENTS.md"))
  (check-true (string-contains? p "Do not over-simplify"))
  ;; Scope 措辞（TS 逐字）
  (check-true (string-contains? p "Only review and modify the changed lines listed below.")
  ) ;check-true
  (check-true (string-contains? p "You may read surrounding code for context, but must not")
  ) ;check-true
  (check-true (string-contains? p "For added files, the entire file is considered changed.")
  ) ;check-true
  (check-true (string-contains? p "- src/foo.ts (modified; changed lines: 2-3)"))
  (check-true (string-contains? p "- src/bar.ts (added; entire file is in scope)")
  ) ;check-true
  ;; Process 5 步
  (check-true (string-contains? p
                "1. Read each file listed above and inspect its changed lines"
              ) ;string-contains?
  ) ;check-true
  (check-true (string-contains? p "3. Apply changes one file at a time"))
  (check-true (string-contains? p "4. After all changes, run existing tests"))
  (check-true (string-contains? p "5. Summarize what you changed and why"))
  ;; Do NOT 段
  (check-true (string-contains? p "Do NOT add new features"))
  (check-true (string-contains? p "change public APIs"))
  (check-true (string-contains? p "outside the listed"))
  (check-true (string-contains? p "mention it in the summary instead"))
  ;; 无只读/JSON 契约、无代码嵌入、无 Outside scope 小节
  (check-false (string-contains? p "\"suggestions\":"))
  (check-false (string-contains? p "do not call or request any tools"))
  (check-false (string-contains? p "```"))
  (check-false (string-contains? p "Outside scope"))
) ;let*

;; 行范围格式：多区间逗号分隔，单行不带 -end
(let* ((files
         (list
           (file "src/Foo.java"
             "modified"
             '(((start . 100) (end . 120)) ((start . 150) (end . 150)))
             #t
           ) ;file
         ) ;list
       ) ;files
       (p (pi-build-simplify-prompt files))
      ) ;
  (check-true (string-contains? p "changed lines: 100-120, 150"))
) ;let*

;; 行范围不可用：不授予整文件范围，提示先看 git diff
(let* ((files (list (file "src/foo.ts" "modified" #f #f)))
       (p (pi-build-simplify-prompt files))
      ) ;
  (check-true (string-contains? p "changed lines unavailable"))
  (check-true (string-contains? p "inspect git diff before editing"))
) ;let*

;; 纯删除文件：deletions only
(let* ((files (list (file "src/foo.ts" "modified" '() #t)))
       (p (pi-build-simplify-prompt files))
      ) ;
  (check-true (string-contains? p "deletions only — no current lines to simplify")
  ) ;check-true
) ;let*

;; 单文件与空列表都能生成合法提示词
(let ((p (pi-build-simplify-prompt (list (file "src/only.ts" "modified" '() #t)))))
  (check-true (string-contains? p "src/only.ts"))
) ;let
(let ((p (pi-build-simplify-prompt '())))
  (check-true (string-contains? p "## Scope"))
  (check-true (string-contains? p "## Process"))
) ;let

;; --full（本仓库扩展）：全文件措辞，不再声称 "recently changed"
(let* ((files (list (file "src/big.ts" "full" #f #t)))
       (p (pi-build-simplify-prompt files))
      ) ;
  (check-true (string-contains? p
                "Review the following files and apply simplification improvements."
              ) ;string-contains?
  ) ;check-true
  (check-false (string-contains? p "recently changed"))
  (check-true (string-contains? p "- src/big.ts (full file in scope)"))
  (check-true (string-contains? p "regardless of git history"))
  (check-true (string-contains? p "staying within each file's listed scope"))
  ;; 原则与 Process 骨架保留
  (check-true (string-contains? p "**Preserve functionality**"))
  (check-true (string-contains? p "**Maintain balance**"))
  (check-true (string-contains? p "4. After all changes, run existing tests"))
  (check-true (string-contains? p "Do NOT add new features"))
  (check-false (string-contains? p "```"))
) ;let*

;; --full 与变更行文件混合：full 文件整文件，其余仍限变更行
(let* ((files
         (list (file "src/big.ts" "full" #f #t)
           (file "src/foo.ts" "modified" '(((start . 2) (end . 3))) #t)
         ) ;list
       ) ;files
       (p (pi-build-simplify-prompt files))
      ) ;
  (check-true (string-contains? p "- src/big.ts (full file in scope)"))
  (check-true (string-contains? p "- src/foo.ts (modified; changed lines: 2-3)"))
  (check-true (string-contains? p "only the\nlisted changed lines may be edited"))
) ;let*

(check-report)
