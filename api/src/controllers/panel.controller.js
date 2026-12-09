// Indicadores del panel de marketing (pantalla de inicio de /admin).
import pool from '../config/db.js';

// GET /api/admin/panel
export async function indicadores(req, res) {
  // Miembros por plan (LEFT JOIN para mostrar también planes sin miembros)
  const [porPlan] = await pool.query(
    `SELECT p.id_plan, p.nombre_plan, p.color, COUNT(m.id_miembro) AS miembros
     FROM plan p LEFT JOIN miembro m ON m.plan_id_plan = p.id_plan
     GROUP BY p.id_plan, p.nombre_plan, p.color
     ORDER BY p.puntos_minimos`,
  );

  // Próximos eventos programados
  const [proximos] = await pool.query(
    `SELECT e.id_evento, e.nombre_evento, e.fecha_evento, e.lugar_evento, e.cupo_evento,
            (SELECT COUNT(*) FROM inscripcion_evento i WHERE i.evento_id_evento = e.id_evento) AS inscritos
     FROM evento e
     WHERE e.estado_evento = 'PROGRAMADO' AND e.fecha_evento > NOW()
     ORDER BY e.fecha_evento
     LIMIT 5`,
  );

  // Ventas del mes actual (sin pedidos cancelados)
  const [ventas] = await pool.query(
    `SELECT COUNT(*) AS pedidos, COALESCE(SUM(total), 0) AS total, COALESCE(SUM(descuento), 0) AS descuento
     FROM v_pedido_totales
     WHERE estado <> 'CANCELADO'
       AND fecha_pedido >= DATE_FORMAT(CURDATE(), '%Y-%m-01')`,
  );

  // Retos vigentes y productos con poco stock
  const [[retos]] = await pool.query(
    'SELECT COUNT(*) AS vigentes FROM reto WHERE CURDATE() BETWEEN fecha_inicio AND fecha_fin',
  );
  const [[stock]] = await pool.query(
    'SELECT COUNT(*) AS bajo FROM producto WHERE estado_producto = 1 AND stock_producto <= 5',
  );

  res.json({
    miembros_por_plan: porPlan,
    total_miembros: porPlan.reduce((suma, p) => suma + p.miembros, 0),
    proximos_eventos: proximos,
    ventas_mes: ventas[0],
    retos_vigentes: retos.vigentes,
    productos_stock_bajo: stock.bajo,
  });
}
