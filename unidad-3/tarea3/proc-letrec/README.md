# proc-letrec

PROC con `letrec` como azúcar sintáctica (ruta 3 de la hoja de `letrec`). Es una copia de
`proc-02-procedimientos` con `letrec f(x) = e1 in e2`, que `desugar.rkt` traduce a
autoaplicación. `value-of` nunca ve un `letrec`

    letrec f(x) = e1 in e2   ⇝   let f = proc (f) proc (x) let f = (f f) in e1
                                 in let f = (f f)
                                    in e2

    letrec f(f) = e1 in e2   ⇝   let f = proc (f) e1 in e2

Archivos modificados: `lexer.rkt` (token `LETREC`), `parser.rkt` (la producción),
`ast.rkt` (`letrec-exp`) y `desugar.rkt` (la cláusula). No se tocan `env.rkt`,
`env-impl-struct.rkt`, `interp.rkt`, `procs.rkt` ni `vals.rkt`

Las pruebas nuevas están al final de `tests/lexer-tests.rkt`, `tests/parser-tests.rkt`,
`tests/desugar-tests.rkt` y `tests/main-tests.rkt`, bajo `;; Tarea 3`

    make test       387 tests passed
    make run        abre el REPL
    make install    da #lang proc (solo una versión de PROC instalada a la vez)
    make uninstall
