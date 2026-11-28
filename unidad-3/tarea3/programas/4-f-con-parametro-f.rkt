#lang proc
letrec f(f) = -(f, 1)
in (f 10)
