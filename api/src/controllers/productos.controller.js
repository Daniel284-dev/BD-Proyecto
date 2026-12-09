// Tienda: productos y categorías. El miembro ve solo los activos; marketing ve y gestiona todos.
import pool from '../config/db.js';
import { crearError } from '../middlewares/errores.js';
import {
  enteroPositivo, enteroNoNegativo, numeroPositivo, textoObligatorio, textoOpcional,
} from '../utils/validar.js';

// Columnas comunes del producto con el nombre de su categoría
const SQL_PRODUCTOS = `
  SELECT p.id_producto, p.nombre_producto, p.descripcion_producto, p.precio_producto,
         p.stock_producto, p.estado_producto,
         c.id_categoria_producto, c.nombre_cp AS categoria
  FROM producto p
  JOIN categoria_producto c ON c.id_categoria_producto = p.categoria_producto_id_categoria_producto`;

// GET /api/productos?categoria=1  (MIEMBRO) — solo productos activos
export async function listarActivos(req, res) {
  const categoria = req.query.categoria ? enteroPositivo(req.query.categoria, 'La categoría') : null;
  const [productos] = await pool.query(
    `${SQL_PRODUCTOS}
     WHERE p.estado_producto = 1 AND (? IS NULL OR c.id_categoria_producto = ?)
     ORDER BY c.nombre_cp, p.nombre_producto`,
    [categoria, categoria],
  );
  res.json(productos);
}

// GET /api/categorias  (cualquier usuario con sesión)
export async function listarCategorias(req, res) {
  const [categorias] = await pool.query(
    `SELECT c.id_categoria_producto, c.nombre_cp, c.descripcion_cp,
            (SELECT COUNT(*) FROM producto p WHERE p.categoria_producto_id_categoria_producto = c.id_categoria_producto) AS productos
     FROM categoria_producto c
     ORDER BY c.nombre_cp`,
  );
  res.json(categorias);
}

// ---------------------------------------------------------------- MARKETING

// Valida el body de crear/editar un producto
function datosProducto(body = {}) {
  const precio = numeroPositivo(body.precio_producto, 'El precio');
  if (precio >= 100000000) throw crearError(400, 'El precio es demasiado grande');
  return {
    nombre: textoObligatorio(body.nombre_producto, 'El nombre', 100),
    descripcion: textoOpcional(body.descripcion_producto, 'La descripción', 2000),
    precio: Math.round(precio * 100) / 100, // dos decimales
    stock: enteroNoNegativo(body.stock_producto, 'El stock'),
    categoria: enteroPositivo(body.id_categoria_producto, 'La categoría'),
  };
}

// GET /api/admin/productos — todos, incluidos los inactivos
export async function listarTodos(req, res) {
  const [productos] = await pool.query(`${SQL_PRODUCTOS} ORDER BY p.id_producto`);
  res.json(productos);
}

// POST /api/admin/productos
export async function crear(req, res) {
  const d = datosProducto(req.body);
  const [r] = await pool.query(
    `INSERT INTO producto (nombre_producto, descripcion_producto, precio_producto, stock_producto, categoria_producto_id_categoria_producto)
     VALUES (?, ?, ?, ?, ?)`,
    [d.nombre, d.descripcion, d.precio, d.stock, d.categoria],
  );
  res.status(201).json({ mensaje: 'Producto creado', id_producto: r.insertId });
}

// PUT /api/admin/productos/:id
export async function editar(req, res) {
  const id = enteroPositivo(req.params.id, 'El producto');
  const d = datosProducto(req.body);
  const [r] = await pool.query(
    `UPDATE producto
     SET nombre_producto = ?, descripcion_producto = ?, precio_producto = ?, stock_producto = ?,
         categoria_producto_id_categoria_producto = ?
     WHERE id_producto = ?`,
    [d.nombre, d.descripcion, d.precio, d.stock, d.categoria, id],
  );
  if (r.affectedRows === 0) throw crearError(404, 'El producto no existe');
  res.json({ mensaje: 'Producto actualizado' });
}

// PATCH /api/admin/productos/:id/estado  { activo: true|false } — los productos no se borran
export async function cambiarEstado(req, res) {
  const id = enteroPositivo(req.params.id, 'El producto');
  const { activo } = req.body ?? {};
  if (typeof activo !== 'boolean') throw crearError(400, 'Indica si el producto queda activo (true o false)');
  const [r] = await pool.query('UPDATE producto SET estado_producto = ? WHERE id_producto = ?', [activo ? 1 : 0, id]);
  if (r.affectedRows === 0) throw crearError(404, 'El producto no existe');
  res.json({ mensaje: activo ? 'Producto activado' : 'Producto desactivado' });
}

// POST /api/admin/categorias
export async function crearCategoria(req, res) {
  const nombre = textoObligatorio(req.body?.nombre_cp, 'El nombre', 45);
  const descripcion = textoOpcional(req.body?.descripcion_cp, 'La descripción', 150);
  const [r] = await pool.query(
    'INSERT INTO categoria_producto (nombre_cp, descripcion_cp) VALUES (?, ?)',
    [nombre, descripcion],
  );
  res.status(201).json({ mensaje: 'Categoría creada', id_categoria_producto: r.insertId });
}
