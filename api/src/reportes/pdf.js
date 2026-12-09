// Genera el PDF de un reporte con pdfkit y lo escribe en la respuesta HTTP (stream).
// Estructura: encabezado de KAO → título y fecha → tabla con filas alternadas →
// fila de totales → número de página en cada hoja.
import PDFDocument from 'pdfkit';
import { formatear, ahora } from './formato.js';

const COLOR_MARCA = '#0D1B2A';    // azul noche (igual que la web)
const COLOR_ACENTO = '#FF5722';   // naranja deportivo
const COLOR_FILA_PAR = '#F1F4F8'; // gris muy claro para filas alternadas
const COLOR_BORDE = '#CFD8DC';
const TAM_LETRA = 8.5;
const RELLENO = 4; // espacio interno de cada celda

// Columnas numéricas se alinean a la derecha
const esNumero = (formato) => ['entero', 'moneda', 'porcentaje'].includes(formato);

/**
 * @param reporte  definición del reporte (de definiciones.js)
 * @param filas    filas que devolvió la vista
 * @param destino  stream donde se escribe el PDF (la respuesta de Express)
 * @param filtro   texto del filtro aplicado, por ejemplo 'Plan: Pro' (opcional)
 */
export function generarPdf(reporte, filas, destino, filtro = null) {
  // Horizontal si la tabla tiene muchas columnas, para que no se corten
  const horizontal = reporte.columnas.length > 7;
  const doc = new PDFDocument({
    size: 'A4',
    layout: horizontal ? 'landscape' : 'portrait',
    margins: { top: 40, bottom: 50, left: 40, right: 40 },
    bufferPages: true, // guarda las páginas para numerarlas al final
    info: { Title: reporte.titulo, Author: 'KAO Fidelización' },
  });
  doc.pipe(destino);

  const izquierda = doc.page.margins.left;
  const anchoUtil = doc.page.width - doc.page.margins.left - doc.page.margins.right;
  const limiteInferior = () => doc.page.height - doc.page.margins.bottom;

  // Ancho de cada columna proporcional a su "ancho" en la definición
  const sumaAnchos = reporte.columnas.reduce((s, c) => s + c.ancho, 0);
  const anchos = reporte.columnas.map((c) => (c.ancho / sumaAnchos) * anchoUtil);

  // Alto que necesita una fila (el texto largo se parte en varias líneas)
  function altoFila(textos, negrita = false) {
    doc.font(negrita ? 'Helvetica-Bold' : 'Helvetica').fontSize(TAM_LETRA);
    const altos = textos.map((t, i) => doc.heightOfString(t, { width: anchos[i] - 2 * RELLENO }));
    return Math.max(...altos) + 2 * RELLENO;
  }

  // Dibuja una fila de celdas a partir de la posición y actual
  function dibujarFila(textos, { fondo = null, colorTexto = '#212121', negrita = false } = {}) {
    const alto = altoFila(textos, negrita);
    const y = doc.y;
    if (fondo) doc.rect(izquierda, y, anchoUtil, alto).fill(fondo);
    doc.font(negrita ? 'Helvetica-Bold' : 'Helvetica').fontSize(TAM_LETRA).fillColor(colorTexto);
    let x = izquierda;
    textos.forEach((texto, i) => {
      const align = esNumero(reporte.columnas[i].formato) ? 'right' : 'left';
      doc.text(texto, x + RELLENO, y + RELLENO, { width: anchos[i] - 2 * RELLENO, align });
      x += anchos[i];
    });
    doc.y = y + alto; // la siguiente fila empieza debajo de esta
    return alto;
  }

  // Encabezado de la tabla (se repite en cada página)
  const titulos = reporte.columnas.map((c) => c.titulo);
  function encabezadoTabla() {
    dibujarFila(titulos, { fondo: COLOR_MARCA, colorTexto: '#FFFFFF', negrita: true });
  }

  // Encabezado de página: franja con la marca y datos del reporte
  function encabezadoPagina(primera) {
    doc.rect(0, 0, doc.page.width, 28).fill(COLOR_MARCA);
    doc.rect(0, 28, doc.page.width, 3).fill(COLOR_ACENTO);
    doc.font('Helvetica-Bold').fontSize(12).fillColor('#FFFFFF')
      .text('KAO Fidelización', izquierda, 9, { lineBreak: false });
    doc.font('Helvetica').fontSize(9)
      .text(`Generado: ${generado}`, izquierda, 10, { width: anchoUtil, align: 'right', lineBreak: false });

    doc.y = 45;
    if (primera) {
      doc.font('Helvetica-Bold').fontSize(18).fillColor(COLOR_MARCA).text(reporte.titulo, izquierda, doc.y);
      doc.font('Helvetica').fontSize(10).fillColor('#546E7A').text(reporte.descripcion);
      const detalle = [`Registros: ${filas.length}`];
      if (filtro) detalle.push(`Filtro: ${filtro}`);
      doc.text(detalle.join('   ·   '));
      doc.moveDown(0.8);
    } else {
      doc.font('Helvetica-Bold').fontSize(11).fillColor(COLOR_MARCA).text(`${reporte.titulo} (continuación)`, izquierda, doc.y);
      doc.moveDown(0.5);
    }
  }

  const generado = ahora();
  encabezadoPagina(true);
  encabezadoTabla();

  // Filas de datos
  filas.forEach((fila, n) => {
    const textos = reporte.columnas.map((c) => formatear(fila[c.campo], c.formato));
    // Si la fila no cabe, nueva página con encabezados repetidos
    if (doc.y + altoFila(textos) > limiteInferior()) {
      doc.addPage();
      encabezadoPagina(false);
      encabezadoTabla();
    }
    dibujarFila(textos, { fondo: n % 2 === 1 ? COLOR_FILA_PAR : null });
  });

  if (filas.length === 0) {
    doc.font('Helvetica-Oblique').fontSize(10).fillColor('#546E7A')
      .text('No hay datos para este reporte.', izquierda, doc.y + 8);
  }

  // Fila de totales (suma de las columnas indicadas en la definición)
  if (reporte.totales.length > 0 && filas.length > 0) {
    const textos = reporte.columnas.map((c, i) => {
      if (i === 0) return 'Total';
      if (!reporte.totales.includes(c.campo)) return '';
      const suma = filas.reduce((s, f) => s + Number(f[c.campo] ?? 0), 0);
      return formatear(suma, c.formato);
    });
    if (doc.y + altoFila(textos, true) > limiteInferior()) {
      doc.addPage();
      encabezadoPagina(false);
      encabezadoTabla();
    }
    doc.moveTo(izquierda, doc.y).lineTo(izquierda + anchoUtil, doc.y).lineWidth(1).stroke(COLOR_MARCA);
    dibujarFila(textos, { fondo: '#E3E8EE', negrita: true });
  }

  // Línea de cierre de la tabla
  doc.moveTo(izquierda, doc.y).lineTo(izquierda + anchoUtil, doc.y).lineWidth(0.5).stroke(COLOR_BORDE);

  // Pie de página con número de página en todas las hojas
  const rango = doc.bufferedPageRange();
  for (let i = 0; i < rango.count; i++) {
    doc.switchToPage(rango.start + i);
    const margenAnterior = doc.page.margins.bottom;
    doc.page.margins.bottom = 0; // permite escribir en el margen sin crear otra página
    const y = doc.page.height - 32;
    doc.font('Helvetica').fontSize(8).fillColor('#78909C');
    doc.text('KAO Fidelización · CMP 4002 Base de Datos', izquierda, y, { lineBreak: false });
    doc.text(`Página ${i + 1} de ${rango.count}`, izquierda, y, { width: anchoUtil, align: 'right', lineBreak: false });
    doc.page.margins.bottom = margenAnterior;
  }

  doc.end();
}
