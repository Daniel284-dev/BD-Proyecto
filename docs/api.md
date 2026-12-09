# Documentación de la API — KAO Fidelización

API REST en Node.js + Express 5. Base: **`http://localhost:3000/api`**. Todo el intercambio es JSON
(excepto la descarga de PDF).

Índice:
1. Convenciones (autenticación, errores, formatos)
2. Resumen de todas las rutas
3. Autenticación (`/api/auth`)
4. Miembro (`/api/...`)
5. Marketing (`/api/admin/...`)
6. Reportes (`/api/reportes/...`)
7. Controladores: qué función atiende cada ruta y qué SQL ejecuta
8. Mapa pantalla de la web → llamadas a la API

---

## 1. Convenciones

### Autenticación

- Las rutas protegidas exigen la cabecera `Authorization: Bearer <token>`. El token se obtiene en
  `POST /api/auth/login`.
- El token es un JWT firmado con `JWT_SECRET`, vence en **8 horas** y lleva
  `{ id_usuario, id_miembro, rol }`. Para marketing, `id_miembro` es `null`.
- `verificarToken` (en `middlewares/auth.js`): sin token, o con un token vencido o alterado → **401**.
- `soloRol('MIEMBRO')` / `soloRol('MARKETING')`: rol equivocado → **403**.
- En las rutas del miembro, el `id_miembro` **sale del token**, nunca del body ni de la URL. Así un
  miembro no puede actuar en nombre de otro.

### Formato de los errores

Todos los errores responden con el mismo formato:

```json
{ "error": "Mensaje en español para mostrar al usuario" }
```

| HTTP | Cuándo |
|---|---|
| 400 | Dato inválido (validación de la API), `SIGNAL 45000` de un SP o trigger (el mensaje viene de MySQL), clave foránea inexistente, CHECK violado, JSON mal formado |
| 401 | Sin token, token inválido o vencido, o login incorrecto |
| 403 | El rol no tiene permiso para la ruta |
| 404 | El recurso no existe o la ruta no existe |
| 409 | Valor repetido en una columna UNIQUE (`ER_DUP_ENTRY`), por ejemplo un correo o cédula ya registrados |
| 500 | Error inesperado: el cliente recibe "Error interno del servidor"; el detalle solo se registra en la consola de la API |

### Formatos de datos

| Tipo | Formato | Ejemplo |
|---|---|---|
| Fecha | `aaaa-mm-dd` | `"2026-12-20"` |
| Fecha y hora | `aaaa-mm-dd hh:mm` (también se acepta `T` en medio) | `"2026-12-20 08:00"` |
| Fechas en las respuestas | texto tal como lo guarda MySQL | `"2026-12-20 08:00:00"` |
| Dinero | número con decimales | `24.9` |
| Booleanos de MySQL | `0` / `1` | `"asistio": 1` |

La web convierte las fechas a `dd/mm/aaaa` y el dinero a `$1.234,50`.

### Validaciones reutilizables (`utils/validar.js`)

| Función | Acepta | Mensaje si falla (400) |
|---|---|---|
| `enteroPositivo` | entero > 0 | "X debe ser un número entero mayor a 0" |
| `enteroNoNegativo` | entero ≥ 0 | "X debe ser un número entero de 0 o más" |
| `numeroPositivo` | número > 0 (con decimales) | "X debe ser un número mayor a 0" |
| `textoObligatorio` | texto no vacío, con largo máximo | "X es obligatorio" / "X admite máximo N caracteres" |
| `textoOpcional` | texto o vacío (vacío → `null`) | "X admite máximo N caracteres" |
| `fecha` | `aaaa-mm-dd` que exista en el calendario | "X debe tener el formato aaaa-mm-dd" |
| `fechaHora` | `aaaa-mm-dd hh:mm` | "X debe tener el formato aaaa-mm-dd hh:mm" |

---

## 2. Resumen de todas las rutas

| # | Método | Ruta | Acceso | Controlador → función | Operación en la base |
|---|---|---|---|---|---|
| 1 | GET | `/api/salud` | público | `server.js` | `SELECT COUNT(*) FROM miembro` |
| 2 | POST | `/api/auth/registro` | público | `auth.registro` | `sp_registrar_miembro` (OUT) |
| 3 | POST | `/api/auth/login` | público | `auth.login` | SELECT + UPDATE `ultimo_acceso` |
| 4 | GET | `/api/auth/yo` | con sesión | `auth.yo` | SELECT |
| 5 | GET | `/api/categorias` | con sesión | `productos.listarCategorias` | SELECT |
| 6 | GET | `/api/miembro/perfil` | MIEMBRO | `miembros.perfil` | SELECT + `v_ranking_miembros` |
| 7 | GET | `/api/miembro/puntos` | MIEMBRO | `miembros.historialPuntos` | SELECT `movimiento_puntos` |
| 8 | GET | `/api/eventos` | MIEMBRO | `eventos.listarParaMiembro` | SELECT |
| 9 | POST | `/api/eventos/:id/inscripcion` | MIEMBRO | `eventos.inscribirse` | `sp_inscribir_evento` (OUT) |
| 10 | DELETE | `/api/eventos/:id/inscripcion` | MIEMBRO | `eventos.retirarse` | `sp_cancelar_inscripcion` |
| 11 | GET | `/api/retos` | MIEMBRO | `retos.listarParaMiembro` | SELECT |
| 12 | POST | `/api/retos/:id/participacion` | MIEMBRO | `retos.unirse` | `sp_unirse_reto` |
| 13 | GET | `/api/productos` | MIEMBRO | `productos.listarActivos` | SELECT |
| 14 | POST | `/api/pedidos` | MIEMBRO | `pedidos.crear` | `sp_crear_pedido` (OUT) |
| 15 | GET | `/api/pedidos/mios` | MIEMBRO | `pedidos.mios` | SELECT `v_pedido_totales` |
| 16 | POST | `/api/pedidos/:id/cancelar` | MIEMBRO | `pedidos.cancelarPropio` | `sp_cancelar_pedido(id, mi_id)` |
| 17 | GET | `/api/admin/panel` | MARKETING | `panel.indicadores` | varios SELECT |
| 18 | GET | `/api/admin/eventos` | MARKETING | `eventos.listarTodos` | SELECT |
| 19 | POST | `/api/admin/eventos` | MARKETING | `eventos.crear` | INSERT |
| 20 | PUT | `/api/admin/eventos/:id` | MARKETING | `eventos.editar` | UPDATE (+ trigger) |
| 21 | PATCH | `/api/admin/eventos/:id/estado` | MARKETING | `eventos.cambiarEstado` | UPDATE (+ trigger) |
| 22 | DELETE | `/api/admin/eventos/:id` | MARKETING | `eventos.eliminar` | `sp_eliminar_evento` (+ trigger) |
| 23 | GET | `/api/admin/eventos/:id/inscritos` | MARKETING | `eventos.inscritos` | SELECT |
| 24 | POST | `/api/admin/eventos/:id/asistencia/:idMiembro` | MARKETING | `eventos.registrarAsistencia` | `sp_registrar_asistencia` (OUT) |
| 25 | GET | `/api/admin/retos` | MARKETING | `retos.listarTodos` | SELECT |
| 26 | POST | `/api/admin/retos` | MARKETING | `retos.crear` | INSERT |
| 27 | PUT | `/api/admin/retos/:id` | MARKETING | `retos.editar` | UPDATE (+ trigger) |
| 28 | GET | `/api/admin/retos/:id/participantes` | MARKETING | `retos.participantes` | SELECT |
| 29 | POST | `/api/admin/retos/:id/avance/:idMiembro` | MARKETING | `retos.registrarAvance` | `sp_completar_reto` (OUT) |
| 30 | GET | `/api/admin/productos` | MARKETING | `productos.listarTodos` | SELECT |
| 31 | POST | `/api/admin/productos` | MARKETING | `productos.crear` | INSERT |
| 32 | PUT | `/api/admin/productos/:id` | MARKETING | `productos.editar` | UPDATE |
| 33 | PATCH | `/api/admin/productos/:id/estado` | MARKETING | `productos.cambiarEstado` | UPDATE `estado_producto` |
| 34 | GET | `/api/admin/categorias` | MARKETING | `productos.listarCategorias` | SELECT |
| 35 | POST | `/api/admin/categorias` | MARKETING | `productos.crearCategoria` | INSERT |
| 36 | GET | `/api/admin/pedidos` | MARKETING | `pedidos.listarTodos` | SELECT `v_pedido_totales` |
| 37 | GET | `/api/admin/pedidos/:id` | MARKETING | `pedidos.detalle` | SELECT |
| 38 | POST | `/api/admin/pedidos/:id/cancelar` | MARKETING | `pedidos.cancelarComoMarketing` | `sp_cancelar_pedido(id, NULL)` |
| 39 | GET | `/api/admin/miembros` | MARKETING | `miembros.listarMiembros` | SELECT `v_ranking_miembros` |
| 40 | GET | `/api/reportes` | MARKETING | `reportes.listar` | — (lista blanca) |
| 41 | GET | `/api/reportes/:nombre` | MARKETING | `reportes.datos` | SELECT de la vista |
| 42 | GET | `/api/reportes/:nombre/pdf` | MARKETING | `reportes.pdf` | SELECT de la vista + pdfkit |

Cualquier otra ruta responde `404 { "error": "Ruta no encontrada" }`.

---

## 3. Autenticación — `/api/auth` (`routes/auth.routes.js`)

### GET `/api/salud` (público, en `server.js`)
Comprueba que la API llega a MySQL.
- **Respuesta 200:** `{ "estado": "ok", "miembros": 60 }`

### POST `/api/auth/registro` (público) → `auth.controller.registro()`
Crea un usuario con rol MIEMBRO y su perfil en el plan Normal.

| Campo del body | Tipo | Obligatorio | Regla |
|---|---|---|---|
| `email` | texto | sí | formato de correo |
| `password` | texto | sí | mínimo 8 caracteres |
| `cedula` | texto | sí | exactamente 10 dígitos |
| `nombre` | texto | sí | no vacío |
| `apellido` | texto | sí | no vacío |
| `telefono` | texto | no | — |
| `fecha_nacimiento` | texto | no | `aaaa-mm-dd` |
| `talla` | texto | no | máx. 15 caracteres (la web ofrece XS, S, M, L, XL, XXL) |

```json
{ "email": "ana@mail.com", "password": "Kao2026!", "cedula": "1712345678",
  "nombre": "Ana", "apellido": "Pérez", "telefono": "0991234567",
  "fecha_nacimiento": "2000-05-10", "talla": "M" }
```

**Qué hace:** valida → `bcrypt.hash(password, 10)` → `llamarConSalida('CALL sp_registrar_miembro(?,?,?,?,?,?,?,?, @id_miembro)', …, 'SELECT @id_miembro')`.
El CALL y el SELECT van en la misma conexión. La base solo recibe el hash, nunca la contraseña.

- **201:** `{ "mensaje": "Registro exitoso", "id_miembro": 64 }`
- **400:** "El correo no es válido", "La contraseña debe tener al menos 8 caracteres", "La cédula debe tener 10 dígitos", "El nombre y el apellido son obligatorios", o un mensaje del SP
- **409:** "Ya existe una cuenta con ese correo o esa cédula". El SP hace ROLLBACK, así que no queda un usuario a medias.

### POST `/api/auth/login` (público) → `auth.controller.login()`

| Campo | Tipo | Obligatorio |
|---|---|---|
| `email` | texto | sí (se pasa a minúsculas) |
| `password` | texto | sí |

**Qué hace:**
1. `SELECT` usuario + rol + miembro con `WHERE email_usr = ? AND activo = 1`.
2. `bcrypt.compare` de la contraseña.
3. `UPDATE usuario SET ultimo_acceso = NOW()`.
4. Firma el JWT.

- **200:**
  ```json
  { "token": "eyJhbGciOi...",
    "usuario": { "id_usuario": 5, "id_miembro": 2, "rol": "MIEMBRO",
                 "nombre": "Alejandra Moreno", "email": "alejandra.moreno@mail.com" } }
  ```
- **400:** "Ingresa tu correo y tu contraseña"
- **401:** "Correo o contraseña incorrectos" (el mismo mensaje si el correo no existe o si la clave no coincide)

### GET `/api/auth/yo` (con sesión) → `auth.controller.yo()`
La web la usa al cargar para comprobar que el token guardado sigue válido.
- **200:** `{ "usuario": { id_usuario, id_miembro, rol, nombre, email } }`
- **401:** token ausente o inválido · **404:** "Usuario no encontrado" (usuario desactivado)

---

## 4. Miembro — `/api/...` (`routes/miembro.routes.js`)

Todas usan `verificarToken` y `soloRol('MIEMBRO')`, excepto `/api/categorias`, que solo pide sesión.

### GET `/api/miembro/perfil` → `miembros.perfil()`
Sin parámetros. Hace tres consultas: datos del miembro + plan + `v_ranking_miembros`; beneficios del plan
(`plan_beneficio`); y la lista de planes (para la barra de progreso).
- **200:**
  ```json
  { "miembro": { "id_miembro": 2, "cedula_miembro": "...", "nombre_miembro": "...", "apellido_miembro": "...",
                 "telefono_miembro": "...", "fecha_nacimiento": "...", "talla": "M", "email_usr": "...",
                 "fecha_registro": "...", "id_plan": 2, "nombre_plan": "Pro", "color": "#1E88E5",
                 "porcentaje_descuento": 10, "puntos_minimos": 1000, "posicion": 7,
                 "saldo_puntos": 1450, "siguiente_plan": "Extreme", "puntos_faltantes": 1050 },
    "beneficios": [{ "id_beneficio": 1, "nombre_beneficio": "...", "descripcion_beneficio": "...",
                     "tipo_beneficio": "...", "detalle_pb": "..." }],
    "planes": [{ "id_plan": 1, "nombre_plan": "Normal", "puntos_minimos": 0, "porcentaje_descuento": 0, "color": "#78909C" }] }
  ```
- **404:** "Miembro no encontrado"

### GET `/api/miembro/puntos` → `miembros.historialPuntos()`
Historial de `movimiento_puntos` del miembro, del más reciente al más antiguo.
- **200:** `[{ id_movimiento_puntos, puntos_mov, fecha_mov, descripcion_mov, evento_id_evento, reto_id_reto, origen: "EVENTO" | "RETO" }]`

### GET `/api/eventos?estado=` → `eventos.listarParaMiembro()`

| Query | Obligatorio | Valores |
|---|---|---|
| `estado` | no | `PROGRAMADO`, `FINALIZADO`, `CANCELADO` |

- **200:** `[{ id_evento, nombre_evento, descripcion, fecha_evento, lugar_evento, cupo_evento, puntos, estado_evento, inscritos, cupos_libres, inscrito: 0|1, asistio: 0|1|null }]`
- **400:** "Estado de evento no válido"

### POST `/api/eventos/:id/inscripcion` → `eventos.inscribirse()`
Sin body. `:id` = id del evento (entero > 0).
**Qué hace:** `CALL sp_inscribir_evento(id_miembro_del_token, :id, @cupos)` y luego `SELECT @cupos`, en la misma conexión.
- **201:** `{ "mensaje": "Inscripción registrada", "cupos_restantes": 12 }`
- **400 (del SP):** "El evento no existe", "El evento ya no acepta inscripciones" (no está PROGRAMADO o ya pasó), "Ya estás inscrito en este evento", "El evento no tiene cupos disponibles", "El miembro está inactivo"

### DELETE `/api/eventos/:id/inscripcion` → `eventos.retirarse()`
Sin body. **Qué hace:** `CALL sp_cancelar_inscripcion(id_miembro, :id)`, que hace el DELETE.
- **200:** `{ "mensaje": "Te retiraste del evento" }`
- **400 (del SP):** "No existe esa inscripción", "No se puede retirar: la asistencia ya fue registrada", "No se puede retirar de un evento que ya ocurrió"

### GET `/api/retos` → `retos.listarParaMiembro()`
Retos vigentes y los retos en los que el miembro participa, con su progreso.
- **200:** `[{ id_reto, nombre_reto, descripcion_reto, fecha_inicio, fecha_fin, meta_reto, unidad_reto, puntos_reto, vigente: 0|1, participa: 0|1, progreso, completado, fecha_completado }]`

### POST `/api/retos/:id/participacion` → `retos.unirse()`
Sin body. **Qué hace:** `CALL sp_unirse_reto(id_miembro, :id)`.
- **201:** `{ "mensaje": "Te uniste al reto" }`
- **400 (del SP):** "El reto no existe", "El reto ya terminó", "Ya participas en este reto"

### GET `/api/categorias` (cualquier sesión) → `productos.listarCategorias()`
- **200:** `[{ id_categoria_producto, nombre_cp, descripcion_cp, productos }]`

### GET `/api/productos?categoria=` → `productos.listarActivos()`
Solo productos con `estado_producto = 1`.

| Query | Obligatorio | Valores |
|---|---|---|
| `categoria` | no | id de categoría (entero > 0) |

- **200:** `[{ id_producto, nombre_producto, descripcion_producto, precio_producto, stock_producto, estado_producto, id_categoria_producto, categoria }]`

### POST `/api/pedidos` → `pedidos.crear()`

| Campo | Tipo | Regla |
|---|---|---|
| `items` | arreglo | no vacío |
| `items[].id_producto` | entero | > 0 |
| `items[].cantidad` | entero | > 0 |

```json
{ "items": [ { "id_producto": 1, "cantidad": 2 }, { "id_producto": 7, "cantidad": 1 } ] }
```

**Qué hace:** valida, arma el JSON solo con `id_producto` y `cantidad`, y llama a
`CALL sp_crear_pedido(id_miembro, items_json, @id_pedido, @total)` y luego `SELECT @id_pedido, @total`.
La **transacción y el ROLLBACK están dentro del SP**: si un producto falla, no se guarda nada.
- **201:** `{ "mensaje": "Compra realizada", "id_pedido": 41, "total": 60.93 }`. El total ya incluye el descuento del plan.
- **400:** "El carrito está vacío", o un mensaje del SP: "Stock insuficiente de Botella térmica 750 ml: disponible 0, solicitado 1", "X no está disponible", "El producto N no existe", "X está repetido en el carrito"

### GET `/api/pedidos/mios` → `pedidos.mios()`
Pedidos del miembro desde `v_pedido_totales`, con el detalle de productos.
- **200:**
  ```json
  [{ "id_pedido": 41, "fecha_pedido": "...", "estado": "PAGADO", "porcentaje_descuento": 10,
     "unidades": 3, "subtotal": 67.7, "descuento": 6.77, "total": 60.93,
     "detalle": [{ "pedido_id_pedido": 41, "producto_id_producto": 1, "nombre_producto": "...",
                   "cantidad_pedido": 2, "precio_unitario": 24.9, "subtotal_linea": 49.8 }] }]
  ```

### POST `/api/pedidos/:id/cancelar` → `pedidos.cancelarPropio()`
Sin body. **Qué hace:** `CALL sp_cancelar_pedido(:id, id_miembro)`. El SP comprueba que el pedido sea
del miembro y devuelve el stock.
- **200:** `{ "mensaje": "Pedido cancelado; el stock fue devuelto" }`
- **400 (del SP):** "El pedido no existe", "El pedido no pertenece a este miembro", "El pedido ya está cancelado", "El pedido ya fue enviado y no se puede cancelar"

---

## 5. Marketing — `/api/admin/...` (`routes/admin.routes.js`)

`router.use(verificarToken, soloRol('MARKETING'))` protege **todas** las rutas de este archivo.

### GET `/api/admin/panel` → `panel.indicadores()`
- **200:**
  ```json
  { "miembros_por_plan": [{ "id_plan": 1, "nombre_plan": "Normal", "color": "#78909C", "miembros": 30 }],
    "total_miembros": 60,
    "proximos_eventos": [{ "id_evento": 3, "nombre_evento": "...", "fecha_evento": "...", "lugar_evento": "...", "cupo_evento": 50, "inscritos": 12 }],
    "ventas_mes": { "pedidos": 8, "total": 512.4, "descuento": 40.1 },
    "retos_vigentes": 4,
    "productos_stock_bajo": 3 }
  ```

### Eventos

**GET `/api/admin/eventos`** → `eventos.listarTodos()`
- **200:** `[{ id_evento, nombre_evento, descripcion, fecha_evento, lugar_evento, cupo_evento, puntos, estado_evento, creado_por, inscritos, asistentes }]`

**POST `/api/admin/eventos`** → `eventos.crear()` · **PUT `/api/admin/eventos/:id`** → `eventos.editar()`

| Campo | Tipo | Regla |
|---|---|---|
| `nombre_evento` | texto | obligatorio, máx. 100 |
| `descripcion` | texto | opcional, máx. 200 |
| `fecha_evento` | fecha y hora | `aaaa-mm-dd hh:mm`; al **crear** debe ser futura |
| `lugar_evento` | texto | obligatorio, máx. 145 |
| `cupo_evento` | entero | > 0 y ≤ 65535 |
| `puntos` | entero | > 0 |

```json
{ "nombre_evento": "Demo KAO Running", "descripcion": "Carrera 5K", "fecha_evento": "2026-12-20 08:00",
  "lugar_evento": "Parque La Carolina", "cupo_evento": 30, "puntos": 1000 }
```
**Qué hace:** INSERT o UPDATE parametrizado. El creador (`usuario_id_usuario`) sale del token.
- **201 (crear):** `{ "mensaje": "Evento creado", "id_evento": 17 }` · **200 (editar):** `{ "mensaje": "Evento actualizado" }`
- **400:** validaciones, "La fecha de un evento nuevo debe ser futura", o el trigger `trg_evento_valida_cambios`: "El cupo no puede ser menor que el número de inscritos", "No se pueden cambiar los puntos de un evento que ya los entregó"
- **404:** "El evento no existe"

**PATCH `/api/admin/eventos/:id/estado`** → `eventos.cambiarEstado()`

| Campo | Valores |
|---|---|
| `estado` | `PROGRAMADO`, `FINALIZADO`, `CANCELADO` |

- **200:** `{ "mensaje": "Evento cambiado a CANCELADO" }`
- **400:** "Estado de evento no válido", o el trigger: "No se puede cancelar un evento que ya entregó puntos", "Un evento cancelado no se puede reactivar; crea uno nuevo", "Un evento no puede finalizar antes de su fecha"
- **404:** "El evento no existe"

**DELETE `/api/admin/eventos/:id`** → `eventos.eliminar()`
**Qué hace:** `CALL sp_eliminar_evento(:id)`. Si el evento tiene historial, el trigger `trg_evento_no_borrar` lo impide.
- **200:** `{ "mensaje": "Evento eliminado" }`
- **400:** "El evento no existe", "No se puede eliminar: el evento tiene miembros inscritos. Cámbialo a CANCELADO", "No se puede eliminar: el evento ya entregó puntos a sus asistentes"

**GET `/api/admin/eventos/:id/inscritos`** → `eventos.inscritos()`
- **200:** `[{ id_miembro, miembro, cedula_miembro, email_usr, nombre_plan, color, fecha_inscripcion, asistio }]`. Primero aparecen los que no tienen asistencia registrada.

**POST `/api/admin/eventos/:id/asistencia/:idMiembro`** → `eventos.registrarAsistencia()`
Sin body. **Qué hace:**
1. Lee el plan actual del miembro.
2. `CALL sp_registrar_asistencia(:idMiembro, :id, @saldo, @plan)` y luego `SELECT @saldo, @plan`, en la misma conexión.
3. Compara el plan de antes con el de después.

El SP marca `asistio = 1` e inserta los puntos en `movimiento_puntos`; el trigger `trg_movimiento_actualiza_plan` sube el plan si corresponde.
- **200:**
  `{ "mensaje": "Asistencia registrada", "saldo": 1130, "plan": "Pro", "plan_anterior": "Normal", "subio_plan": true }`
- **400 (del SP):** "El evento todavía no se realiza" (la fecha del evento debe ser pasada), "El evento fue cancelado", "El miembro no está inscrito en este evento", "La asistencia ya fue registrada", "El miembro está inactivo"

### Retos

**GET `/api/admin/retos`** → `retos.listarTodos()`
- **200:** `[{ id_reto, nombre_reto, descripcion_reto, fecha_inicio, fecha_fin, meta_reto, unidad_reto, puntos_reto, creado_por, participantes, completados }]`

**POST `/api/admin/retos`** → `retos.crear()` · **PUT `/api/admin/retos/:id`** → `retos.editar()`

| Campo | Tipo | Regla |
|---|---|---|
| `nombre_reto` | texto | obligatorio, máx. 100 |
| `descripcion_reto` | texto | opcional, máx. 255 |
| `fecha_inicio` | fecha | `aaaa-mm-dd` |
| `fecha_fin` | fecha | `aaaa-mm-dd`, no anterior a `fecha_inicio` |
| `meta_reto` | número | > 0 y < 1.000.000 |
| `unidad_reto` | texto | obligatorio, máx. 25 (km, sesiones…) |
| `puntos_reto` | entero | > 0 |

- **201:** `{ "mensaje": "Reto creado", "id_reto": 12 }` · **200:** `{ "mensaje": "Reto actualizado" }`
- **400:** validaciones, o el trigger `trg_reto_valida_cambios`: "No se puede cambiar la meta ni los puntos: el reto ya fue completado por miembros"
- **404:** "El reto no existe"

**GET `/api/admin/retos/:id/participantes`** → `retos.participantes()`
- **200:** `[{ id_miembro, miembro, cedula_miembro, nombre_plan, color, progreso, completado, fecha_completado }]`

**POST `/api/admin/retos/:id/avance/:idMiembro`** → `retos.registrarAvance()`

| Campo | Tipo | Regla |
|---|---|---|
| `progreso` | número | > 0. Es el avance **acumulado** total, no el incremento. |

**Qué hace:** `CALL sp_completar_reto(:idMiembro, :id, progreso, @completado, @saldo, @plan)` y luego el
`SELECT` de los tres OUT. Si el progreso llega a la meta, el SP marca el reto como completado y entrega los puntos.
- **200:** `{ "mensaje": "¡Reto completado! Se entregaron los puntos" | "Avance registrado", "completado": true, "saldo": 2600, "plan": "Extreme" }`
- **400 (del SP):** "El reto todavía no empieza", "El plazo para registrar avances de este reto terminó", "El miembro no participa en este reto", "El reto ya fue completado", "El nuevo avance debe ser mayor al registrado"

### Productos y categorías

**GET `/api/admin/productos`** → `productos.listarTodos()` (incluye los inactivos)
- **200:** igual que `/api/productos`, pero con todos los productos.

**POST `/api/admin/productos`** → `productos.crear()` · **PUT `/api/admin/productos/:id`** → `productos.editar()`

| Campo | Tipo | Regla |
|---|---|---|
| `nombre_producto` | texto | obligatorio, máx. 100 |
| `descripcion_producto` | texto | opcional, máx. 2000 |
| `precio_producto` | número | > 0; se redondea a 2 decimales |
| `stock_producto` | entero | ≥ 0 |
| `id_categoria_producto` | entero | > 0 y debe existir |

- **201:** `{ "mensaje": "Producto creado", "id_producto": 31 }` · **200:** `{ "mensaje": "Producto actualizado" }`
- **400:** validaciones, o "El registro relacionado no existe" (categoría inexistente) · **404:** "El producto no existe"

**PATCH `/api/admin/productos/:id/estado`** → `productos.cambiarEstado()`

| Campo | Tipo |
|---|---|
| `activo` | booleano `true` / `false` |

Los productos no se borran: se desactivan.
- **200:** `{ "mensaje": "Producto activado" | "Producto desactivado" }`
- **400:** "Indica si el producto queda activo (true o false)" · **404:** "El producto no existe"

**GET `/api/admin/categorias`** → `productos.listarCategorias()`. La misma función que `/api/categorias`.

**POST `/api/admin/categorias`** → `productos.crearCategoria()`

| Campo | Regla |
|---|---|
| `nombre_cp` | obligatorio, máx. 45 |
| `descripcion_cp` | opcional, máx. 150 |

- **201:** `{ "mensaje": "Categoría creada", "id_categoria_producto": 7 }` · **409:** si el nombre ya existe

### Pedidos

**GET `/api/admin/pedidos?estado=`** → `pedidos.listarTodos()`

| Query | Valores |
|---|---|
| `estado` (opcional) | `PENDIENTE`, `PAGADO`, `ENVIADO`, `ENTREGADO`, `CANCELADO` |

- **200:** `[{ id_pedido, fecha_pedido, estado, porcentaje_descuento, unidades, subtotal, descuento, total, miembro_id_miembro, miembro, cedula_miembro }]`
- **400:** "Estado de pedido no válido"

**GET `/api/admin/pedidos/:id`** → `pedidos.detalle()`
- **200:** el pedido de `v_pedido_totales`, más `miembro` y `detalle: [...]` · **404:** "El pedido no existe"

**POST `/api/admin/pedidos/:id/cancelar`** → `pedidos.cancelarComoMarketing()`
**Qué hace:** `CALL sp_cancelar_pedido(:id, NULL)`. Con `NULL`, marketing puede cancelar el pedido de cualquier miembro.
- **200:** `{ "mensaje": "Pedido cancelado; el stock fue devuelto" }`
- **400 (del SP):** "El pedido no existe", "El pedido ya está cancelado", "El pedido ya fue enviado y no se puede cancelar"

### Miembros

**GET `/api/admin/miembros`** → `miembros.listarMiembros()`
- **200:** `[{ posicion, id_miembro, miembro, cedula_miembro, plan_actual, saldo_puntos, siguiente_plan, puntos_faltantes, email_usr, activo, fecha_registro, ultimo_acceso, color }]`

---

## 6. Reportes — `/api/reportes/...` (`routes/reportes.routes.js`)

Solo MARKETING. El `:nombre` de la URL **nunca va al SQL**: se busca en la lista blanca
`reportes/definiciones.js`, y de ahí salen la vista, las columnas y el orden. El único dato del usuario
que llega a la consulta es el valor del filtro: va como `?` y antes se compara con sus opciones permitidas.

| `:nombre` | Vista | Filtro opcional |
|---|---|---|
| `ranking` | `v_ranking_miembros` | `?plan=Normal\|Pro\|Extreme` |
| `eventos` | `v_participacion_eventos` | `?estado=PROGRAMADO\|FINALIZADO\|CANCELADO` |
| `retos` | `v_retos_completados` | — |
| `ventas-plan` | `v_ventas_por_plan` | — |
| `productos` | `v_productos_mas_vendidos` | — |

**GET `/api/reportes`** → `reportes.listar()`
- **200:** `[{ clave, titulo, descripcion, columnas: [{ campo, titulo, formato }], filtro: { parametro, etiqueta, opciones } | null }]`

**GET `/api/reportes/:nombre`** → `reportes.datos()`
- **200:** `{ "titulo": "Ventas por plan", "filas": [ ... ] }`
- **400:** "Valor de filtro no válido" · **404:** "El reporte no existe"

**GET `/api/reportes/:nombre/pdf`** → `reportes.pdf()`
- **200:** archivo `application/pdf` con el nombre `kao-<nombre>-<aaaa-mm-dd>.pdf`, generado por
  `reportes/pdf.js` (pdfkit). Incluye encabezado, fecha, filtro aplicado, filas alternadas, fila de totales
  y "Página X de Y". Las tablas con más de 7 columnas salen en horizontal.
- Mismos errores que `datos`.

---

## 7. Controladores: funciones y llamadas a la base

`llamarConSalida(sqlCall, parametros, sqlSalida)` está en `config/db.js`. Toma una conexión del pool,
ejecuta el `CALL` y el `SELECT @...` en esa misma conexión, y la libera en `finally`. Se usa en todos los SP
que tienen parámetros OUT. Los SP sin OUT se llaman con `pool.query('CALL ...')`.

### `auth.controller.js`
| Función | Llamada a la base |
|---|---|
| `registro` | `bcrypt.hash` → `llamarConSalida('CALL sp_registrar_miembro(?,?,?,?,?,?,?,?, @id_miembro)')` |
| `login` | `SELECT usuario JOIN rol LEFT JOIN miembro WHERE email_usr = ? AND activo = 1` → `bcrypt.compare` → `UPDATE usuario SET ultimo_acceso = NOW()` → `jwt.sign` |
| `yo` | el mismo SELECT con `WHERE id_usuario = ?` |

### `miembros.controller.js`
| Función | Llamada a la base |
|---|---|
| `perfil` | `SELECT miembro JOIN usuario JOIN plan JOIN v_ranking_miembros` · `SELECT plan_beneficio JOIN beneficio` · `SELECT plan` |
| `historialPuntos` | `SELECT movimiento_puntos WHERE miembro_id_miembro = ?` |
| `listarMiembros` | `SELECT v_ranking_miembros JOIN miembro JOIN usuario JOIN plan` |

### `eventos.controller.js`
| Función | Llamada a la base |
|---|---|
| `listarParaMiembro` | `SELECT evento` con subconsultas de inscritos, cupos libres e inscrito/asistió |
| `inscribirse` | `llamarConSalida('CALL sp_inscribir_evento(?, ?, @cupos)')` |
| `retirarse` | `CALL sp_cancelar_inscripcion(?, ?)` |
| `listarTodos` | `SELECT evento JOIN usuario` con inscritos y asistentes |
| `crear` | `INSERT INTO evento (...) VALUES (?, ...)` |
| `editar` | `UPDATE evento SET ... WHERE id_evento = ?` (lo valida `trg_evento_valida_cambios`) |
| `cambiarEstado` | `UPDATE evento SET estado_evento = ?` (lo valida `trg_evento_valida_cambios`) |
| `eliminar` | `CALL sp_eliminar_evento(?)` (lo protege `trg_evento_no_borrar`) |
| `inscritos` | `SELECT inscripcion_evento JOIN miembro JOIN usuario JOIN plan` |
| `registrarAsistencia` | `SELECT plan actual` → `llamarConSalida('CALL sp_registrar_asistencia(?, ?, @saldo, @plan)')` |

### `retos.controller.js`
| Función | Llamada a la base |
|---|---|
| `listarParaMiembro` | `SELECT reto LEFT JOIN participacion_reto` |
| `unirse` | `CALL sp_unirse_reto(?, ?)` |
| `listarTodos` | `SELECT reto JOIN usuario` con participantes y completados |
| `crear` | `INSERT INTO reto (...)` |
| `editar` | `UPDATE reto SET ...` (lo valida `trg_reto_valida_cambios`) |
| `participantes` | `SELECT participacion_reto JOIN miembro JOIN plan` |
| `registrarAvance` | `llamarConSalida('CALL sp_completar_reto(?, ?, ?, @completado, @saldo, @plan)')` |

### `productos.controller.js`
| Función | Llamada a la base |
|---|---|
| `listarActivos` | `SELECT producto JOIN categoria_producto WHERE estado_producto = 1` |
| `listarCategorias` | `SELECT categoria_producto` con el número de productos |
| `listarTodos` | `SELECT producto JOIN categoria_producto` |
| `crear` / `editar` | `INSERT INTO producto` / `UPDATE producto` |
| `cambiarEstado` | `UPDATE producto SET estado_producto = ?` |
| `crearCategoria` | `INSERT INTO categoria_producto` |

### `pedidos.controller.js`
| Función | Llamada a la base |
|---|---|
| `crear` | `llamarConSalida('CALL sp_crear_pedido(?, ?, @id_pedido, @total)')` con los items en JSON |
| `mios` | `SELECT v_pedido_totales WHERE miembro_id_miembro = ?` + `agregarDetalle` |
| `cancelarPropio` | `CALL sp_cancelar_pedido(?, id_miembro)` |
| `listarTodos` | `SELECT v_pedido_totales JOIN miembro` |
| `detalle` | `SELECT v_pedido_totales WHERE id_pedido = ?` + `agregarDetalle` |
| `cancelarComoMarketing` | `CALL sp_cancelar_pedido(?, NULL)` |
| `agregarDetalle` (interna) | `SELECT detalle_pedido JOIN producto WHERE pedido_id_pedido IN (?)` |

### `panel.controller.js`
| Función | Llamada a la base |
|---|---|
| `indicadores` | miembros por plan (`plan LEFT JOIN miembro`), próximos 5 eventos, ventas del mes (`v_pedido_totales`), retos vigentes, productos con stock ≤ 5 |

### `reportes.controller.js`
| Función | Llamada a la base |
|---|---|
| `listar` | ninguna: devuelve la lista blanca |
| `datos` | `buscarReporte` → `SELECT <columnas> FROM <vista> [WHERE <campo> = ?] ORDER BY <orden>` |
| `pdf` | lo mismo que `datos` → `generarPdf(reporte, filas, res, filtro)` |

---

## 8. Mapa pantalla de la web → llamadas a la API

| Pantalla (ruta web) | Archivo | Al cargar | Acciones del usuario |
|---|---|---|---|
| Carga de la app | `context/AuthContext.jsx` | `GET /auth/yo` (si hay token) | — |
| `/login` | `pages/Login.jsx` | — | `POST /auth/login` |
| `/registro` | `pages/Registro.jsx` | — | `POST /auth/registro` |
| `/perfil` | `pages/miembro/Perfil.jsx` | `GET /miembro/perfil`, `GET /miembro/puntos` | — |
| `/eventos` | `pages/miembro/Eventos.jsx` | `GET /eventos` | `POST` / `DELETE /eventos/:id/inscripcion` |
| `/retos` | `pages/miembro/Retos.jsx` | `GET /retos` | `POST /retos/:id/participacion` |
| `/tienda` | `pages/miembro/Tienda.jsx` | `GET /productos`, `GET /categorias`, `GET /miembro/perfil` | `POST /pedidos` |
| `/pedidos` | `pages/miembro/MisPedidos.jsx` | `GET /pedidos/mios` | `POST /pedidos/:id/cancelar` |
| `/admin` | `pages/marketing/Panel.jsx` | `GET /admin/panel` | — |
| `/admin/eventos` | `EventosAdmin.jsx`, `DialogoEvento.jsx`, `DialogoInscritos.jsx` | `GET /admin/eventos` | `POST`/`PUT /admin/eventos`, `PATCH .../estado`, `DELETE`, `GET .../inscritos`, `POST .../asistencia/:idMiembro` |
| `/admin/retos` | `RetosAdmin.jsx`, `DialogoReto.jsx`, `DialogoParticipantes.jsx` | `GET /admin/retos` | `POST`/`PUT /admin/retos`, `GET .../participantes`, `POST .../avance/:idMiembro` |
| `/admin/productos` | `ProductosAdmin.jsx`, `DialogoProducto.jsx` | `GET /admin/productos`, `GET /admin/categorias` | `POST`/`PUT /admin/productos`, `PATCH .../estado` |
| `/admin/pedidos` | `PedidosAdmin.jsx` | `GET /admin/pedidos?estado=` | `GET /admin/pedidos/:id`, `POST .../cancelar` |
| `/admin/miembros` | `Miembros.jsx` | `GET /admin/miembros` | — |
| `/admin/reportes` | `Reportes.jsx` | `GET /reportes`, `GET /reportes/:nombre` | `GET /reportes/:nombre/pdf` |

Todas las llamadas pasan por `web/src/api/cliente.js`. Ahí axios agrega el token y, si la API responde
401, cierra la sesión.
