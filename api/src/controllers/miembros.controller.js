// Perfil y puntos del miembro, y listado de miembros para marketing.
import pool from '../config/db.js';
import { crearError } from '../middlewares/errores.js';

// GET /api/miembro/perfil  (MIEMBRO) — el id_miembro sale del token
export async function perfil(req, res) {
  const idMiembro = req.usuario.id_miembro;

  // Datos personales + plan + saldo (el saldo se calcula en v_ranking_miembros)
  const [filas] = await pool.query(
    `SELECT m.id_miembro, m.cedula_miembro, m.nombre_miembro, m.apellido_miembro,
            m.telefono_miembro, m.fecha_nacimiento, m.talla, u.email_usr, u.fecha_registro,
            p.id_plan, p.nombre_plan, p.color, p.porcentaje_descuento, p.puntos_minimos,
            r.posicion, r.saldo_puntos, r.siguiente_plan, r.puntos_faltantes
     FROM miembro m
     JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     JOIN plan p ON p.id_plan = m.plan_id_plan
     JOIN v_ranking_miembros r ON r.id_miembro = m.id_miembro
     WHERE m.id_miembro = ?`,
    [idMiembro],
  );
  if (!filas[0]) throw crearError(404, 'Miembro no encontrado');

  // Beneficios del plan actual (relación muchos a muchos plan_beneficio)
  const [beneficios] = await pool.query(
    `SELECT b.id_beneficio, b.nombre_beneficio, b.descripcion_beneficio, b.tipo_beneficio, pb.detalle_pb
     FROM plan_beneficio pb
     JOIN beneficio b ON b.id_beneficio = pb.beneficio_id_beneficio
     WHERE pb.plan_id_plan = ?
     ORDER BY b.nombre_beneficio`,
    [filas[0].id_plan],
  );

  // Todos los planes, para dibujar la barra de progreso hacia el siguiente
  const [planes] = await pool.query(
    'SELECT id_plan, nombre_plan, puntos_minimos, porcentaje_descuento, color FROM plan ORDER BY puntos_minimos',
  );

  res.json({ miembro: filas[0], beneficios, planes });
}

// GET /api/miembro/puntos  (MIEMBRO) — historial de puntos, más reciente primero
export async function historialPuntos(req, res) {
  const [movimientos] = await pool.query(
    `SELECT mp.id_movimiento_puntos, mp.puntos_mov, mp.fecha_mov, mp.descripcion_mov,
            mp.evento_id_evento, mp.reto_id_reto,
            IF(mp.evento_id_evento IS NOT NULL, 'EVENTO', 'RETO') AS origen
     FROM movimiento_puntos mp
     WHERE mp.miembro_id_miembro = ?
     ORDER BY mp.fecha_mov DESC, mp.id_movimiento_puntos DESC`,
    [req.usuario.id_miembro],
  );
  res.json(movimientos);
}

// GET /api/admin/miembros  (MARKETING) — miembros con plan y saldo
export async function listarMiembros(req, res) {
  const [miembros] = await pool.query(
    `SELECT r.posicion, r.id_miembro, r.miembro, r.cedula_miembro, r.plan_actual,
            r.saldo_puntos, r.siguiente_plan, r.puntos_faltantes,
            u.email_usr, u.activo, u.fecha_registro, u.ultimo_acceso, p.color
     FROM v_ranking_miembros r
     JOIN miembro m ON m.id_miembro = r.id_miembro
     JOIN usuario u ON u.id_usuario = m.usuario_id_usuario
     JOIN plan p ON p.id_plan = m.plan_id_plan
     ORDER BY r.posicion, r.miembro`,
  );
  res.json(miembros);
}
