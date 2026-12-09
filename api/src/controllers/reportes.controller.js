// Reportes de las 5 vistas: lista, datos en JSON y descarga en PDF.
import pool from '../config/db.js';
import { crearError } from '../middlewares/errores.js';
import { REPORTES } from '../reportes/definiciones.js';
import { generarPdf } from '../reportes/pdf.js';

// Busca el reporte en la lista blanca; si no está, 404 (nunca se usa el texto de la URL en el SQL)
function buscarReporte(nombre) {
  const reporte = Object.hasOwn(REPORTES, nombre) ? REPORTES[nombre] : null;
  if (!reporte) throw crearError(404, 'El reporte no existe');
  return reporte;
}

// Ejecuta la consulta de un reporte. La vista, columnas y orden vienen de la lista blanca;
// el único dato del usuario (el valor del filtro) va como parámetro "?".
async function consultar(reporte, query) {
  const campos = reporte.columnas.map((c) => c.campo).join(', ');
  let sql = `SELECT ${campos} FROM ${reporte.vista}`;
  const parametros = [];
  let filtroTexto = null;

  const valor = reporte.filtro ? query[reporte.filtro.parametro] : undefined;
  if (valor) {
    if (!reporte.filtro.opciones.includes(valor)) throw crearError(400, 'Valor de filtro no válido');
    sql += ` WHERE ${reporte.filtro.campo} = ?`;
    parametros.push(valor);
    filtroTexto = `${reporte.filtro.etiqueta}: ${valor}`;
  }

  sql += ` ORDER BY ${reporte.orden}`;
  const [filas] = await pool.query(sql, parametros);
  return { filas, filtroTexto };
}

// GET /api/reportes — reportes disponibles (para el selector de la web)
export function listar(req, res) {
  const lista = Object.entries(REPORTES).map(([clave, r]) => ({
    clave,
    titulo: r.titulo,
    descripcion: r.descripcion,
    columnas: r.columnas.map(({ campo, titulo, formato }) => ({ campo, titulo, formato })),
    filtro: r.filtro ? { parametro: r.filtro.parametro, etiqueta: r.filtro.etiqueta, opciones: r.filtro.opciones } : null,
  }));
  res.json(lista);
}

// GET /api/reportes/:nombre — datos en JSON
export async function datos(req, res) {
  const reporte = buscarReporte(req.params.nombre);
  const { filas } = await consultar(reporte, req.query);
  res.json({ titulo: reporte.titulo, filas });
}

// GET /api/reportes/:nombre/pdf — descarga del PDF
export async function pdf(req, res) {
  const reporte = buscarReporte(req.params.nombre);
  const { filas, filtroTexto } = await consultar(reporte, req.query);

  const fecha = new Date().toISOString().slice(0, 10);
  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `attachment; filename="kao-${req.params.nombre}-${fecha}.pdf"`);
  generarPdf(reporte, filas, res, filtroTexto);
}
