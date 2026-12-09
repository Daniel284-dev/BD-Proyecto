// Retos: vista del miembro (unirse) y gestión de marketing (crear, editar, registrar avance).
import pool, { llamarConSalida } from '../config/db.js';
import { crearError } from '../middlewares/errores.js';
import { enteroPositivo, numeroPositivo, textoObligatorio, textoOpcional, fecha } from '../utils/validar.js';

// ------------------------------------------------------------------ MIEMBRO

// GET /api/retos — retos vigentes y los retos en los que participo, con mi progreso
export async function listarParaMiembro(req, res) {
  const [retos] = await pool.query(
    `SELECT r.id_reto, r.nombre_reto, r.descripcion_reto, r.fecha_inicio, r.fecha_fin,
            r.meta_reto, r.unidad_reto, r.puntos_reto,
            (r.fecha_fin >= CURDATE()) AS vigente,
            (pr.miembro_id_miembro IS NOT NULL) AS participa,
            pr.progreso, pr.completado, pr.fecha_completado
     FROM reto r
     LEFT JOIN participacion_reto pr
            ON pr.reto_id_reto = r.id_reto AND pr.miembro_id_miembro = ?
     WHERE r.fecha_fin >= CURDATE() OR pr.miembro_id_miembro IS NOT NULL
     ORDER BY vigente DESC, r.fecha_fin DESC`,
    [req.usuario.id_miembro],
  );
  res.json(retos);
}

// POST /api/retos/:id/participacion — sp_unirse_reto
export async function unirse(req, res) {
  const idReto = enteroPositivo(req.params.id, 'El reto');
  await pool.query('CALL sp_unirse_reto(?, ?)', [req.usuario.id_miembro, idReto]);
  res.status(201).json({ mensaje: 'Te uniste al reto' });
}

// ---------------------------------------------------------------- MARKETING

// Valida el body de crear/editar un reto
function datosReto(body = {}) {
  const d = {
    nombre: textoObligatorio(body.nombre_reto, 'El nombre', 100),
    descripcion: textoOpcional(body.descripcion_reto, 'La descripción', 255),
    inicio: fecha(body.fecha_inicio, 'La fecha de inicio'),
    fin: fecha(body.fecha_fin, 'La fecha de fin'),
    meta: numeroPositivo(body.meta_reto, 'La meta'),
    unidad: textoObligatorio(body.unidad_reto, 'La unidad', 25),
    puntos: enteroPositivo(body.puntos_reto, 'Los puntos'),
  };
  if (d.fin < d.inicio) throw crearError(400, 'La fecha de fin no puede ser anterior a la de inicio');
  if (d.meta >= 1000000) throw crearError(400, 'La meta es demasiado grande');
  return d;
}

// GET /api/admin/retos — todos los retos con participantes y completados
export async function listarTodos(req, res) {
  const [retos] = await pool.query(
    `SELECT r.id_reto, r.nombre_reto, r.descripcion_reto, r.fecha_inicio, r.fecha_fin,
            r.meta_reto, r.unidad_reto, r.puntos_reto, u.email_usr AS creado_por,
            (SELECT COUNT(*) FROM participacion_reto pr WHERE pr.reto_id_reto = r.id_reto) AS participantes,
            (SELECT COALESCE(SUM(pr.completado), 0) FROM participacion_reto pr WHERE pr.reto_id_reto = r.id_reto) AS completados
     FROM reto r
     JOIN usuario u ON u.id_usuario = r.usuario_id_usuario
     ORDER BY r.fecha_inicio DESC`,
  );
  res.json(retos);
}

// POST /api/admin/retos — INSERT directo. El creador sale del token.
export async function crear(req, res) {
  const d = datosReto(req.body);
  const [r] = await pool.query(
    `INSERT INTO reto (nombre_reto, descripcion_reto, fecha_inicio, fecha_fin, meta_reto, unidad_reto, puntos_reto, usuario_id_usuario)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
    [d.nombre, d.descripcion, d.inicio, d.fin, d.meta, d.unidad, d.puntos, req.usuario.id_usuario],
  );
  res.status(201).json({ mensaje: 'Reto creado', id_reto: r.insertId });
}

// PUT /api/admin/retos/:id — UPDATE directo; trg_reto_valida_cambios puede rechazarlo
export async function editar(req, res) {
  const id = enteroPositivo(req.params.id, 'El reto');
  const d = datosReto(req.body);
  const [r] = await pool.query(
    `UPDATE reto
     SET nombre_reto = ?, descripcion_reto = ?, fecha_inicio = ?, fecha_fin = ?,
         meta_reto = ?, unidad_reto = ?, puntos_reto = ?
     WHERE id_reto = ?`,
    [d.nombre, d.descripcion, d.inicio, d.fin, d.meta, d.unidad, d.puntos, id],
  );
  if (r.affectedRows === 0) throw crearError(404, 'El reto no existe');
  res.json({ mensaje: 'Reto actualizado' });
}

// GET /api/admin/retos/:id/participantes
export async function participantes(req, res) {
  const id = enteroPositivo(req.params.id, 'El reto');
  const [filas] = await pool.query(
    `SELECT m.id_miembro, CONCAT(m.nombre_miembro, ' ', m.apellido_miembro) AS miembro,
            m.cedula_miembro, p.nombre_plan, p.color,
            pr.progreso, pr.completado, pr.fecha_completado
     FROM participacion_reto pr
     JOIN miembro m ON m.id_miembro = pr.miembro_id_miembro
     JOIN plan p ON p.id_plan = m.plan_id_plan
     WHERE pr.reto_id_reto = ?
     ORDER BY pr.completado DESC, pr.progreso DESC`,
    [id],
  );
  res.json(filas);
}

// POST /api/admin/retos/:id/avance/:idMiembro  { progreso } — sp_completar_reto
export async function registrarAvance(req, res) {
  const idReto = enteroPositivo(req.params.id, 'El reto');
  const idMiembro = enteroPositivo(req.params.idMiembro, 'El miembro');
  const progreso = numeroPositivo(req.body?.progreso, 'El avance');

  const salida = await llamarConSalida(
    'CALL sp_completar_reto(?, ?, ?, @completado, @saldo, @plan)',
    [idMiembro, idReto, progreso],
    'SELECT @completado AS completado, @saldo AS saldo, @plan AS plan',
  );
  res.json({
    mensaje: salida.completado ? '¡Reto completado! Se entregaron los puntos' : 'Avance registrado',
    completado: Boolean(salida.completado),
    saldo: salida.saldo,
    plan: salida.plan,
  });
}
