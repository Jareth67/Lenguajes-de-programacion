#lang proc
letrec largo(l) = if null?(l)
                  then 0
                  else +(1, (largo cdr(l)))
in (largo list(7, 8, 9))
