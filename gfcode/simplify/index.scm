;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

(define-library (gfcode simplify index)
  (import (scheme base)
    (liii string)
    (liii pi code core extensions)
    (liii pi code cli args query)
    (gfcode simplify modes)
    (gfcode simplify command)
  ) ;import
  (export extension)
  (begin

    (define (extension api . opt-context)
      ;; 1. 注册 flags
      (register-flag! api
        (make-extension-flag-def "--simplify" "Simplify code" :key 'simplify)
      ) ;register-flag!
      ;; --full：忽略 git 历史，整文件在范围内（需显式文件，本仓库扩展）
      (register-flag! api
        (make-extension-flag-def "--full"
          "Simplify entire files regardless of git history (requires explicit file paths)"
          :key 'full
        ) ;make-extension-flag-def
      ) ;register-flag!

      ;; 2. 注册 commands（双名兼容宿主查找，帮助展示已去重）
      (for-each (lambda (n)
                  (register-command! api
                    (make-extension-command-def n
                      "Review recently changed code for clarity, consistency, and maintainability improvements"
                      pi-simplify-command
                      :params '()
                    ) ;make-extension-command-def
                  ) ;register-command!
                ) ;lambda
        '("/simplify" "simplify")
      ) ;for-each

      ;; 3. 注册 validator
      (register-validator! api
        (lambda (parsed . extra)
          (let ((simplify (pi-args-ref parsed 'simplify))
                (code-review (pi-args-ref parsed 'code-review))
               ) ;
            (when (and simplify code-review)
              (error 'pi-arg-error "--code-review and --simplify cannot be used together")
            ) ;when
            (when
              (and simplify
                (pi-args-ref parsed 'full)
                (null? (append (pi-args-ref parsed 'file-args '()) (pi-args-ref parsed 'messages '()))
                ) ;null?
              ) ;and
              (error 'pi-arg-error "--full requires explicit file paths")
            ) ;when
          ) ;let
        ) ;lambda
      ) ;register-validator!

      ;; 4. 注册 flow
      (register-flow! api
        (make-extension-flow-def 'simplify
          (lambda (p) (pi-args-ref p 'simplify))
          (lambda (parsed cfg mode initial-msg) (run-simplify-flow parsed cfg mode))
          :local?   #f
          :priority 10
        ) ;make-extension-flow-def
      ) ;register-flow!

      "simplify-loaded"
    ) ;define

  ) ;begin
) ;define-library
