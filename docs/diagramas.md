# Diagramas del sistema KAO Fidelización

Los diagramas están en **Mermaid**. Se ven dibujados en GitHub, en GitLab y en VS Code (con la extensión
"Markdown Preview Mermaid Support"). También se pueden pegar en https://mermaid.live para exportarlos como
imagen para la presentación.

Contenido:
1. Flujo general del sistema
2. Acceso: registro, inicio de sesión y cierre de sesión (con llamadas a la API)
3. Flujo del miembro (con llamadas a la API en cada decisión)
4. Flujo de marketing (con llamadas a la API en cada decisión)
5. Recorrido de una petición: web → API → MySQL → respuesta
6. Cómo se ganan puntos y se sube de plan
7. Compra con transacción y ROLLBACK

Convención en los diagramas 2, 3 y 4:
- Rectángulo con `GET/POST/...` = llamada a la API (método, ruta y función del controlador).
- Rombo = decisión (del usuario, de la API o de la base de datos).
- Cajas azules = llamada a la API; cajas rojas = camino de error. El mensaje que ve el usuario es el `error` que
  devuelve la API: si viene de un `SIGNAL` de un procedimiento o trigger, se muestra tal cual.

---

## 1. Flujo general del sistema

Qué ve una persona desde que abre la web hasta que cierra sesión.

```mermaid
flowchart TD
    A(["Abrir http://localhost:5173"]) --> B{"¿Hay un token guardado<br/>en localStorage?"}
    B -- No --> L["Pantalla de Login"]
    B -- Sí --> C["GET /api/auth/yo<br/>(comprueba que el token sigue válido)"]
    C --> D{"¿Token válido?"}
    D -- "No (401)" --> L
    D -- Sí --> R{"¿Qué rol tiene?"}

    L --> L1{"¿Tiene cuenta?"}
    L1 -- No --> REG["Pantalla de Registro"]
    REG --> L
    L1 -- Sí --> LOG["Ingresa correo y contraseña"]
    LOG --> R

    R -- MIEMBRO --> M["Menú del miembro<br/>Perfil · Eventos · Retos · Tienda · Mis pedidos"]
    R -- MARKETING --> K["Menú de marketing<br/>Panel · Eventos · Retos · Productos · Pedidos · Miembros · Reportes"]

    M --> M1["Inscribirse o retirarse de eventos<br/>Unirse a retos<br/>Comprar con el descuento de su plan<br/>Cancelar sus pedidos"]
    K --> K1["Crear y editar eventos y retos<br/>Registrar asistencias y avances (dan puntos)<br/>Gestionar productos y pedidos<br/>Ver reportes y descargar PDF"]

    K1 -.->|"los puntos suben el plan del miembro"| M1

    M1 --> S["Cerrar sesión"]
    K1 --> S
    S --> X["La web borra el token y vuelve al Login<br/>(la API no guarda sesiones)"]
    X --> L
```

---

## 2. Acceso: registro, inicio de sesión y cierre de sesión

```mermaid
flowchart TD
    subgraph REGISTRO["Registro (pantalla /registro)"]
        R0["Llena el formulario: correo, contraseña,<br/>cédula, nombre, apellido, teléfono,<br/>fecha de nacimiento, talla"] --> R1{"¿Campos válidos<br/>en la web?"}
        R1 -- No --> R1E["Marca los campos en rojo<br/>(no se llama a la API)"]
        R1 -- Sí --> R2["POST /api/auth/registro<br/>auth.controller → registro()"]
        R2 --> R3{"¿La API valida los datos?<br/>correo, contraseña ≥ 8, cédula 10 dígitos"}
        R3 -- No --> R3E["400 con el mensaje del error"]
        R3 -- Sí --> R4["bcrypt.hash(contraseña, 10)<br/>CALL sp_registrar_miembro(..., @id_miembro)<br/>SELECT @id_miembro (misma conexión)"]
        R4 --> R5{"¿Correo o cédula<br/>ya existen?"}
        R5 -- Sí --> R5E["409 'Ya existe una cuenta con ese correo o esa cédula'<br/>(el SP hace ROLLBACK: no queda usuario a medias)"]
        R5 -- No --> R6["201 { id_miembro }<br/>Usuario + miembro creados en plan Normal"]
        R6 --> L0
    end

    subgraph LOGIN["Inicio de sesión (pantalla /login)"]
        L0["Ingresa correo y contraseña"] --> L1["POST /api/auth/login<br/>auth.controller → login()"]
        L1 --> L2{"¿Existe el correo con activo = 1<br/>y bcrypt.compare coincide?"}
        L2 -- No --> L2E["401 'Correo o contraseña incorrectos'<br/>(mismo mensaje en los dos casos)"]
        L2 -- Sí --> L3["UPDATE usuario SET ultimo_acceso = NOW()<br/>Firma el JWT de 8 h con { id_usuario, id_miembro, rol }"]
        L3 --> L4["200 { token, usuario }<br/>La web guarda el token en localStorage"]
        L4 --> L5{"usuario.rol"}
        L5 -- MIEMBRO --> L6["Ir a /perfil"]
        L5 -- MARKETING --> L7["Ir a /admin"]
    end

    subgraph SESION["Durante la sesión"]
        S0["Cada petición lleva<br/>Authorization: Bearer token<br/>(interceptor de axios)"] --> S1{"¿La API responde 401?<br/>(token vencido o alterado)"}
        S1 -- Sí --> S2["La web cierra la sesión<br/>y vuelve al Login"]
        S1 -- No --> S3["Sigue normalmente"]
        S4["Botón 'Cerrar sesión'"] --> S2
    end

    L6 --> S0
    L7 --> S0

    classDef error fill:#FFEBEE,stroke:#E53935,color:#B71C1C
    classDef api fill:#E3F2FD,stroke:#1E88E5,color:#0D1B2A
    class R1E,R3E,R5E,L2E,S2 error
    class R2,L1 api
```

---

## 3. Flujo del miembro (con llamadas a la API)

Todas estas rutas pasan por `verificarToken` y `soloRol('MIEMBRO')`. El `id_miembro` **sale del token**,
nunca del body, así que un miembro no puede actuar en nombre de otro.

```mermaid
flowchart TD
    INICIO(["Miembro con sesión iniciada"]) --> MENU{"¿Qué pantalla abre?"}

    %% ---------- PERFIL ----------
    MENU -- Perfil --> P1["GET /api/miembro/perfil → miembros.perfil()<br/>datos + plan + saldo (v_ranking_miembros) + beneficios + planes"]
    P1 --> P2["GET /api/miembro/puntos → miembros.historialPuntos()<br/>movimientos de puntos (eventos y retos)"]
    P2 --> P3["Muestra insignia del plan y<br/>'Te faltan X puntos para Pro'"]

    %% ---------- EVENTOS ----------
    MENU -- Eventos --> E1["GET /api/eventos → eventos.listarParaMiembro()<br/>cupos libres y si ya está inscrito"]
    E1 --> E2{"¿Ya está inscrito<br/>en el evento?"}
    E2 -- No --> E3["POST /api/eventos/:id/inscripcion<br/>eventos.inscribirse() → CALL sp_inscribir_evento"]
    E3 --> E4{"¿El SP acepta?<br/>evento PROGRAMADO y futuro,<br/>no inscrito, hay cupo"}
    E4 -- No --> E4E["400: 'El evento no tiene cupos disponibles',<br/>'El evento ya no acepta inscripciones'..."]
    E4 -- Sí --> E5["201 { cupos_restantes }<br/>INSERT en inscripcion_evento"]
    E2 -- Sí --> E6{"¿Confirma 'Retirarme'?"}
    E6 -- No --> E1
    E6 -- Sí --> E7["DELETE /api/eventos/:id/inscripcion<br/>eventos.retirarse() → CALL sp_cancelar_inscripcion"]
    E7 --> E8{"¿El SP acepta?<br/>sin asistencia registrada y evento futuro"}
    E8 -- No --> E8E["400: 'No se puede retirar: la asistencia ya fue registrada'..."]
    E8 -- Sí --> E9["200: DELETE de la inscripción"]

    %% ---------- RETOS ----------
    MENU -- Retos --> T1["GET /api/retos → retos.listarParaMiembro()<br/>retos vigentes + mi progreso"]
    T1 --> T2{"¿Ya participa?"}
    T2 -- Sí --> T3["Ve su barra de progreso<br/>(el avance lo registra marketing)"]
    T2 -- No --> T4["POST /api/retos/:id/participacion<br/>retos.unirse() → CALL sp_unirse_reto"]
    T4 --> T5{"¿El SP acepta?<br/>reto vigente y no participa aún"}
    T5 -- No --> T5E["400: 'El reto ya terminó' / 'Ya participas en este reto'"]
    T5 -- Sí --> T6["201: INSERT en participacion_reto"]

    %% ---------- TIENDA ----------
    MENU -- Tienda --> C1["GET /api/productos?categoria= → productos.listarActivos()<br/>GET /api/categorias → productos.listarCategorias()<br/>GET /api/miembro/perfil (para el % de descuento)"]
    C1 --> C2["Agrega productos al carrito<br/>(precio tachado y precio con su descuento)"]
    C2 --> C3{"¿Pulsa 'Comprar'?"}
    C3 -- No --> C2
    C3 -- Sí --> C4["POST /api/pedidos { items }<br/>pedidos.crear() → CALL sp_crear_pedido(..., @id_pedido, @total)"]
    C4 --> C5{"¿Hay stock de TODOS los productos<br/>y todos están activos?"}
    C5 -- No --> C5E["400 'Stock insuficiente de ...'<br/>ROLLBACK: no se crea el pedido ni cambia el stock"]
    C5 -- Sí --> C6["201 { id_pedido, total }<br/>COMMIT: pedido PAGADO, stock descontado"]

    %% ---------- MIS PEDIDOS ----------
    MENU -- "Mis pedidos" --> D1["GET /api/pedidos/mios → pedidos.mios()<br/>v_pedido_totales + detalle"]
    D1 --> D2{"¿Cancela un pedido<br/>y confirma?"}
    D2 -- No --> D1
    D2 -- Sí --> D3["POST /api/pedidos/:id/cancelar<br/>pedidos.cancelarPropio() → CALL sp_cancelar_pedido(id, mi_id)"]
    D3 --> D4{"¿El SP acepta?<br/>es mío y está PENDIENTE o PAGADO"}
    D4 -- No --> D4E["400: 'El pedido ya fue enviado y no se puede cancelar'..."]
    D4 -- Sí --> D5["200: pedido CANCELADO y stock devuelto"]

    classDef error fill:#FFEBEE,stroke:#E53935,color:#B71C1C
    classDef api fill:#E3F2FD,stroke:#1E88E5,color:#0D1B2A
    class E4E,E8E,T5E,C5E,D4E error
    class P1,P2,E1,E3,E7,T1,T4,C1,C4,D1,D3 api
```

---

## 4. Flujo de marketing (con llamadas a la API)

Todas las rutas `/api/admin/...` y `/api/reportes/...` pasan por `verificarToken` y `soloRol('MARKETING')`.
Si un miembro intenta entrar, la API responde **403** (y la web lo redirige a su perfil).

```mermaid
flowchart TD
    INICIO(["Marketing con sesión iniciada"]) --> PANEL["GET /api/admin/panel → panel.indicadores()<br/>miembros por plan, próximos eventos, ventas del mes"]
    PANEL --> MENU{"¿Qué gestiona?"}

    %% ---------- EVENTOS ----------
    MENU -- Eventos --> E0["GET /api/admin/eventos → eventos.listarTodos()"]
    E0 --> EA{"¿Qué acción?"}
    EA -- "Nuevo / Editar" --> E1{"¿Formulario válido<br/>en la web?"}
    E1 -- No --> E1E["Marca los campos<br/>(no llama a la API)"]
    E1 -- Sí --> E2["POST /api/admin/eventos → eventos.crear()<br/>PUT /api/admin/eventos/:id → eventos.editar()<br/>INSERT / UPDATE directo"]
    E2 --> E3{"¿Lo acepta la base?<br/>trg_evento_valida_cambios"}
    E3 -- No --> E3E["400: 'El cupo no puede ser menor que el número de inscritos'..."]
    E3 -- Sí --> E0
    EA -- "Cambiar estado" --> E4["PATCH /api/admin/eventos/:id/estado { estado }<br/>eventos.cambiarEstado()"]
    E4 --> E5{"¿Transición válida?<br/>trg_evento_valida_cambios"}
    E5 -- No --> E5E["400: 'No se puede cancelar un evento que ya entregó puntos'..."]
    E5 -- Sí --> E0
    EA -- Eliminar --> E6{"¿Confirma?"}
    E6 -- Sí --> E7["DELETE /api/admin/eventos/:id<br/>eventos.eliminar() → CALL sp_eliminar_evento"]
    E7 --> E8{"¿Tiene inscritos?<br/>trg_evento_no_borrar"}
    E8 -- Sí --> E8E["400: 'No se puede eliminar: el evento tiene<br/>miembros inscritos. Cámbialo a CANCELADO'"]
    E8 -- No --> E0
    EA -- Inscritos --> A1["GET /api/admin/eventos/:id/inscritos → eventos.inscritos()"]
    A1 --> A2["POST /api/admin/eventos/:id/asistencia/:idMiembro<br/>eventos.registrarAsistencia() → CALL sp_registrar_asistencia(..., @saldo, @plan)"]
    A2 --> A3{"¿El SP acepta?<br/>evento ya ocurrió, no cancelado,<br/>inscrito y sin asistencia previa"}
    A3 -- No --> A3E["400: 'El evento todavía no se realiza' /<br/>'La asistencia ya fue registrada'..."]
    A3 -- Sí --> A4["200 { saldo, plan, subio_plan }<br/>suma puntos; el trigger actualiza el plan"]
    A4 --> A5{"subio_plan?"}
    A5 -- Sí --> A6["Aviso: '¡Subió de Normal a Pro!'"]
    A5 -- No --> A1

    %% ---------- RETOS ----------
    MENU -- Retos --> T0["GET /api/admin/retos → retos.listarTodos()"]
    T0 --> TA{"¿Qué acción?"}
    TA -- "Nuevo / Editar" --> T1["POST /api/admin/retos → retos.crear()<br/>PUT /api/admin/retos/:id → retos.editar()"]
    T1 --> T2{"¿Lo acepta la base?<br/>trg_reto_valida_cambios"}
    T2 -- No --> T2E["400: 'No se puede cambiar la meta ni los puntos:<br/>el reto ya fue completado por miembros'"]
    T2 -- Sí --> T0
    TA -- Participantes --> T3["GET /api/admin/retos/:id/participantes"]
    T3 --> T4["POST /api/admin/retos/:id/avance/:idMiembro { progreso }<br/>retos.registrarAvance() → CALL sp_completar_reto(..., @completado, @saldo, @plan)"]
    T4 --> T5{"¿El SP acepta?<br/>reto vigente, avance mayor al anterior"}
    T5 -- No --> T5E["400: 'El nuevo avance debe ser mayor al registrado'..."]
    T5 -- Sí --> T6{"¿progreso ≥ meta?"}
    T6 -- Sí --> T7["completado = true: se entregan los puntos<br/>y el trigger actualiza el plan"]
    T6 -- No --> T8["Solo se guarda el avance"]

    %% ---------- PRODUCTOS ----------
    MENU -- Productos --> PR0["GET /api/admin/productos → productos.listarTodos()<br/>GET /api/admin/categorias"]
    PR0 --> PRA{"¿Qué acción?"}
    PRA -- "Nuevo / Editar" --> PR1["POST /api/admin/productos → productos.crear()<br/>PUT /api/admin/productos/:id → productos.editar()"]
    PRA -- "Activar / Desactivar" --> PR2["PATCH /api/admin/productos/:id/estado { activo }<br/>productos.cambiarEstado()<br/>(los productos no se borran)"]
    PR1 --> PR0
    PR2 --> PR0

    %% ---------- PEDIDOS ----------
    MENU -- Pedidos --> PD0["GET /api/admin/pedidos?estado= → pedidos.listarTodos()"]
    PD0 --> PDA{"¿Qué acción?"}
    PDA -- "Ver detalle" --> PD1["GET /api/admin/pedidos/:id → pedidos.detalle()"]
    PDA -- Cancelar --> PD2["POST /api/admin/pedidos/:id/cancelar<br/>pedidos.cancelarComoMarketing() → CALL sp_cancelar_pedido(id, NULL)"]
    PD2 --> PD3{"¿Está PENDIENTE o PAGADO?"}
    PD3 -- No --> PD3E["400: 'El pedido ya fue enviado y no se puede cancelar'"]
    PD3 -- Sí --> PD4["CANCELADO y stock devuelto"]

    %% ---------- MIEMBROS Y REPORTES ----------
    MENU -- Miembros --> MB["GET /api/admin/miembros → miembros.listarMiembros()"]
    MENU -- Reportes --> RP0["GET /api/reportes → reportes.listar()<br/>(los 5 de la lista blanca)"]
    RP0 --> RP1["GET /api/reportes/:nombre?filtro= → reportes.datos()<br/>tabla + gráfico"]
    RP1 --> RP2{"¿Descargar PDF?"}
    RP2 -- Sí --> RP3["GET /api/reportes/:nombre/pdf → reportes.pdf()<br/>pdfkit genera el archivo"]
    RP0 --> RP4{"¿El nombre está<br/>en la lista blanca?"}
    RP4 -- No --> RP4E["404 'El reporte no existe'"]

    classDef error fill:#FFEBEE,stroke:#E53935,color:#B71C1C
    classDef api fill:#E3F2FD,stroke:#1E88E5,color:#0D1B2A
    class E1E,E3E,E5E,E8E,A3E,T2E,T5E,PD3E,RP4E error
    class PANEL,E0,E2,E4,E7,A1,A2,T0,T1,T3,T4,PR0,PR1,PR2,PD0,PD1,PD2,MB,RP0,RP1,RP3 api
```

---

## 5. Recorrido de una petición: web → API → MySQL → respuesta

Ejemplo: el miembro pulsa "Inscribirme". El mismo camino sirve para cualquier ruta protegida.

```mermaid
sequenceDiagram
    autonumber
    participant W as Web (React)
    participant AX as cliente.js (axios)
    participant EX as Express (server.js)
    participant MW as middlewares/auth.js
    participant C as eventos.controller.js
    participant DB as config/db.js (pool)
    participant SQL as MySQL (sp_inscribir_evento)
    participant ER as middlewares/errores.js

    W->>AX: cliente.post('/eventos/5/inscripcion')
    AX->>EX: POST /api/eventos/5/inscripcion<br/>Authorization: Bearer token
    EX->>MW: verificarToken
    alt sin token o token inválido
        MW-->>W: 401 { error } → la web cierra sesión
    end
    MW->>MW: soloRol('MIEMBRO')
    alt el rol es MARKETING
        MW-->>W: 403 'No tienes permiso para esta acción'
    end
    MW->>C: inscribirse(req) con req.usuario = { id_miembro, ... }
    C->>C: enteroPositivo(req.params.id) (si no, 400)
    C->>DB: llamarConSalida('CALL sp_inscribir_evento(?, ?, @cupos)', [id_miembro, 5])
    DB->>SQL: pool.getConnection() → CALL ... (misma conexión)
    alt el SP hace SIGNAL 45000 (sin cupo, ya inscrito...)
        SQL-->>DB: error sqlState 45000 + mensaje en español
        DB->>DB: conn.release() en finally
        DB-->>ER: Express 5 envía el error al manejador
        ER-->>W: 400 { error: 'El evento no tiene cupos disponibles' }
    else todo bien (COMMIT dentro del SP)
        SQL-->>DB: OK
        DB->>SQL: SELECT @cupos (misma conexión)
        SQL-->>DB: { cupos_restantes: 12 }
        DB->>DB: conn.release()
        DB-->>C: { cupos_restantes: 12 }
        C-->>W: 201 { mensaje, cupos_restantes }
    end
    W->>W: Snackbar con el mensaje y recarga la lista
```

Tabla de errores del manejador central (`middlewares/errores.js`):

| Origen | Condición | HTTP | Mensaje al cliente |
|---|---|---|---|
| SIGNAL de un SP o trigger | `err.sqlState === '45000'` | 400 | el `sqlMessage` tal cual |
| Valor UNIQUE repetido | `ER_DUP_ENTRY` | 409 | "Ya existe un registro con esos datos" |
| Clave foránea inexistente | `ER_NO_REFERENCED_ROW_2` | 400 | "El registro relacionado no existe" |
| CHECK de una tabla | `ER_CHECK_CONSTRAINT_VIOLATED` | 400 | "Los datos no cumplen las reglas de la base de datos" |
| JSON mal formado | `entity.parse.failed` | 400 | "El cuerpo de la petición no es un JSON válido" |
| `crearError(status, msg)` | validaciones, 401, 403, 404 | el indicado | el mensaje indicado |
| Cualquier otro | — | 500 | "Error interno del servidor" (el detalle solo va a `console.error`) |

---

## 6. Cómo se ganan puntos y se sube de plan

El saldo **no se guarda**: es la suma de `movimiento_puntos`. El plan lo cambia un trigger, nunca la API.

```mermaid
flowchart LR
    A["Marketing registra asistencia<br/>POST /api/admin/eventos/:id/asistencia/:idMiembro"] --> SP1["sp_registrar_asistencia<br/>UPDATE inscripcion_evento SET asistio = 1"]
    B["Marketing registra avance que llega a la meta<br/>POST /api/admin/retos/:id/avance/:idMiembro"] --> SP2["sp_completar_reto<br/>UPDATE participacion_reto SET completado = 1"]
    SP1 --> MOV["INSERT INTO movimiento_puntos<br/>(+ puntos del evento o del reto)"]
    SP2 --> MOV
    MOV --> TRG["Trigger trg_movimiento_actualiza_plan<br/>saldo = SUM(puntos_mov) del miembro"]
    TRG --> D{"¿Saldo?"}
    D -- "0 a 999" --> N["Normal · 0 %"]
    D -- "1000 a 2499" --> P["Pro · 10 %"]
    D -- "2500 o más" --> X["Extreme · 20 %"]
    N --> U["UPDATE miembro SET plan_id_plan<br/>(solo si cambió)"]
    P --> U
    X --> U
    U --> OUT["El SP devuelve OUT @saldo y @plan<br/>→ la API responde { saldo, plan, subio_plan }"]
    U --> TIENDA["Próxima compra: sp_crear_pedido guarda<br/>el % de descuento del plan en el pedido"]
```

---

## 7. Compra con transacción y ROLLBACK (`sp_crear_pedido`)

Lo que pasa **dentro de MySQL** cuando el miembro pulsa "Comprar". La API solo hace el `CALL` y lee los OUT.

```mermaid
flowchart TD
    A["POST /api/pedidos { items: [{ id_producto, cantidad }] }<br/>pedidos.crear() valida que el carrito no esté vacío"] --> B["CALL sp_crear_pedido(id_miembro_del_token, items_JSON, @id_pedido, @total)"]
    B --> C["START TRANSACTION"]
    C --> D{"¿Miembro existe y está activo?<br/>¿Carrito válido?"}
    D -- No --> RB
    D -- Sí --> E["INSERT pedido (estado PAGADO,<br/>porcentaje_descuento del plan actual)"]
    E --> F["Para cada producto del JSON"]
    F --> G["SELECT ... FROM producto ... FOR UPDATE<br/>(bloquea la fila)"]
    G --> H{"¿Existe, está activo, hay stock<br/>suficiente y no está repetido?"}
    H -- No --> RB["SIGNAL 45000 'Stock insuficiente de ...'<br/>→ ROLLBACK de TODO el pedido"]
    H -- Sí --> I["INSERT detalle_pedido (precio de hoy)<br/>UPDATE producto SET stock = stock - cantidad"]
    I --> J{"¿Quedan productos?"}
    J -- Sí --> F
    J -- No --> K["Calcula el total con descuento → COMMIT"]
    K --> OK["SELECT @id_pedido, @total (misma conexión)<br/>→ 201 { id_pedido, total }"]
    RB --> ERR["La API responde 400 con el mensaje<br/>La web lo muestra en el carrito"]

    classDef error fill:#FFEBEE,stroke:#E53935,color:#B71C1C
    class RB,ERR error
```
