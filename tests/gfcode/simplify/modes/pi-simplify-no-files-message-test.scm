;; pi-simplify-no-files-message
;; 无变更文件时的提示文案常量（与 pi-simplify simplify-command.ts 逐字一致）。
;;
;; 语法
;; ----
;; pi-simplify-no-files-message
;;
;; 参数
;; ----
;; 无（字符串常量绑定）。
;;
;; 返回值
;; ----
;; string?
;; "No changed files found. Specify file paths or make some changes first."

(import (liii check) (gfcode simplify modes))

(check-set-mode! 'report-failed)

(check-true (string? pi-simplify-no-files-message))
(check pi-simplify-no-files-message
  =>
  "No changed files found. Specify file paths or make some changes first."
) ;check

(check-report)
