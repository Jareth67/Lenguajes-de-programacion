#lang proc
let hazsuma = proc (g)
                proc (n)
                  if zero?(n)
                  then 0
                  else +(n, ((g g) -(n, 1)))
in let suma = (hazsuma hazsuma)
   in (suma 6)
