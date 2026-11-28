#lang proc
letrec fib(n) = if less?(n, 2)
                then n
                else +((fib -(n, 1)), (fib -(n, 2)))
in +((fib 5), (fib 6))
