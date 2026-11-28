;; run-simplify-flow
;; 执行代码简化流程（对齐 pi-simplify simplify-command.ts）：
;; 收集变更 → apply prompt → 带全部工具的会话执行。无只读模式。
;;
;; 语法
;; ----
;; (run-simplify-flow parsed cfg mode)
;;
;; 参数
;; ----
;; parsed : pi-cli-args?
;; 命令行解析后的参数记录（也接受 alist）。
;;
;; cfg : pi-config?
;; 会话配置记录（也接受 alist）。
;;
;; mode : symbol?
;; 运行模式：'json / 'verbose / 'print。
;;
;; 返回值
;; ----
;; integer?
;; 退出状态码，0 表示正常完成；无变更文件时提示
;; pi-simplify-no-files-message 并返回 0。
;; 收集层的空结果/空 diff/fallback 行为由 ranges 测试覆盖；
;; 完整会话执行需要宿主配置与凭据，不在单测中驱动。

(import (liii base) (liii check) (gfcode simplify modes))

(check-set-mode! 'report-failed)

;; 1. 验证过程对象与参数数量
(check-true (procedure? run-simplify-flow))
(check (arity run-simplify-flow) => '(3 . 3))

(check-report)
