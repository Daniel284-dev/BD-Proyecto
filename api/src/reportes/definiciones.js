// LISTA BLANCA de reportes (regla 3 de CLAUDE.md).
// El nombre de una vista es un identificador y no se puede pasar como parámetro "?".
// Por eso la URL solo puede pedir una de estas claves, y la vista, las columnas y el
// orden salen de aquí, nunca del usuario.
//
// formato de cada columna: 'texto' | 'entero' | 'moneda' | 'porcentaje' | 'fecha' | 'fechaHora'
// ancho: proporción del ancho de la tabla en el PDF (se reparte el espacio según estos números)
// totales: columnas que se suman en la última fila del PDF
// filtro: un filtro opcional por la URL (?plan=Pro); el valor se valida contra "opciones"

export const REPORTES = {
  ranking: {
    vista: 'v_ranking_miembros',
    titulo: 'Ranking de miembros',
    descripcion: 'Saldo de puntos, plan actual y puntos que faltan para el siguiente plan.',
    orden: 'posicion ASC, miembro ASC',
    columnas: [
      { campo: 'posicion', titulo: 'Pos.', formato: 'entero', ancho: 0.6 },
      { campo: 'miembro', titulo: 'Miembro', formato: 'texto', ancho: 2.4 },
      { campo: 'cedula_miembro', titulo: 'Cédula', formato: 'texto', ancho: 1.3 },
      { campo: 'plan_actual', titulo: 'Plan', formato: 'texto', ancho: 1 },
      { campo: 'saldo_puntos', titulo: 'Puntos', formato: 'entero', ancho: 1 },
      { campo: 'siguiente_plan', titulo: 'Siguiente plan', formato: 'texto', ancho: 1.3 },
      { campo: 'puntos_faltantes', titulo: 'Faltan', formato: 'entero', ancho: 0.9 },
    ],
    totales: [],
    filtro: { parametro: 'plan', campo: 'plan_actual', etiqueta: 'Plan', opciones: ['Normal', 'Pro', 'Extreme'] },
  },

  eventos: {
    vista: 'v_participacion_eventos',
    titulo: 'Participación en eventos',
    descripcion: 'Inscritos, asistentes, ocupación del cupo y puntos entregados por evento.',
    orden: 'fecha_evento DESC',
    columnas: [
      { campo: 'nombre_evento', titulo: 'Evento', formato: 'texto', ancho: 2.4 },
      { campo: 'fecha_evento', titulo: 'Fecha', formato: 'fecha', ancho: 1 },
      { campo: 'lugar_evento', titulo: 'Lugar', formato: 'texto', ancho: 2 },
      { campo: 'estado_evento', titulo: 'Estado', formato: 'texto', ancho: 1.2 },
      { campo: 'cupo_evento', titulo: 'Cupo', formato: 'entero', ancho: 0.7 },
      { campo: 'inscritos', titulo: 'Inscritos', formato: 'entero', ancho: 0.9 },
      { campo: 'asistentes', titulo: 'Asistentes', formato: 'entero', ancho: 1 },
      { campo: 'pct_ocupacion', titulo: 'Ocupación', formato: 'porcentaje', ancho: 1 },
      { campo: 'pct_asistencia', titulo: 'Asistencia', formato: 'porcentaje', ancho: 1 },
      { campo: 'puntos_entregados', titulo: 'Puntos entregados', formato: 'entero', ancho: 1.2 },
    ],
    totales: ['cupo_evento', 'inscritos', 'asistentes', 'puntos_entregados'],
    filtro: {
      parametro: 'estado', campo: 'estado_evento', etiqueta: 'Estado',
      opciones: ['PROGRAMADO', 'FINALIZADO', 'CANCELADO'],
    },
  },

  retos: {
    vista: 'v_retos_completados',
    titulo: 'Cumplimiento de retos',
    descripcion: 'Participantes, retos completados, avance promedio y puntos entregados por reto.',
    orden: 'fecha_inicio DESC',
    columnas: [
      { campo: 'nombre_reto', titulo: 'Reto', formato: 'texto', ancho: 2.4 },
      { campo: 'fecha_inicio', titulo: 'Inicio', formato: 'fecha', ancho: 1 },
      { campo: 'fecha_fin', titulo: 'Fin', formato: 'fecha', ancho: 1 },
      { campo: 'meta', titulo: 'Meta', formato: 'texto', ancho: 1.5 },
      { campo: 'puntos_reto', titulo: 'Puntos', formato: 'entero', ancho: 0.8 },
      { campo: 'participantes', titulo: 'Participantes', formato: 'entero', ancho: 1.1 },
      { campo: 'completados', titulo: 'Completados', formato: 'entero', ancho: 1.1 },
      { campo: 'pct_cumplimiento', titulo: 'Cumplimiento', formato: 'porcentaje', ancho: 1.1 },
      { campo: 'avance_promedio_pct', titulo: 'Avance prom.', formato: 'porcentaje', ancho: 1.1 },
      { campo: 'puntos_entregados', titulo: 'Puntos entregados', formato: 'entero', ancho: 1.2 },
    ],
    totales: ['participantes', 'completados', 'puntos_entregados'],
  },

  'ventas-plan': {
    vista: 'v_ventas_por_plan',
    titulo: 'Ventas por plan',
    descripcion: 'Ventas, descuento otorgado y ticket promedio por plan (sin pedidos cancelados).',
    orden: 'descuento_plan_pct ASC',
    columnas: [
      { campo: 'nombre_plan', titulo: 'Plan', formato: 'texto', ancho: 1.2 },
      { campo: 'descuento_plan_pct', titulo: 'Descuento', formato: 'porcentaje', ancho: 1 },
      { campo: 'miembros', titulo: 'Miembros', formato: 'entero', ancho: 1 },
      { campo: 'pedidos', titulo: 'Pedidos', formato: 'entero', ancho: 1 },
      { campo: 'ventas_brutas', titulo: 'Ventas brutas', formato: 'moneda', ancho: 1.4 },
      { campo: 'descuento_otorgado', titulo: 'Descuento otorgado', formato: 'moneda', ancho: 1.5 },
      { campo: 'ventas_netas', titulo: 'Ventas netas', formato: 'moneda', ancho: 1.4 },
      { campo: 'ticket_promedio', titulo: 'Ticket promedio', formato: 'moneda', ancho: 1.3 },
    ],
    totales: ['miembros', 'pedidos', 'ventas_brutas', 'descuento_otorgado', 'ventas_netas'],
  },

  productos: {
    vista: 'v_productos_mas_vendidos',
    titulo: 'Productos más vendidos',
    descripcion: 'Unidades vendidas, ingresos y stock actual por producto (sin pedidos cancelados).',
    orden: 'posicion ASC, nombre_producto ASC',
    columnas: [
      { campo: 'posicion', titulo: 'Pos.', formato: 'entero', ancho: 0.6 },
      { campo: 'nombre_producto', titulo: 'Producto', formato: 'texto', ancho: 2.6 },
      { campo: 'categoria', titulo: 'Categoría', formato: 'texto', ancho: 1.3 },
      { campo: 'precio_actual', titulo: 'Precio', formato: 'moneda', ancho: 1.1 },
      { campo: 'unidades_vendidas', titulo: 'Unidades', formato: 'entero', ancho: 1 },
      { campo: 'pedidos', titulo: 'Pedidos', formato: 'entero', ancho: 0.9 },
      { campo: 'ingresos_brutos', titulo: 'Ingresos', formato: 'moneda', ancho: 1.3 },
      { campo: 'stock_actual', titulo: 'Stock', formato: 'entero', ancho: 0.8 },
    ],
    totales: ['unidades_vendidas', 'ingresos_brutos'],
  },
};
