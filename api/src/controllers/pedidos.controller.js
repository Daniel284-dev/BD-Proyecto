// Pedidos: compra y cancelación del miembro, y listado/cancelación de marketing.
import pool, { llamarConSalida } from '../config/db.js';
import { crearError } from '../middlewares/errores.js';
import { enteroPositivo } from '../utils/validar.js';

const ESTADOS = ['PENDIENTE', 'PAGADO', 'ENVIADO', 'ENTREGADO', 'CANCELADO'];

// Trae el detalle (productos) de una lista de pedidos y lo agrega a cada pedido
async function agregarDetalle(pedidos) {
  if (pedidos.length === 0) return pedidos;
  const ids = pedidos.map((p) => p.id_pedido);
  // IN (?) con un arreglo: mysql2 lo convierte en (1, 2, 3) de forma segura
  const [lineas] = await pool.query(
    `SELECT d.pedido_id_pedido, d.producto_id_producto, pr.nombre_producto,
            d.cantidad_pedido, d.precio_unitario, d.cantidad_pedido * d.precio_unitario AS subtotal_linea
     FROM detalle_pedido d
     JOIN producto pr ON pr.id_producto = d.producto_id_producto
     WHERE d.pedido_id_pedido IN (?)
     ORDER BY pr.nombre_producto`,
    [ids],
  );
  return pedidos.map((p) => ({ ...p, detalle: lineas.filter((l) => l.pedido_id_pedido === p.id_pedido) }));
}

// ------------------------------------------------------------------ MIEMBRO

// POST /api/pedidos  { items: [{ id_producto, cantidad }] } — sp_crear_pedido
// La transacción (y el ROLLBACK si falta stock) vive en el stored procedure.
export async function crear(req, res) {
  const { items } = req.body ?? {};
  if (!Array.isArray(items) || items.length === 0) throw crearError(400, 'El carrito está vacío');

  // Solo enviamos al SP los dos campos que necesita, ya validados
  const carrito = items.map((it) => ({
    id_producto: enteroPositivo(it?.id_producto, 'El producto'),
    cantidad: enteroPositivo(it?.cantidad, 'La cantidad'),
  }));

  const salida = await llamarConSalida(
    'CALL sp_crear_pedido(?, ?, @id_pedido, @total)',
    [req.usuario.id_miembro, JSON.stringify(carrito)],
    'SELECT @id_pedido AS id_pedido, @total AS total',
  );
  res.status(201).json({ mensaje: 'Compra realizada', id_pedido: salida.id_pedido, total: Number(salida.total) });
}

// GET /api/pedidos/mios — mis pedidos (v_pedido_totales) con su detalle
export async function mios(req, res) {
  const [pedidos] = await pool.query(
    `SELECT id_pedido, fecha_pedido, estado, porcentaje_descuento, unidades, subtotal, descuento, total
     FROM v_pedido_totales
     WHERE miembro_id_miembro = ?
     ORDER BY fecha_pedido DESC, id_pedido DESC`,
    [req.usuario.id_miembro],
  );
  res.json(await agregarDetalle(pedidos));
}

// POST /api/pedidos/:id/cancelar — sp_cancelar_pedido con mi id (solo mis pedidos)
export async function cancelarPropio(req, res) {
  const id = enteroPositivo(req.params.id, 'El pedido');
  await pool.query('CALL sp_cancelar_pedido(?, ?)', [id, req.usuario.id_miembro]);
  res.json({ mensaje: 'Pedido cancelado; el stock fue devuelto' });
}

// ---------------------------------------------------------------- MARKETING

// GET /api/admin/pedidos?estado=PAGADO — todos los pedidos con el nombre del miembro
export async function listarTodos(req, res) {
  const { estado } = req.query;
  if (estado && !ESTADOS.includes(estado)) throw crearError(400, 'Estado de pedido no válido');
  const [pedidos] = await pool.query(
    `SELECT t.id_pedido, t.fecha_pedido, t.estado, t.porcentaje_descuento, t.unidades,
            t.subtotal, t.descuento, t.total, t.miembro_id_miembro,
            CONCAT(m.nombre_miembro, ' ', m.apellido_miembro) AS miembro, m.cedula_miembro
     FROM v_pedido_totales t
     JOIN miembro m ON m.id_miembro = t.miembro_id_miembro
     WHERE (? IS NULL OR t.estado = ?)
     ORDER BY t.fecha_pedido DESC, t.id_pedido DESC`,
    [estado ?? null, estado ?? null],
  );
  res.json(pedidos);
}

// GET /api/admin/pedidos/:id — un pedido con su detalle
export async function detalle(req, res) {
  const id = enteroPositivo(req.params.id, 'El pedido');
  const [pedidos] = await pool.query(
    `SELECT t.*, CONCAT(m.nombre_miembro, ' ', m.apellido_miembro) AS miembro
     FROM v_pedido_totales t JOIN miembro m ON m.id_miembro = t.miembro_id_miembro
     WHERE t.id_pedido = ?`,
    [id],
  );
  if (!pedidos[0]) throw crearError(404, 'El pedido no existe');
  const [conDetalle] = await agregarDetalle(pedidos);
  res.json(conDetalle);
}

// POST /api/admin/pedidos/:id/cancelar — sp_cancelar_pedido con NULL (marketing cancela cualquiera)
export async function cancelarComoMarketing(req, res) {
  const id = enteroPositivo(req.params.id, 'El pedido');
  await pool.query('CALL sp_cancelar_pedido(?, NULL)', [id]);
  res.json({ mensaje: 'Pedido cancelado; el stock fue devuelto' });
}
