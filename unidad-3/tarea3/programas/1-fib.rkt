#lang proc
let hazfib = proc (g)
               proc (n)
                 if less?(n, 2)
                 then n
                 else +(((g g) -(n, 1)), ((g g) -(n, 2)))
in let fib = (hazfib hazfib)
   in +((fib 5), (fib 6))
