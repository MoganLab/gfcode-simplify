;; pi-parse-simplify-args
;; 解析 /simplify 命令参数（对齐 pi-simplify simplify-command.ts parseArgs）。
;;
;; 语法
;; ----
;; (pi-parse-simplify-args text)
;;
;; 参数
;; ----
;; text : string?
;; 命令参数字符串。
;;
;; 返回值
;; ----
;; list?
;; 含 files（文件路径列表）、ref（默认 "HEAD"）、staged（默认 #f）的
;; alist。--staged 置位；--ref=<value> 设置 ref（仅 = 形式）；其余
;; token 一律视为文件路径（含未知 flag，不报错）。

(import (liii check) (gfcode simplify command))

(check-set-mode! 'report-failed)

(define (field key al)
  (cdr (assoc key al))
) ;define

;; 空串 / 纯空白 → 默认值
(check (pi-parse-simplify-args "") => '((files) (ref . "HEAD") (staged . #f)))
(check (pi-parse-simplify-args "   ")
  =>
  '((files) (ref . "HEAD") (staged . #f))
) ;check

;; --staged
(check (pi-parse-simplify-args "--staged")
  =>
  '((files) (ref . "HEAD") (staged . #t))
) ;check

;; --ref=<value>
(check (pi-parse-simplify-args "--ref=main")
  =>
  '((files) (ref . "main") (staged . #f))
) ;check

;; 文件路径
(check (field 'files (pi-parse-simplify-args "src/a.ts src/b.ts"))
  =>
  '("src/a.ts" "src/b.ts")
) ;check

;; 混合 flag 与文件
(let ((r (pi-parse-simplify-args "--staged src/a.ts")))
  (check (field 'files r) => '("src/a.ts"))
  (check (field 'staged r) => #t)
) ;let
(let ((r (pi-parse-simplify-args "--ref=develop src/foo.ts")))
  (check (field 'files r) => '("src/foo.ts"))
  (check (field 'ref r) => "develop")
) ;let

;; 未知 flag 与无 = 的 --ref 按 TS 语义当作文件路径，不报错
(let ((r (pi-parse-simplify-args "--foo --ref main")))
  (check (field 'files r) => '("--foo" "--ref" "main"))
  (check (field 'ref r) => "HEAD")
) ;let

(check-report)
