;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

;; TUI /simplify 命令入口，对齐 pi-extensions/packages/pi-simplify 的
;; simplify-command.ts：parseArgs → getChangedFiles → 空则 notify，
;; 否则把 buildSimplifyPrompt 交给带全部工具的当前会话执行
;; （TS sendUserMessage followUp 的宿主映射：review-session-request）。
(define-library (gfcode simplify command)
  (import (scheme base)
    (liii string)
    (liii list)
    (liii pi code cli args query)
    (liii pi code core extension-result)
    (gfcode simplify ranges)
    (gfcode simplify prompt)
    (gfcode simplify modes)
  ) ;import
  (export pi-parse-simplify-args pi-simplify-command)
  (begin

    ;; TS parseArgs：空白分词；--staged；--ref=<value>（仅 = 形式）；
    ;; 其余 token 一律视为文件路径（含未知 flag，不报错）。
    ;; 本仓库扩展：--full 忽略 git 历史，显式文件整文件在范围内。
    (define (pi-parse-simplify-args text)
      (let loop
        ((tokens (if (string-null? (string-trim-both text)) '() (string-tokenize text)))
         (files '())
         (ref "HEAD")
         (staged #f)
         (full #f)
        ) ;
        (if (null? tokens)
          (list (cons 'files (reverse files))
            (cons 'ref ref)
            (cons 'staged staged)
            (cons 'full full)
          ) ;list
          (let ((token (car tokens)) (rest (cdr tokens)))
            (cond ((string=? token "--staged") (loop rest files ref #t full))
                  ((string=? token "--full") (loop rest files ref staged #t))
                  ((string-starts? token "--ref=")
                   (loop rest files (substring token 6 (string-length token)) staged full)
                  ) ;
                  (else (loop rest (cons token files) ref staged full))
            ) ;cond
          ) ;let
        ) ;if
      ) ;let
    ) ;define

    ;; 透传结算：会话消息原样返回，worker 不做只读限制、不降级重试。
    (define (%passthrough msgs)
      msgs
    ) ;define

    (define* (pi-simplify-command args ctx (collect pi-collect-simplify-files))
      (let* ((options (pi-parse-simplify-args args))
             (files-opt (cdr (assoc 'files options)))
             (config (cdr (or (assoc 'config ctx) '(#f))))
             (collected (collect
                          :ref    (cdr (assoc 'ref options))
                          :staged (cdr (assoc 'staged options))
                          :full   (cdr (assoc 'full options))
                          :files  (and (pair? files-opt) files-opt)
                        ) ;collect
             ) ;collected
             (paths (cdr (assoc 'paths collected)))
             (files (cdr (assoc 'files collected)))
            ) ;
        (if (null? paths)
          (make-review-no-files pi-simplify-no-files-message #f)
          ;; parsed 保留全部工具与默认 system prompt；会话在当前
          ;; session 文件上运行，事件走 TUI 实时渲染。
          (make-review-session-request (list (cons 'no-auto-compact #t))
            config
            (pi-build-simplify-prompt files)
            %passthrough
            #f
            #f
            files
            paths
          ) ;make-review-session-request
        ) ;if
      ) ;let*
    ) ;define*

  ) ;begin
) ;define-library
