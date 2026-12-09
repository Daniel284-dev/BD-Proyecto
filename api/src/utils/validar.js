// Validaciones pequeñas que se repiten en varios controladores.
// Si un dato no es válido, lanzan un error 400 con un mensaje en español.
import { crearError } from '../middlewares/errores.js';

// Número entero mayor que 0 (ids, cupos, puntos, cantidades)
export function enteroPositivo(valor, nombre) {
  const n = Number(valor);
  if (!Number.isInteger(n) || n <= 0) throw crearError(400, `${nombre} debe ser un número entero mayor a 0`);
  return n;
}

// Número entero mayor o igual a 0 (stock)
export function enteroNoNegativo(valor, nombre) {
  const n = Number(valor);
  if (valor === '' || valor === null || !Number.isInteger(n) || n < 0) {
    throw crearError(400, `${nombre} debe ser un número entero de 0 o más`);
  }
  return n;
}

// Número (puede tener decimales) mayor que 0 (precios, metas, avances)
export function numeroPositivo(valor, nombre) {
  const n = Number(valor);
  if (valor === '' || valor === null || !Number.isFinite(n) || n <= 0) {
    throw crearError(400, `${nombre} debe ser un número mayor a 0`);
  }
  return n;
}

// Texto obligatorio, sin espacios sobrantes y con un largo máximo
export function textoObligatorio(valor, nombre, maximo) {
  const texto = typeof valor === 'string' ? valor.trim() : '';
  if (!texto) throw crearError(400, `${nombre} es obligatorio`);
  if (texto.length > maximo) throw crearError(400, `${nombre} admite máximo ${maximo} caracteres`);
  return texto;
}

// Texto opcional: devuelve null si viene vacío
export function textoOpcional(valor, nombre, maximo) {
  const texto = typeof valor === 'string' ? valor.trim() : '';
  if (!texto) return null;
  if (texto.length > maximo) throw crearError(400, `${nombre} admite máximo ${maximo} caracteres`);
  return texto;
}

// Fecha 'aaaa-mm-dd' que exista en el calendario
export function fecha(valor, nombre) {
  if (typeof valor !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(valor)) {
    throw crearError(400, `${nombre} debe tener el formato aaaa-mm-dd`);
  }
  const d = new Date(`${valor}T00:00:00`);
  if (Number.isNaN(d.getTime()) || d.toISOString().slice(0, 10) !== valor) {
    throw crearError(400, `${nombre} no es una fecha válida`);
  }
  return valor;
}

// Fecha y hora 'aaaa-mm-dd hh:mm' (o con T en medio). Devuelve el formato de MySQL.
export function fechaHora(valor, nombre) {
  const texto = typeof valor === 'string' ? valor.trim().replace('T', ' ') : '';
  const partes = /^(\d{4}-\d{2}-\d{2}) (\d{2}):(\d{2})(?::(\d{2}))?$/.exec(texto);
  if (!partes) throw crearError(400, `${nombre} debe tener el formato aaaa-mm-dd hh:mm`);
  fecha(partes[1], nombre);
  if (Number(partes[2]) > 23 || Number(partes[3]) > 59) throw crearError(400, `${nombre} tiene una hora inválida`);
  return `${partes[1]} ${partes[2]}:${partes[3]}:${partes[4] ?? '00'}`;
}
