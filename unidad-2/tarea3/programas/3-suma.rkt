#lang proc
letrec suma(n) = if zero?(n)
                 then 0
                 else +(n, (suma -(n, 1)))
in (suma 6)
