#lang racket

;; Procedimientos con vinculación dinámica: ya no son clausuras. El cuerpo se
;; evalúa en el entorno de la llamada, así que el procedimiento no guarda el
;; entorno en que se creó. apply-procedure vive en interp.rkt, porque evalúa
;; el cuerpo con value-of.

(require "ast.rkt")

(provide
 (contract-out
  ;; El parámetro y el cuerpo, sin entorno
  [struct proc ([x symbol?]
                [body expression?])]))

(struct proc (x body) #:transparent)
