#lang proc
let g = 10
in let g = proc (g)
             proc (n)
               let suma = (g g)
               in if zero?(n) then g else +(n, (suma -(n, 1)))
   in let suma = (g g)
      in (suma 3)
