#lang proc
let g = 10
in letrec suma(n) = if zero?(n) then g else +(n, (suma -(n, 1)))
   in (suma 3)
