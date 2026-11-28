# Tarea 3: `letrec` como azúcar sintáctica

## Bloque 1: traducir a mano

Igual que en la ruta 1: el procedimiento recibe `g`, y cada llamada recursiva `(f e)` se
vuelve `((g g) e)`

```
let hazfib = proc (g)
               proc (n)
                 if less?(n, 2)
                 then n
                 else +(((g g) -(n, 1)), ((g g) -(n, 2)))
in let fib = (hazfib hazfib)
   in +((fib 5), (fib 6))
```

```
let hazlargo = proc (g)
                 proc (l)
                   if null?(l)
                   then 0
                   else +(1, ((g g) cdr(l)))
in let largo = (hazlargo hazlargo)
   in (largo list(7, 8, 9))
```

En `proc-02-procedimientos`, con `make run` y como `#lang proc`, valen **13** y **3**

## Bloque 2: la regla

**¿Qué pasó sin cambios?** El nombre `f` (ahora lo vincula `let fib = (hazfib hazfib)`), el
parámetro `x` (`proc (n)`) y el cuerpo del `letrec`, `e2`, que pasó entero:
`+((fib 5), (fib 6))` sigue diciendo `fib`, porque el `let` de afuera vincula ese nombre

**¿Qué le hice al cuerpo del procedimiento que no le hice al del `letrec`?** En `e1` cambié
cada `fib` por `(g g)`, y lo envolví en `proc (g) proc (n) ...`. En `e2` no reemplacé nada

**La regla, como la hice a mano:**

```
letrec f(x) = e1 in e2   ⇝   let hazf = proc (g) proc (x) e1[f := (g g)]
                             in let f = (hazf hazf)
                                in e2
```

donde `e1[f := (g g)]` es `e1` con cada `f` libre cambiada por `(g g)`

**Comparada con `letproc`:** no pasa lo mismo. `letproc f (x) = e1 in e2 ⇝ let f = proc (x) e1 in e2`
deja `e1` entero; mi regla tiene que recorrerlo. La cláusula de `desugar.rkt` necesitaría una
función de sustitución con una cláusula por cada constructo del lenguaje, que se detenga donde
un `let`, un `proc`, un `unpack` u otro `letrec` vuelvan a vincular `f`, y que además no
meta `(g g)` debajo de algo que vincule `g`

**Con la sugerencia.** En vez de reescribir el cuerpo, hago que dentro de él el nombre `f` valga
`(g g)`. El constructo que vincula un nombre a un valor es `let`: `let f = (g g) in e1`. Tiene que
ir **dentro de `proc (x)`**: así `(g g)` se evalúa cuando alguien llama al procedimiento. Si fuera
entre `proc (g)` y `proc (x)`, evaluar `(g g)` volvería a evaluar `(g g)` antes de devolver
nada, y no terminaría nunca. Con eso `e1` pasa entero, como en `letproc`:

```
letrec f(x) = e1 in e2   ⇝   let g = proc (g) proc (x) let f = (g g) in e1
                             in let f = (g g)
                                in e2
```

## Bloque 3: implementar

En `proc-letrec/` pegué el código de la hoja en `lexer.rkt`, `parser.rkt` y `ast.rkt`, y escribí
la cláusula en la parte del azúcar de `desugar.rkt`: arma el árbol de la traducción con los
`struct` de `ast.rkt` y lo vuelve a pasar por `desugar`. La versión final, ya corregida en el
bloque 4:

```racket
[(letrec-exp f x e1 e2)
 (define f-f (call-exp (var-exp f) (var-exp f)))
 (cond
   ;; letrec f(f) = e1 in e2 ⇝ let f = proc (f) e1 in e2
   [(equal? f x)
    (desugar (let-exp f (proc-exp f e1) e2))]
   ;; letrec f(x) = e1 in e2
   ;;   ⇝ let f = proc (f) proc (x) let f = (f f) in e1
   ;;     in let f = (f f)
   ;;        in e2
   [else
    (desugar (let-exp f
                      (proc-exp f (proc-exp x (let-exp f f-f e1)))
                      (let-exp f f-f e2)))])]
```

`suma`, `fib` y `largo` valen **21, 13 y 3**

**¿Qué archivos que la ruta 2 modifica no toqué?** `env.rkt` (la interfaz, que en la ruta 2 gana
`extend-env-rec`), `env-impl-struct.rkt` (la variante nueva y su caso en `apply-env`) e
`interp.rkt` (la cláusula de `letrec-exp` en `value-of`). Tampoco `procs.rkt` ni
`vals-impl.rkt`. En este código, la ruta 2 también los tocaría: el entorno tiene que construir
`(closure y e1 env)`, pero `closure` vive en `procs.rkt`, que hace `require` de `env.rkt`. Eso
forma un ciclo de `require`, y Racket no lo admite. Cuando implementé la ruta 2 para comparar,
tuve que mover la clausura a `vals-impl.rkt`

## Bloque 4: los nombres

Con la regla del bloque 2 (`g` fija), los dos programas **fallan** con el mismo error:

```
val->int: Esperaba un entero pero me diste <proc (g)>
```

**Primer programa**, traducido a mano:

```
let g = 10
in let g = proc (g)
             proc (n)
               let suma = (g g)
               in if zero?(n) then g else +(n, (suma -(n, 1)))
   in let suma = (g g)
      in (suma 3)
```

- La `g` de `let g = 10` es la del programa
- La de `let g = proc (g) ...` es el procedimiento auxiliar, de la traducción
- La de `proc (g)` es su parámetro, que recibe al auxiliar
- En `(g g)`, las dos `g` son el parámetro, o sea el auxiliar, y aplicarlo a sí mismo da `suma`. Está bien
- **En `then g`**, el programa quería el 10, pero la `g` más cercana es el parámetro
  `proc (g)`. Con `n = 0` el cuerpo devuelve el auxiliar, `<proc (g)>`, y `+(1, <proc (g)>)`
  truena. El parámetro de la traducción tapó la `g` que `e1` usaba

**Segundo programa**: es lo mismo, con `then 0` y
`in +((suma 3), g)`. Ahora el cuerpo del procedimiento está bien y vale 6, pero **la `g` de
`+((suma 3), g)`** encuentra el `let g = proc (g) ...` de la traducción, no el `let g = 10`. El
`let` de afuera de la traducción tapó la `g` que `e2` usaba

**Para escoger el nombre.** Cualquier nombre fijo tapa ese mismo nombre en `e1` o en `e2`. Pero
hay un nombre que **ya está tapado** dentro de `e1` y dentro de `e2` en el `letrec` original:
**`f`**, el propio nombre del procedimiento. Ahí `f` siempre es el procedimiento recursivo, así
que un programa no puede estar usando dentro de `e1` o `e2` otra `f` de afuera que la traducción
pudiera esconder. Uso `f` para el auxiliar y para su parámetro, y antes de llegar a `e1` y a `e2`
la vuelvo a vincular con `(f f)`, que es justo lo que el `letrec` promete:

```
letrec f(x) = e1 in e2   ⇝   let f = proc (f) proc (x) let f = (f f) in e1
                             in let f = (f f)
                                in e2
```

La traducción no introduce ningún nombre que no estuviera ya en el `letrec`

**Un caso más: `x = f`.** En `letrec f(f) = e1 in e2`, el parámetro tapa a `f` dentro de `e1`
(en la ruta 2, `extend-env x v` va por encima de `extend-env-rec`). En la regla general,
`proc (f) proc (f) let f = (f f) in e1`, el segundo `proc (f)` taparía al auxiliar antes de que
`(f f)` lo use, y `(f f)` aplicaría el argumento a sí mismo. Como en ese caso el cuerpo no puede
llamarse a sí mismo, basta un `let`: `letrec f(f) = e1 in e2 ⇝ let f = proc (f) e1 in e2`.
`let f = 100 in letrec f(f) = -(f, 1) in (f 10)` vale 9, igual que con la ruta 2

Con la regla corregida, los dos programas de la hoja valen **16**

## Bloque 5: por qué funciona

Programa: la ruta 1 con `(suma 2)`, y `cuerpo = if zero?(n) then 0 else +(n, ((g g) -(n, 1)))`.
`run` empieza con el entorno vacío, `ρ0 = []`

**Valores:**

- `hazsuma`: `H = clausura(g, proc (n) cuerpo, ρ0)`
- `suma = (hazsuma hazsuma)`: aplicar `H` a `H` evalúa `proc (n) cuerpo` en `[g=H]ρ0`, así que
  `S = clausura(n, cuerpo, [g=H]ρ0)`

**Entornos en que corre `cuerpo`:**

| Llamada | Entorno de `cuerpo` |
|---------|---------------------|
| `(suma 2)` | `[n=2][g=H]ρ0` |
| `((g g) 1)` | `[n=1][g=H]ρ0` |
| `((g g) 0)` | `[n=0][g=H]ρ0`, y vale `0` |

Resultado: `2 + 1 + 0 = 3`

1. **¿Qué da `(g g)` cada vez?** `clausura(n, cuerpo, [g=H]ρ0)`: una clausura nueva con las mismas
   tres partes que `suma`. Es `suma` otra vez, construida en ese momento
2. **¿Aparece `suma` en algún entorno en que corre `cuerpo`?** No. Esos entornos solo tienen `n`
   y `g` (tampoco `hazsuma`: la clausura `H` se creó en `ρ0`). El procedimiento se llama a sí
   mismo **volviéndose a construir**: `g` guarda la receta (`hazsuma`), y `(g g)` la aplica a sí
   misma para fabricar otra vez `suma`. La recursión pasa por el valor `g`, no por el nombre `suma`
3. **¿Quién construye la clausura de `suma` cuando el cuerpo la necesita?** En la **ruta 2**,
   `apply-env`: cada vez que el cuerpo busca `suma`, el nodo `extend-env-rec` arma
   `(procval (closure y e1 env))`, con el mismo nodo como entorno. Lo hace el intérprete, en cada
   búsqueda. En la **ruta 3**, el programa mismo, con una llamada común: al empezar cada llamada,
   `let suma = (suma suma)` aplica el auxiliar a sí mismo, y `value-of` del `proc (n) ...` de
   adentro crea la clausura. Es una vez por llamada, aunque el cuerpo no la use

## Bloque 6: qué habilita y qué sacrifica

**1. Partes del intérprete.** La ruta 2 cambia lexer, parser, `ast.rkt`, `desugar.rkt` (una
cláusula de núcleo), `env.rkt`, `env-impl-struct.rkt` e `interp.rkt`. En este código cambia
también `procs.rkt`/`vals-impl.rkt`, por el ciclo de `require` del bloque 3. La ruta 3 cambia
solo lexer, parser, `ast.rkt` y `desugar.rkt`, y el núcleo queda intacto

Si más adelante cambia la representación del entorno (procedimental, listas de pares, costillas
con vectores, referencias mutables), la ruta 2 tiene que volver a escribir `extend-env-rec` y su
caso de `apply-env` en la representación nueva. En algunas, como una lista de asociación, un
entorno circular ni siquiera se puede armar sin mutación. A la ruta 3 no le pasa nada: solo usa
`let`, `proc` y llamadas, que cualquier representación ya soporta

**2. Llamadas que hace `(suma 3)`**:

| Ruta 2: **4** | Ruta 3: **9** |
|---------------|---------------|
| | `(suma suma)`, antes de `e2`, para construir `suma` |
| `(suma 3)` | `(suma 3)`, y adentro `(suma suma)` |
| `(suma 2)` | `(suma 2)`, y adentro `(suma suma)` |
| `(suma 1)` | `(suma 1)`, y adentro `(suma suma)` |
| `(suma 0)` | `(suma 0)`, y adentro `(suma suma)`, que no se usa: el `let` va antes del `if` |

En general, para `(suma n)` son `n + 1` contra `2n + 3`. Cada llamada recursiva cuesta el doble,
y además crea una clausura. El programa de `fib` del bloque 1 hace 40 llamadas en la ruta 2 y
81 en la ruta 3. La ruta 1 a mano hace 8, porque ahí `(g g)` solo está en el `else`

**3. ¿Qué programa corre de verdad?** En la ruta 2 corre el que se escribió: `value-of` evalúa el
`letrec-exp`. En la ruta 3 corre la traducción, un programa con `let`, `proc` y autoaplicación
que nadie escribió

¿Qué ve quien lo escribió si algo sale mal?

- Un error dentro de `e1` o `e2` sale con el mismo mensaje en las dos rutas, porque pasan enteros
  (por ejemplo `val->int: Esperaba un entero pero me diste true`). El REPL escribe igual el
  procedimiento, `<proc (n)>`
- Pero lo que muestre el procedimiento por dentro muestra la traducción. Desde Racket,
  `(run "letrec suma(n) = ... in suma")` da en la ruta 3 una clausura cuyo cuerpo es
  `(let-exp 'suma (call-exp (var-exp 'suma) (var-exp 'suma)) ...)`, en un entorno con el
  auxiliar. En la ruta 2 da el cuerpo que se escribió, en un `#<extend-env-rec>`
- Y si la traducción está mal, el error aparece en el programa del usuario: con la `g` fija, un
  programa correcto dice `Esperaba un entero pero me diste <proc (g)>`, y habla de un
  procedimiento `g` que nadie escribió. Un error de `desugar` parece un error del programa

**Resumen:**

| | Ruta 2: `letrec` en el núcleo | Ruta 3: `letrec` como azúcar |
|---|---|---|
| Habilita | Lo que corre es lo que se escribió. Una llamada por cada llamada recursiva. `letrec` sigue existiendo para lo que venga después del parser: un verificador de tipos puede darle tipo, y `(f f)` no tiene un tipo simple. | El núcleo no cambia (`value-of`, entorno, valores), y funciona con cualquier representación del entorno. Muestra que `letrec` no le agrega poder a PROC: la recursión ya estaba ahí, con autoaplicación. |
| Sacrifica | Más partes del intérprete. El entorno queda acoplado a los procedimientos (el ciclo de `require`). Hay que rehacer `extend-env-rec` si cambia la representación del entorno. | El doble de llamadas, y una clausura nueva por llamada. Lo que corre no es lo que se escribió, y los errores lo delatan. La traducción tiene que cuidar los nombres, y el caso `f = x`. |

