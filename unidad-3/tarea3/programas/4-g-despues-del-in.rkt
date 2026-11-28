#lang proc
let g = 10
in letrec suma(n) = if zero?(n) then 0 else +(n, (suma -(n, 1)))
   in +((suma 3), g)
