;;
;; Copyright (C) 2026 The Goldfish Scheme Authors
;;
;; Licensed under the MIT License
;;

;; 变更文件与行范围收集，语义对齐 pi-extensions/packages/pi-simplify
;; 的 git-diff.ts：
;; - 显式文件全部标 modified，逐文件 diff；成功但空 → ranges '()
;;   （deletions only）；失败 → ranges #f（unavailable）
;; - 无显式文件：git diff --name-status <--cached|ref>，空/失败则
;;   fallback HEAD~1（行范围 diff 同样用 HEAD~1、忽略 staged）
;; - 不读文件内容、不做文件数截断（长文件由 agent 用 read 工具按需分页读）
;; - 本仓库扩展 :full：忽略 git 历史，显式文件全部标 full（整文件在范围
;;   内，不跑任何 git 命令）；无显式文件时退回常规 diff 收集
(define-library (gfcode simplify ranges)
  (import (scheme base)
    (scheme char)
    (liii string)
    (liii list)
    (liii pi code core tools read)
    (liii pi code core tools bash)
    (liii pi code utils git)
  ) ;import
  (export pi-parse-changed-ranges
    pi-diff-ranges-command
    pi-collect-simplify-files
  ) ;export
  (begin

    (define (%digit->number ch)
      (- (char->integer ch) (char->integer #\0))
    ) ;define

    (define (%parse-number text start end)
      (if (>= start end)
        #f
        (let loop
          ((i start) (acc 0))
          (if (>= i end)
            acc
            (let ((ch (string-ref text i)))
              (if (char-numeric? ch) (loop (+ i 1) (+ (* acc 10) (%digit->number ch))) #f)
            ) ;let
          ) ;if
        ) ;let
      ) ;if
    ) ;define

    (define (%parse-hunk-header line)
      (let* ((trimmed (string-trim-both line))
             (plus (and (string-starts? trimmed "@@") (string-index trimmed #\+)))
            ) ;
        (if (not plus)
          #f
          (let* ((rest (substring trimmed (+ plus 1) (string-length trimmed)))
                 (comma (string-index rest #\,))
                 (space (string-index rest char-whitespace?))
                 (start-end (if comma comma (if space space (string-length rest))))
                 (start (%parse-number rest 0 start-end))
                 (count-end (if space space (string-length rest)))
                 (count (if comma (%parse-number rest (+ comma 1) count-end) 1))
                ) ;
            (if (or (not start) (not count) (zero? count))
              #f
              (list (cons 'start start) (cons 'end (+ start (- count 1))))
            ) ;if
          ) ;let*
        ) ;if
      ) ;let*
    ) ;define

    (define (%merge-range acc range)
      (if (null? acc)
        (list range)
        (let* ((prev (car acc))
               (prev-start (cdr (assoc 'start prev)))
               (prev-end (cdr (assoc 'end prev)))
               (start (cdr (assoc 'start range)))
               (end (cdr (assoc 'end range)))
              ) ;
          (if (<= start (+ prev-end 1))
            (cons (list (cons 'start prev-start) (cons 'end (max prev-end end))) (cdr acc))
            (cons range acc)
          ) ;if
        ) ;let*
      ) ;if
    ) ;define

    (define (pi-parse-changed-ranges output)
      (reverse
        (fold
          (lambda (line acc)
            (let ((range (%parse-hunk-header line)))
              (if range (%merge-range acc range) acc)
            ) ;let
          ) ;lambda
          '()
          (string-split (or output "") "\n")
        ) ;fold
      ) ;reverse
    ) ;define

    (define (%safe-token? text)
      (string-every
        (lambda (ch)
          (or (char-alphabetic? ch)
            (char-numeric? ch)
            (memv ch '(#\. #\_ #\/ #\~ #\- #\^ #\@ #\+))
          ) ;or
        ) ;lambda
        text
      ) ;string-every
    ) ;define

    (define (%shell-quote text)
      (if (%safe-token? text)
        text
        (string-append "'" (string-replace text "'" "'\\''") "'")
      ) ;if
    ) ;define

    (define (pi-diff-ranges-command ref staged path)
      (string-append "git diff --unified=0 --no-ext-diff "
        (if (and staged (not (string=? ref "HEAD~1")))
          "--cached "
          (string-append (%shell-quote ref) " ")
        ) ;if
        "-- "
        (%shell-quote path)
      ) ;string-append
    ) ;define

    (define (%run-ranges runner command timeout)
      (catch #t
        (lambda ()
          (let-values (((text is-error?) (runner command timeout)))
            (cons text is-error?)
          ) ;let-values
        ) ;lambda
        (lambda _ (cons "" #t))
      ) ;catch
    ) ;define

    ;; added / full 文件不跑行范围 diff：整文件在范围内（ranges #f + available? #t）
    (define (%whole-file-record file-path status)
      (list (cons 'path file-path)
        (cons 'status status)
        (cons 'ranges #f)
        (cons 'ranges-available? #t)
      ) ;list
    ) ;define

    ;; full 文件（--full）复用同一记录形态：整文件在范围内，且不依赖 git
    (define (%range-record entry ref staged? runner timeout)
      (let* ((file-path (cdr (assoc 'path entry))) (status (cdr (assoc 'status entry))))
        (if (or (string=? status "added") (string=? status "full"))
          (%whole-file-record file-path status)
          (let* ((pair (%run-ranges runner (pi-diff-ranges-command ref staged? file-path) timeout)
                 ) ;pair
                 (ok? (not (cdr pair)))
                ) ;
            (list (cons 'path file-path)
              (cons 'status status)
              (cons 'ranges (and ok? (pi-parse-changed-ranges (car pair))))
              (cons 'ranges-available? ok?)
            ) ;list
          ) ;let*
        ) ;if
      ) ;let*
    ) ;define

    ;; 无显式文件时的收集：主 diff 成功且非空即用，否则 fallback HEAD~1。
    ;; 返回 (entries . source)，source 为 "diff" / "fallback" / #f。
    (define (%collect-diff-entries run ref staged timeout)
      (let* ((primary (%run-ranges run (pi-changed-files-command ref staged) timeout))
             (entries (and (not (cdr primary)) (pi-parse-changed-files (car primary))))
            ) ;
        (if (and entries (pair? entries))
          (cons entries "diff")
          (let* ((fb (%run-ranges run "git diff --name-status HEAD~1" timeout))
                 (fb-entries (and (not (cdr fb)) (pi-parse-changed-files (car fb))))
                ) ;
            (if (and fb-entries (pair? fb-entries))
              (cons fb-entries "fallback")
              (cons '() #f)
            ) ;if
          ) ;let*
        ) ;if
      ) ;let*
    ) ;define

    (define (%explicit-entries files status)
      (map (lambda (p) (list (cons 'path p) (cons 'status status))) files)
    ) ;define

    (define (pi-collect-simplify-files . opts)
      (let* ((ref (pi-keyword-value :ref opts "HEAD"))
             (staged (pi-keyword-value :staged opts #f))
             (full (pi-keyword-value :full opts #f))
             (files (pi-keyword-value :files opts #f))
             (timeout (pi-keyword-value :timeout opts 600))
             (run
               (or (pi-keyword-value :runner opts #f)
                 (lambda (command timeout)
                   (pi-execute-bash (list (cons "command" command) (cons "timeout" timeout))
                     :timeout timeout
                   ) ;pi-execute-bash
                 ) ;lambda
               ) ;or
             ) ;run
             (explicit? (and (pair? files) (not (null? files))))
             (full? (and explicit? full))
             (collected
               (cond (full? (cons (%explicit-entries files "full") "full"))
                     (explicit? (cons (%explicit-entries files "modified") "explicit"))
                     (else (%collect-diff-entries run ref staged timeout))
               ) ;cond
             ) ;collected
             (entries (car collected))
             (source (cdr collected))
             (fallback? (equal? source "fallback"))
             (range-ref (if fallback? "HEAD~1" ref))
             (range-staged? (and staged (not fallback?)))
            ) ;
        (list (cons 'entries entries)
          (cons 'paths (map (lambda (e) (cdr (assoc 'path e))) entries))
          (cons 'total (length entries))
          (cons 'source source)
          (cons 'truncated? #f)
          (cons 'message #f)
          (cons 'files
            (map (lambda (entry) (%range-record entry range-ref range-staged? run timeout))
              entries
            ) ;map
          ) ;cons
        ) ;list
      ) ;let*
    ) ;define

  ) ;begin
) ;define-library
