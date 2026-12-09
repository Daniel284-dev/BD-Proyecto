// Formatos de Ecuador para mostrar datos: moneda $1.234,50 y fechas dd/mm/aaaa.
const formatoMoneda = new Intl.NumberFormat('es-EC', { style: 'currency', currency: 'USD' });
const formatoNumero = new Intl.NumberFormat('es-EC', { maximumFractionDigits: 2 });

export function moneda(valor) {
  return formatoMoneda.format(Number(valor ?? 0));
}

export function numero(valor) {
  return valor === null || valor === undefined ? '—' : formatoNumero.format(Number(valor));
}

// '2026-12-13 07:00:00' o '2026-12-13' → '13/12/2026'
export function fecha(texto) {
  if (!texto) return '—';
  const [a, m, d] = String(texto).slice(0, 10).split('-');
  return `${d}/${m}/${a}`;
}

// '2026-12-13 07:00:00' → '13/12/2026 07:00'
export function fechaHora(texto) {
  if (!texto) return '—';
  return `${fecha(texto)} ${String(texto).slice(11, 16)}`;
}

// Convierte el texto de MySQL ('aaaa-mm-dd hh:mm:ss') en Date de JavaScript
export function aDate(texto) {
  return new Date(String(texto).replace(' ', 'T'));
}

// Precio aplicando el descuento del plan, redondeado a centavos
export function conDescuento(precio, porcentaje) {
  return Math.round(precio * (1 - porcentaje / 100) * 100) / 100;
}
