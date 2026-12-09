=====================================================================
 KAO FIDELIZACIÓN — Proyecto final CMP 4002 Base de Datos (USFQ)
=====================================================================

Sistema de fidelización para KAO (ropa y equipamiento deportivo).
Los miembros ganan puntos asistiendo a eventos y completando retos;
con sus puntos suben de plan (Normal, Pro, Extreme) y obtienen
descuentos en la tienda virtual. El personal de marketing gestiona
eventos, retos, productos y pedidos, y descarga reportes en PDF.

  Base de datos : MySQL 8 (esquema mydb) — vistas, procedimientos y triggers
  API           : Node.js + Express + mysql2 (carpeta api)
  Web           : React + Vite + Material UI (carpeta web)


---------------------------------------------------------------------
 1. REQUISITOS
---------------------------------------------------------------------
  - MySQL Server 8.0.16 o superior (y MySQL Workbench)
  - Node.js 22 o superior (incluye npm)       → node -v
  - Un navegador actualizado (Chrome, Edge o Firefox)


---------------------------------------------------------------------
 2. BASE DE DATOS
---------------------------------------------------------------------
  1) Abrir MySQL Workbench y conectarse como root.
  2) File > Open SQL Script > database/kao_backend_completo.sql
     y ejecutarlo completo (ícono del rayo).
     El script borra y vuelve a crear el esquema mydb con tablas,
     vistas, procedimientos, triggers y datos de prueba.
  3) Abrir y ejecutar database/crear_usuario_kao_app.sql
     Crea el usuario kao_app (contraseña KaoApp2026!) con permisos
     SELECT, INSERT, UPDATE, DELETE y EXECUTE sobre mydb.


---------------------------------------------------------------------
 3. CONFIGURACIÓN
---------------------------------------------------------------------
  1) Copiar api/.env.example como api/.env y completar:
       DB_USER=kao_app
       DB_PASSWORD=KaoApp2026!
       JWT_SECRET=cualquier_texto_largo_y_secreto
     (Los demás valores ya sirven: puerto 3000, base mydb, web en 5173.)

  2) Copiar web/.env.example como web/.env (no hace falta cambiar nada).

  En Windows (PowerShell), desde la carpeta del proyecto:
       copy api\.env.example api\.env
       copy web\.env.example web\.env


---------------------------------------------------------------------
 4. INSTALAR Y EJECUTAR
---------------------------------------------------------------------
  Desde la carpeta raíz del proyecto (donde está este archivo):

       npm run instalar      (instala la raíz, la API y la web; una sola vez)
       npm run dev           (levanta la API y la web juntas)

  Abrir en el navegador:   http://localhost:5173

  Para comprobar solo la conexión a MySQL:
       cd api
       node src/probar-conexion.js     → "Conexión correcta: 60 miembros..."

  Para detener: Ctrl + C en la terminal.


---------------------------------------------------------------------
 5. USUARIOS DE PRUEBA (contraseña de todos: Kao2026!)
---------------------------------------------------------------------
  Marketing : marketing@kao.ec   eventos@kao.ec   tienda@kao.ec
  Miembros  : alejandra.ramirez@mail.com    (plan Normal)
              alejandra.moreno@mail.com     (plan Pro, 10 % de descuento)
              alejandra.castillo@mail.com   (plan Extreme, 20 % de descuento)
  También se puede crear una cuenta nueva con "Regístrate gratis".

  Datos útiles para probar:
    - Productos sin stock: Short running 2 en 1 y Botella térmica 750 ml
    - Producto desactivado (no aparece en la tienda): Remo magnético R200
    - Eventos con inscritos (no se pueden eliminar): Carrera navideña KAO 5K


---------------------------------------------------------------------
 6. QUÉ PUEDE HACER CADA ROL
---------------------------------------------------------------------
  Miembro   : ver su perfil, plan, puntos y beneficios; inscribirse y
              retirarse de eventos; unirse a retos; comprar en la tienda
              con el descuento de su plan; ver y cancelar sus pedidos.
  Marketing : panel de indicadores; crear, editar, cambiar estado y
              eliminar eventos; registrar asistencias; crear y editar
              retos y registrar avances; gestionar productos (activar /
              desactivar); ver y cancelar pedidos; ver miembros;
              5 reportes con descarga en PDF.


---------------------------------------------------------------------
 7. SOLUCIÓN DE PROBLEMAS
---------------------------------------------------------------------
  "Access denied for user 'kao_app'@'localhost'"
     → Falta ejecutar database/crear_usuario_kao_app.sql, o la contraseña
       de api/.env no coincide con la del script.

  "Unknown database 'mydb'" o la API dice 0 miembros
     → Falta ejecutar database/kao_backend_completo.sql completo.

  "ECONNREFUSED 127.0.0.1:3306"
     → El servicio de MySQL está detenido. En Windows: Servicios > MySQL80 > Iniciar.

  La web dice "No se pudo conectar con el servidor"
     → La API no está corriendo. Usar "npm run dev" desde la raíz y revisar
       en la terminal los mensajes con [api].

  "Port 3000 (o 5173) is already in use"
     → Hay otra copia corriendo. Cerrar las terminales anteriores o
       reiniciar el equipo.

  La sesión se cierra sola
     → El token dura 8 horas; al vencer, la web vuelve al login.

  "npm" no se reconoce
     → Instalar Node.js 22+ desde https://nodejs.org y abrir una terminal nueva.

  Registrar asistencia dice "El evento todavía no se realiza"
     → Es una regla de la base: la asistencia se registra el día del evento
       o después. Para una prueba, editar el evento y poner una fecha pasada.


---------------------------------------------------------------------
 8. ESTRUCTURA
---------------------------------------------------------------------
  database/   kao_backend_completo.sql, crear_usuario_kao_app.sql
  api/src/    server.js, config/db.js (conexión), middlewares/ (token, roles,
              errores), routes/, controllers/, reportes/ (PDF con pdfkit)
  web/src/    App.jsx (rutas), api/cliente.js (axios), context/ (sesión),
              components/, pages/miembro, pages/marketing
  docs/       registro-ia.md (uso de IA generativa), guion-demo.md
