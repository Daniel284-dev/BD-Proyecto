// Eventos: vista del miembro (inscribirse / retirarse) y gestión de marketing.
import pool, { llamarConSalida } from '../config/db.js';
import { crearError } from '../middlewares/errores.js';
import { enteroPositivo, textoObligatorio, textoOpcional, fechaHora } from '../utils/validar.js';

const ESTADOS = ['PROGRAMADO', 'FINALIZADO', 'CANCELADO'];

// ------------------------------------------------------------------ MIEMBRO

// GET /api/eventos?estado=PROGRAMADO — eventos con inscritos, cupos libres y si ya estoy inscrito
export async function listarParaMiembro(req, res) {
  const { estado } = req.query;
  if (estado && !ESTADOS.includes(estado)) throw crearError(400, 'Estado de evento no válido');

  const idMiembro = req.usuario.id_miembro;
  const [eventos] = await pool.query(
    `SELECT e.id_evento, e.nombre_evento, e.descripcion, e.fecha_evento, e.lugar_evento,
            e.cupo_evento, e.puntos, e.estado_evento,
            (SELECT COUNT(*) FROM inscripcion_evento i WHERE i.evento_id_evento = e.id_evento) AS inscritos,
            e.cupo_evento - (SELECT COUNT(*) FROM inscripcion_evento i WHERE i.evento_id_evento = e.id_evento) AS cupos_libres,
            EXISTS (SELECT 1 FROM inscripcion_evento i
                    WHERE i.evento_id_evento = e.id_evento AND i.miembro_id_miembro = ?) AS inscrito,
            (SELECT i.asistio FROM inscripcion_evento i
              WHERE i.evento_id_evento = e.id_evento AND i.miembro_id_miembro = ?) AS asistio
     FROM evento e
     WHERE (? IS NULL OR e.estado_evento = ?)
     ORDER BY e.fecha_evento`,
    [idMiembro, idMiembro, estado ?? null, estado ?? null],
  );
  res.json(eventos);
}

// POST /api/eventos/:id/inscripcion — sp_inscribir_evento (INSERT con control de cupo)
export async function inscribirse(req, res) {
  const idEvento = enteroPositivo(req.params.id, 'El evento');
  const salida = await llamarConSalida(
    'CALL sp_inscribir_evento(?, ?, @cupos)',
    [req.usuario.id_miembro, idEvento],
    'SELECT @cupos AS cupos_restantes',
  );
  res.status(201).json({ mensaje: 'Inscripción registrada', cupos_restantes: salida.cupos_restantes });
}

// DELETE /api/eventos/:id/inscripcion — sp_cancelar_inscripcion (DELETE)
export async function retirarse(req, res) {
  const idEvento = enteroPositivo(req.params.id, 'El evento');
  await pool.query('CALL sp_cancelar_inscripcion(?, ?)', [req.usuario.id_miembro, idEvento]);
  res.json({ mensaje: 'Te retiraste del evento' });
}

// ---------------------------------------------------------------- MARKETING

// Valida el body de crear/editar un evento
function datosEvento(body = {}) {
  const cupo = enteroPositivo(body.cupo_evento, 'El cupo');
  if (cupo > 65535) throw crearError(400, 'El cupo es demasiado grande');
  return {
    nombre: textoObligatorio(body.nombre_evento, 'El nombre', 100),
    descripcion: textoOpcional(body.descripcion, 'La descripción', 200),
    fecha: fechaHora(body.fecha_evento, 'La fecha del evento'),
    lugar: textoObligatorio(body.lugar_evento, 'El lugar', 145),
    cupo,
    puntos: enteroPositivo(body.puntos, 'Los puntos'),
  };
}

// GET /api/admin/eventos — todos los eventos con inscritos y asistentes
export async function listarTodos(req, res) {
  const [eventos] = await pool.query(
    `SELECT e.id_evento, e.nombre_evento, e.descripcion, e.fecha_evento, e.lugar_evento,
            e.cupo_evento, e.puntos, e.estado_evento, u.email_usr AS creado_por,
            (SELECT COUNT(*) FROM inscripcion_evento i WHERE i.evento_id_evento = e.id_evento) AS inscritos,
            (SELECT COALESCE(SUM(i.asistio), 0) FROM inscripcion_evento i WHERE i.evento_id_evento = e.id_evento) AS asistentes
     FROM evento e
     JOIN usuario u ON u.id_usuario = e.usuario_id_usuario
     ORDER BY e.fecha_evento DESC`,
  );
  res.json(eventos);
}

// POST /api/admin/eventos — INSERT directo (CRUD simple). El creador sale del token.
export async function crear(req, res) {
  const d = datosEvento(req.body);
  if (new Date(d.fecha.replace(' ', 'T')) <= new Date()) {
    throw crearError(400, 'La fecha de un evento nuevo debe ser futura');
  }
  const [r] = await pool.query(
    `INSERT INTO evento (nombre_evento, descripcion, fecha_evento, lugar_evento, cupo_evento, puntos, usuario_id_usuario)
     VALUES (?, ?, ?, ?, ?, ?, ?)`,
    [d.nombre, d.descripcion, d.fecha, d.lugar, d.cupo, d.puntos, req.usuario.id_usuario],
  );
  res.status(201).json({ mensaje: 'Evento creado', id_evento: r.insertId });
}

// PUT /api/admin/eventos/:id — UPDATE directo; trg_evento_valida_cambios puede rechazarlo
export async function editar(req, res) {
  const id = enteroPositivo(req.params.id, 'El evento');
  const d = datosEvento(req.body);
  const [r] = await pool.query(
    `UPDATE evento
     SET nombre_evento = ?, descripcion = ?, fecha_evento = ?, lugar_evento = ?, cupo_evento = ?, puntos = ?
     WHERE id_evento = ?`,
    [d.nombre, d.descripcion, d.fecha, d.lugar, d.cupo, d.puntos, id],
  );
  if (r.affectedRows === 0) throw crearError(404, 'El evento no existe');
  res.json({ mensaje: 'Evento actualizado' });
}

// PATCH /api/admin/eventos/:id/estado  { estado } — el trigger valida la transición
export async function cambiarEstado(req, res) {
  const id = enteroPositivo(req.params.id, 'El evento');
  const { estado } = req.body ?? {};
  if (!ESTADOS.includes(estado)) throw crearError(400, 'Estado de evento no válido');
  const [r] = await pool.query('UPDATE evento SET estado_evento = ? WHERE id_evento = ?', [estado, id]);
  if (r.affectedRows === 0) throw crearError(404, 'El evento no existe');
  res.json({ mensaje: `Evento cambiado a ${estado}` });
}

// DELETE /api/admin/eventos/:id — sp_eliminar_evento (el trigger impide borrar si tiene inscritos)
export async function eliminar(req, res) {
  const id = enteroPositivo(req.params.id, 'El evento');
  await pool.query('CALL sp_eliminar_evento(?)', [id]);
  res.json({ mensaje: 'Evento eliminado' });
}

// GET /api/admin/eventos/:id/inscritos
export async function inscritos(req, res) {
  const id = enteroPositivo(req.params.id, 'El evento');
  const [filas] = await pool.query(
    `SELECT m.id_miembro, CONCAT(m.nombre_miembro, ' ', m.apellido_miembro) AS miembro,
            m.cedula_miembro, u.email_usr, p.nombre_plan, p.color,
            i.fecha_inscripcion, i.asistio
     FROM inscripcion_evento i
     JOIN miembro m ON m.id_miembro = i.miembro_id_miembro
     JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     JOIN plan p ON p.id_plan = m.plan_id_plan
     WHERE i.evento_id_evento = ?
     ORDER BY i.asistio, m.apellido_miembro, m.nombre_miembro`, // primero los que faltan por registrar
    [id],
  );
  res.json(filas);
}

// POST /api/admin/eventos/:id/asistencia/:idMiembro — sp_registrar_asistencia
export async function registrarAsistencia(req, res) {
  const idEvento = enteroPositivo(req.params.id, 'El evento');
  const idMiembro = enteroPositivo(req.params.idMiembro, 'El miembro');

  // Plan antes de la asistencia, para avisar si el miembro subió de plan
  const [antes] = await pool.query(
    'SELECT p.nombre_plan FROM miembro m JOIN plan p ON p.id_plan = m.plan_id_plan WHERE m.id_miembro = ?',
    [idMiembro],
  );

  const salida = await llamarConSalida(
    'CALL sp_registrar_asistencia(?, ?, @saldo, @plan)',
    [idMiembro, idEvento],
    'SELECT @saldo AS saldo, @plan AS plan',
  );

  const planAnterior = antes[0]?.nombre_plan ?? null;
  res.json({
    mensaje: 'Asistencia registrada',
    saldo: salida.saldo,
    plan: salida.plan,
    plan_anterior: planAnterior,
    subio_plan: planAnterior !== null && planAnterior !== salida.plan,
  });
}
