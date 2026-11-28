#lang proc
let hazlargo = proc (g)
                 proc (l)
                   if null?(l)
                   then 0
                   else +(1, ((g g) cdr(l)))
in let largo = (hazlargo hazlargo)
   in (largo list(7, 8, 9))
