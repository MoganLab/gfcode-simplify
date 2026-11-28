;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

;; CLI --simplify 执行流程，行为对齐 pi-extensions/packages/pi-simplify
;; 的 simplify-command.ts：收集变更 → 构建 apply prompt → 交给带全部
;; 工具的会话执行（读代码、在变更行内修改、跑测试、出总结）。
;; 无只读模式、无 JSON suggestions。
;; 与 TS 的唯一行为差异：默认 verbose 实时事件输出（gfcode CLI 约定）。
(define-library (gfcode simplify modes)
  (import (scheme base)
    (scheme write)
    (liii string)
    (liii list)
    (liii pi code cli args)
    (liii pi code cli args query)
    (liii pi code modes output)
    (liii pi code modes flow)
    (liii pi code modes verbose)
    (gfcode simplify ranges)
    (gfcode simplify prompt)
  ) ;import
  (export run-simplify-flow pi-simplify-no-files-message)
  (begin

    (define pi-simplify-no-files-message
      "No changed files found. Specify file paths or make some changes first."
    ) ;define

    ;; 结算透传：请求失败/截断报错，否则打印最终 assistant 总结。
    (define (%print-simplify-result res-msgs)
      (handle-print-result (pi-last-message res-msgs))
    ) ;define

    (define (%collect parsed cfg)
      ;; 裸路径进入 'messages，@file 进入 'file-args（宿主已剥掉 @）。
      ;; 两者都作为显式文件列表，与 code-review 的约定一致。
      (let ((file-args (append (pi-args-ref parsed 'file-args '()) (pi-args-ref parsed 'messages '()))
            ) ;file-args
           ) ;
        (pi-collect-simplify-files
          :ref     (or (pi-args-ref parsed 'review-ref) "HEAD")
          :staged  (pi-args-ref parsed 'staged)
          :full    (pi-args-ref parsed 'full)
          :files   (and (pair? file-args) file-args)
          :timeout (pi-resolve-timeout parsed cfg)
        ) ;pi-collect-simplify-files
      ) ;let
    ) ;define

    ;; --simplify 默认 verbose：未显式 --mode 时用 verbose 实时
    ;; 事件输出；显式 --mode text（宿主映射为 'print）静默出总结。
    (define (%effective-mode parsed mode)
      (if (eq? mode 'json)
        'json
        (if (or (pi-args-ref parsed 'mode) (pi-args-ref parsed 'print)) 'print 'verbose)
      ) ;if
    ) ;define

    ;; 带全部工具与默认 system prompt 执行（对齐 TS：simplify 即应用修改）。
    (define (%run-simplify parsed cfg mode files)
      (let* ((prompt (pi-build-simplify-prompt files))
             (vmode (%effective-mode parsed mode))
            ) ;
        (cond ((eq? vmode 'json)
               (run-session-flow parsed cfg prompt emit-json-event (lambda _ 0))
              ) ;
              ((eq? vmode 'verbose)
               (run-session-flow parsed
                 cfg
                 prompt
                 (make-verbose-emitter)
                 %print-simplify-result
               ) ;run-session-flow
              ) ;
              (else (run-session-flow parsed cfg prompt #f %print-simplify-result))
        ) ;cond
      ) ;let*
    ) ;define

    (define (run-simplify-flow parsed cfg mode)
      (let* ((collected (%collect parsed cfg))
             (paths (cdr (assoc 'paths collected)))
             (files (cdr (assoc 'files collected)))
            ) ;
        (if (null? paths)
          (begin
            (if (eq? mode 'json)
              (display-stderr pi-simplify-no-files-message)
              (begin
                (display pi-simplify-no-files-message)
                (newline)
              ) ;begin
            ) ;if
            0
          ) ;begin
          (%run-simplify parsed cfg mode files)
        ) ;if
      ) ;let*
    ) ;define

  ) ;begin
) ;define-library
