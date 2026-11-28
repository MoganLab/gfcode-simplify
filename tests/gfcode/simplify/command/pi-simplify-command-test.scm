;; pi-simplify-command
;; /simplify 命令 handler（对齐 pi-simplify simplify-command.ts）：
;; 收集变更 → 空则 review-no-files → 否则返回带工具的会话请求。
;;
;; 语法
;; ----
;; (pi-simplify-command args ctx [collect])
;;
;; 参数
;; ----
;; args : string?
;; 命令参数字符串（--staged / --ref=<v> / 文件路径）。
;;
;; ctx : list?
;; 命令上下文 alist，'config 为会话配置。
;;
;; collect : procedure?（可选）
;; 收集函数注入，默认 pi-collect-simplify-files；测试可注入桩。
;;
;; 返回值
;; ----
;; review-no-files? 或 review-session-request?
;; 无变更文件时返回 no-files（文案同 TS）；否则返回会话请求：
;; prompt 为 apply 提示词、config 原样（保留全部工具）、结算透传。

(import (liii check)
  (liii string)
  (liii pi code core extension-result)
  (gfcode simplify command)
) ;import

(check-set-mode! 'report-failed)

(define (fake-collect paths files)
  (lambda opts (list (cons 'paths paths) (cons 'files files) (cons 'message #f)))
) ;define

(define sample-files
  (list (list (cons 'path "src/foo.ts")
          (cons 'status "modified")
          (cons 'ranges '())
          (cons 'ranges-available? #t)
        ) ;list
  ) ;list
) ;define

;; 1. 有变更文件 → 会话请求：prompt 含文件与 apply 语义，config 原样
(let* ((cfg '((tools "read" "edit" "bash")))
       (ctx (list (cons 'config cfg)))
       (result (pi-simplify-command "" ctx (fake-collect '("src/foo.ts") sample-files))
       ) ;result
      ) ;
  (check-true (review-session-request? result))
  (check-true (string-contains? (review-session-request-prompt result) "src/foo.ts")
  ) ;check-true
  (check-true (string-contains? (review-session-request-prompt result)
                "apply simplification improvements"
              ) ;string-contains?
  ) ;check-true
  (check (review-session-request-config result) => cfg)
  (check (review-session-request-paths result) => '("src/foo.ts"))
  ;; 结算透传：消息原样返回
  (check ((review-session-request-on-finish result) '(m1 m2)) => '(m1 m2))
  ;; 不做只读隔离、无降级重试
  (check (review-session-request-run-isolated result) => #f)
) ;let*

;; 2. 无变更文件 → no-files，文案同 TS
(let ((result (pi-simplify-command "" '() (fake-collect '() '()))))
  (check-true (review-no-files? result))
  (check (review-no-files-message result)
    =>
    "No changed files found. Specify file paths or make some changes first."
  ) ;check
) ;let

;; 3. 参数透传给收集函数（--staged / --ref= / 显式文件）
(let* ((seen (vector #f))
       (collect (lambda opts
                  (vector-set! seen 0 opts)
                  (list (cons 'paths '()) (cons 'files '()) (cons 'message #f))
                ) ;lambda
       ) ;collect
      ) ;
  (pi-simplify-command "--staged --ref=main src/a.ts" '() collect)
  (let ((opts (vector-ref seen 0)))
    (check (cdr (member :ref opts))
      =>
      '("main" :staged #t :full #f :files ("src/a.ts"))
    ) ;check
  ) ;let
) ;let*

;; 3b. --full 透传给收集函数（本仓库扩展）
(let* ((seen (vector #f))
       (collect
         (lambda opts
           (vector-set! seen 0 opts)
           (list (cons 'paths '("src/a.ts")) (cons 'files sample-files) (cons 'message #f))
         ) ;lambda
       ) ;collect
      ) ;
  (pi-simplify-command "--full src/a.ts" '() collect)
  (let ((opts (vector-ref seen 0)))
    (check (cdr (member :full opts)) => '(#t :files ("src/a.ts")))
  ) ;let
) ;let*

(check-report)
