;; pi-collect-simplify-files
;; 收集待简化的文件信息与改动行号区间（对齐 pi-simplify git-diff.ts）。
;;
;; 语法
;; ----
;; (pi-collect-simplify-files . opts)
;;
;; 参数
;; ----
;; opts : list?
;; 关键字参数，支持 :ref :staged :full :files :runner :timeout。
;;
;; 返回值
;; ----
;; list?
;; 包含 files、paths、total、source、truncated?、message 的结果 alist。
;; files 中每项含 path/status/ranges/ranges-available?；不读文件内容，
;; 不做文件数截断（truncated? 恒 #f，message 恒 #f）。
;; 显式文件全部标 modified；diff 成功但空 → ranges '()（deletions only）；
;; diff 失败 → ranges #f 且 ranges-available? #f；added 文件 ranges #f 且
;; ranges-available? #t（整文件在范围内）。
;; :full #t 且有显式文件时（本仓库扩展）：全部标 full，不跑任何
;; git 命令，source 为 "full"；无显式文件时退回常规 diff 收集。

(import (liii check) (liii string) (gfcode simplify ranges))

(check-set-mode! 'report-failed)

(define (make-runner table box)
  (lambda (cmd timeout)
    (vector-set! box 0 (cons cmd (vector-ref box 0)))
    (let ((entry (assoc cmd table)))
      (if entry (values (cadr entry) (caddr entry)) (values "" #t))
    ) ;let
  ) ;lambda
) ;define

(define (field key entry)
  (cdr (assoc key entry))
) ;define

;; 1. modified / added / renamed / copied 的状态与行范围（R/C 取新路径）
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --name-status HEAD"
                                    "M\tsrc/foo.ts\nA\tsrc/bar.ts\nR100\tsrc/old.ts\tsrc/new.ts\nC100\tsrc/a.ts\tsrc/b.ts\n"
                                    #f
                                  ) ;list
                              (list "git diff --unified=0 --no-ext-diff HEAD -- src/foo.ts"
                                "@@ -1 +2,2 @@\n@@ -10 +20 @@\n"
                                #f
                              ) ;list
                              (list "git diff --unified=0 --no-ext-diff HEAD -- src/new.ts"
                                "@@ -1 +5,2 @@\n"
                                #f
                              ) ;list
                              (list "git diff --unified=0 --no-ext-diff HEAD -- src/b.ts" "" #f)
                            ) ;list
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
       (files (cdr (assoc 'files res)))
      ) ;
  (check (field 'source res) => "diff")
  (check (length files) => 4)
  (check (field 'status (list-ref files 0)) => "modified")
  (check (field 'ranges (list-ref files 0))
    =>
    '(((start . 2) (end . 3)) ((start . 20) (end . 20)))
  ) ;check
  (check (field 'ranges-available? (list-ref files 0)) => #t)
  (check (field 'status (list-ref files 1)) => "added")
  (check (field 'ranges (list-ref files 1)) => #f)
  (check (field 'ranges-available? (list-ref files 1)) => #t)
  (check (field 'status (list-ref files 2)) => "renamed")
  (check (field 'ranges (list-ref files 2)) => '(((start . 5) (end . 6))))
  (check (field 'path (list-ref files 2)) => "src/new.ts")
  (check (field 'status (list-ref files 3)) => "copied")
  (check (field 'path (list-ref files 3)) => "src/b.ts")
  (check (field 'ranges (list-ref files 3)) => '())
) ;let*

;; 2. 回退到 HEAD~1 时，行范围命令同样使用 HEAD~1（忽略 --staged）
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --name-status HEAD" "" #t)
                              (list "git diff --name-status HEAD~1" "M\ta.ts\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD~1 -- a.ts" "@@ -1 +3,4 @@\n" #f)
                            ) ;list
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner :staged #t))
       (files (cdr (assoc 'files res)))
      ) ;
  (check (field 'source res) => "fallback")
  (check (field 'ranges (car files)) => '(((start . 3) (end . 6))))
) ;let*

;; 2b. 主 diff 成功但为空同样触发 fallback；两者皆空 → 空结果
(let* ((runner (make-runner (list (list "git diff --name-status HEAD" "" #f)
                              (list "git diff --name-status HEAD~1" "" #f)
                            ) ;list
                 (vector '())
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
      ) ;
  (check (cdr (assoc 'files res)) => '())
  (check (cdr (assoc 'paths res)) => '())
  (check (field 'source res) => #f)
) ;let*

;; 3. diff 失败时 ranges 为 #f 且 ranges-available? 为 #f
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --name-status HEAD" "M\ta.ts\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD -- a.ts"
                                "fatal: bad revision"
                                #t
                              ) ;list
                            ) ;list
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
       (file (car (cdr (assoc 'files res))))
      ) ;
  (check (field 'ranges file) => #f)
  (check (field 'ranges-available? file) => #f)
) ;let*

;; 4. 显式文件列表：状态视为 modified，逐文件按 ref 抓取行范围
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --unified=0 --no-ext-diff HEAD -- a.ts" "@@ -1 +8 @@\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD -- b.ts"
                                "@@ -99,21 +100,21 @@\n"
                                #f
                              ) ;list
                            ) ;list
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner :files '("a.ts" "b.ts")))
       (files (cdr (assoc 'files res)))
      ) ;
  (check (field 'source res) => "explicit")
  (check (length files) => 2)
  (check (field 'status (car files)) => "modified")
  (check (field 'ranges (car files)) => '(((start . 8) (end . 8))))
  (check (field 'ranges (cadr files)) => '(((start . 100) (end . 120))))
  (check (length (vector-ref box 0)) => 2)
) ;let*

;; 4b. 显式文件 diff 成功但为空：deletions only（ranges '()），
;; 与 TS 一致，不给整文件范围
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --unified=0 --no-ext-diff HEAD -- a.ts" "" #f))
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner :files '("a.ts")))
       (file (car (cdr (assoc 'files res))))
      ) ;
  (check (field 'ranges file) => '())
  (check (field 'ranges-available? file) => #t)
  (check (field 'status file) => "modified")
) ;let*

;; 5. 不做文件数截断：12 个文件全部收集，无 notice
(let* ((many
         (apply string-append
           (map (lambda (i) (string-append "M\tf" (number->string i) ".ts\n"))
             '(1 2 3 4 5 6 7 8 9 10 11 12)
           ) ;map
         ) ;apply
       ) ;many
       (runner (make-runner (list (list "git diff --name-status HEAD" many #f)) (vector '()))
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
      ) ;
  (check (length (cdr (assoc 'files res))) => 12)
  (check (field 'truncated? res) => #f)
  (check (field 'message res) => #f)
) ;let*

;; 6. staged 时主命令用 --cached，行范围命令也用 --cached
(let* ((box (vector '()))
       (runner (make-runner (list (list "git diff --name-status --cached" "M\tsrc/staged.ts\n" #f)
                              (list "git diff --unified=0 --no-ext-diff --cached -- src/staged.ts"
                                "@@ -1 +4,2 @@\n"
                                #f
                              ) ;list
                            ) ;list
                 box
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner :staged #t))
       (file (car (cdr (assoc 'files res))))
      ) ;
  (check (field 'ranges file) => '(((start . 4) (end . 5))))
) ;let*

;; 7. 过滤 D 状态与空行
(let* ((runner (make-runner (list (list "git diff --name-status HEAD" "M\tsrc/keep.ts\n\n\nD\tsrc/gone.ts\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD -- src/keep.ts" "" #f)
                            ) ;list
                 (vector '())
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
       (files (cdr (assoc 'files res)))
      ) ;
  (check (length files) => 1)
  (check (field 'path (car files)) => "src/keep.ts")
) ;let*

;; 8. hunk 解析：count=0 跳过、缺省 count=1、相邻区间合并
(let* ((runner (make-runner (list (list "git diff --name-status HEAD" "M\tsrc/Foo.java\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD -- src/Foo.java"
                                "@@ -99,2 +100,3 @@\n@@ -104 +105,2 @@\n@@ -200 +202,0 @@\n"
                                #f
                              ) ;list
                            ) ;list
                 (vector '())
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner))
       (file (car (cdr (assoc 'files res))))
      ) ;
  (check (field 'ranges file)
    =>
    '(((start . 100) (end . 102)) ((start . 105) (end . 106)))
  ) ;check
) ;let*

;; 9. --full（本仓库扩展）：显式文件全部标 full，不跑任何 git 命令
(let* ((box (vector '()))
       (runner (make-runner '() box))
       (res (pi-collect-simplify-files :runner runner :files '("a.ts" "b.ts") :full #t)
       ) ;res
       (files (cdr (assoc 'files res)))
      ) ;
  (check (field 'source res) => "full")
  (check (cdr (assoc 'paths res)) => '("a.ts" "b.ts"))
  (check (length files) => 2)
  (check (field 'status (car files)) => "full")
  (check (field 'ranges (car files)) => #f)
  (check (field 'ranges-available? (car files)) => #t)
  (check (field 'status (cadr files)) => "full")
  (check (null? (vector-ref box 0)) => #t)
) ;let*

;; 9b. --full 无显式文件：退回常规 diff 收集（行为不变）
(let* ((runner (make-runner (list (list "git diff --name-status HEAD" "M\ta.ts\n" #f)
                              (list "git diff --unified=0 --no-ext-diff HEAD -- a.ts" "@@ -1 +3 @@\n" #f)
                            ) ;list
                 (vector '())
               ) ;make-runner
       ) ;runner
       (res (pi-collect-simplify-files :runner runner :full #t))
       (file (car (cdr (assoc 'files res))))
      ) ;
  (check (field 'source res) => "diff")
  (check (field 'status file) => "modified")
  (check (field 'ranges file) => '(((start . 3) (end . 3))))
) ;let*

(check-report)
