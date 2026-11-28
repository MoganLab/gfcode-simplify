;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

(define-library (gfcode simplify modes)
  (import (scheme base)
    (scheme write)
    (liii string)
    (liii list)
    (liii pi code cli args)
    (liii pi code cli args query)
    (liii pi code config query)
    (liii pi code modes output)
    (liii pi code modes flow)
    (gfcode simplify ranges)
    (gfcode simplify prompt)
    (gfcode simplify parse)
    (gfcode simplify format)
  ) ;import
  (export run-simplify-flow)
  (begin

    (define %simplify-system-prompt
      "You are a code simplifier operating inside pi. You have no tools: do not call, request, or simulate tool calls. All relevant code excerpts are provided in the user message. Return only the JSON suggestions object requested there."
    ) ;define

    ;; parsed / cfg 是宿主记录类型（pi-cli-args / pi-config），
    ;; 必须用 pi-args-set / pi-cfg-set 修改，不能当 alist 做 cons/filter。
    (define (%simplify-parsed parsed)
      (if (pi-args-ref parsed 'system-prompt)
        parsed
        (pi-args-set parsed 'system-prompt %simplify-system-prompt)
      ) ;if
    ) ;define

    (define (%simplify-config cfg)
      (pi-cfg-set cfg 'tools '())
    ) ;define

    ;; 消息字段/文本提取直接用宿主 (liii pi code modes output) 的
    ;; pi-message-field / pi-last-assistant-text / pi-last-message，
    ;; 它们同时支持记录类型与 JSON alist 消息。
    (define (%request-failure res-msgs)
      (let* ((last-msg (pi-last-message res-msgs))
             (stop-reason (pi-message-field last-msg "stopReason" #f))
             (err-msg (pi-message-field last-msg "errorMessage" #f))
            ) ;
        (cond
         ((or (equal? stop-reason "error") (equal? stop-reason "aborted"))
          (display-stderr (or err-msg (string-append "Request " stop-reason)))
          1
         ) ;
         ((equal? stop-reason "length")
          (display-stderr "Response was truncated: the model reached its output token limit."
          ) ;display-stderr
          1
         ) ;
         (else #f)
        ) ;cond
      ) ;let*
    ) ;define

    (define (%print-simplify-result res-msgs)
      (let ((failure (%request-failure res-msgs)))
        (if failure
          failure
          (let ((suggestions (pi-parse-simplify-suggestions (pi-last-assistant-text res-msgs)))
               ) ;
            (display (pi-format-simplify-suggestions suggestions))
            (newline)
            0
          ) ;let
        ) ;if
      ) ;let
    ) ;define

    (define (%print-apply-result res-msgs)
      (let ((failure (%request-failure res-msgs)))
        (if failure failure (handle-print-result (pi-last-message res-msgs)))
      ) ;let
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
          :files   (and (pair? file-args) file-args)
          :timeout (pi-resolve-timeout parsed cfg)
        ) ;pi-collect-simplify-files
      ) ;let
    ) ;define

    (define (%run-read-only parsed cfg mode files)
      (let* ((prompt (pi-build-simplify-prompt files)) (rcfg (%simplify-config cfg)))
        (if (eq? mode 'json)
          (run-session-flow (%simplify-parsed parsed)
            rcfg
            prompt
            emit-json-event
            (lambda _ 0)
          ) ;run-session-flow
          (run-session-flow (%simplify-parsed parsed)
            rcfg
            prompt
            #f
            %print-simplify-result
          ) ;run-session-flow
        ) ;if
      ) ;let*
    ) ;define

    (define (%run-apply parsed cfg mode files)
      (let ((prompt (pi-build-simplify-apply-prompt files)))
        (if (eq? mode 'json)
          (run-session-flow parsed cfg prompt emit-json-event (lambda _ 0))
          (run-session-flow parsed cfg prompt #f %print-apply-result)
        ) ;if
      ) ;let
    ) ;define

    (define (run-simplify-flow parsed cfg mode)
      (let* ((collected (%collect parsed cfg))
             (paths (cdr (assoc 'paths collected)))
             (files (cdr (assoc 'files collected)))
             (notice (cdr (assoc 'message collected)))
            ) ;
        (if (null? paths)
          (let ((msg "No changed files found. Specify file paths or make some changes first."))
            (if (eq? mode 'json) (display-stderr msg) (begin (display msg) (newline)))
            0
          ) ;let
          (begin
            (when notice
              (display-stderr notice)
            ) ;when
            (if (pi-args-ref parsed 'apply)
              (%run-apply parsed cfg mode files)
              (%run-read-only parsed cfg mode files)
            ) ;if
          ) ;begin
        ) ;if
      ) ;let*
    ) ;define

  ) ;begin
) ;define-library
