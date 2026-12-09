// Formato de valores para mostrar en los reportes (español de Ecuador).
const moneda = new Intl.NumberFormat('es-EC', { style: 'currency', currency: 'USD' }); // $1.234,50
const entero = new Intl.NumberFormat('es-EC', { maximumFractionDigits: 0 });             // 12.345
const decimal = new Intl.NumberFormat('es-EC', { maximumFractionDigits: 1 });            // 85,5

// 'aaaa-mm-dd...' → 'dd/mm/aaaa'
function fechaCorta(texto) {
  const [a, m, d] = String(texto).slice(0, 10).split('-');
  return `${d}/${m}/${a}`;
}

// Convierte un valor de la base al texto que se imprime en el PDF
export function formatear(valor, formato) {
  if (valor === null || valor === undefined || valor === '') return '—';
  switch (formato) {
    case 'moneda': return moneda.format(Number(valor));
    case 'entero': return entero.format(Number(valor));
    case 'porcentaje': return `${decimal.format(Number(valor))} %`;
    case 'fecha': return fechaCorta(valor);
    case 'fechaHora': return `${fechaCorta(valor)} ${String(valor).slice(11, 16)}`;
    default: return String(valor);
  }
}

// Fecha y hora actual: 'dd/mm/aaaa hh:mm'
export function ahora() {
  const d = new Date();
  const dos = (n) => String(n).padStart(2, '0');
  return `${dos(d.getDate())}/${dos(d.getMonth() + 1)}/${d.getFullYear()} ${dos(d.getHours())}:${dos(d.getMinutes())}`;
}
