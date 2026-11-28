#lang proc
let g = 10
in let g = proc (g)
             proc (n)
               let suma = (g g)
               in if zero?(n) then 0 else +(n, (suma -(n, 1)))
   in let suma = (g g)
      in +((suma 3), g)
