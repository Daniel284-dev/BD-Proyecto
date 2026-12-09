// Reportes (marketing): selector de los 5 reportes, tabla con los datos, gráfico y descarga en PDF.
import { useState } from 'react';
import {
  Box, Button, Card, CardContent, CircularProgress, MenuItem, Tab, Tabs, TextField, Typography,
} from '@mui/material';
import PictureAsPdfIcon from '@mui/icons-material/PictureAsPdf';
import dayjs from 'dayjs';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { Cargando, MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import GraficoBarras from '../../components/GraficoBarras';
import { COLORES_PLAN } from '../../theme';
import { fecha, fechaHora, moneda, numero } from '../../utils/formato';

// Formatea un valor según el tipo de columna que define la API
function formatear(valor, formato) {
  if (valor === null || valor === undefined) return '—';
  if (formato === 'moneda') return moneda(valor);
  if (formato === 'porcentaje') return `${numero(valor)} %`;
  if (formato === 'entero') return numero(valor);
  if (formato === 'fecha') return fecha(valor);
  if (formato === 'fechaHora') return fechaHora(valor);
  return valor;
}

export default function Reportes() {
  const lista = useDatos('/reportes');
  const [indice, setIndice] = useState(0);
  const [filtro, setFiltro] = useState('');

  if (lista.cargando) return <Cargando texto="Cargando reportes…" />;
  if (lista.error) return <MensajeError mensaje={lista.error} onReintentar={lista.recargar} />;

  const reporte = lista.datos[indice];

  return (
    <>
      <TituloPagina titulo="Reportes" subtitulo="Consultas sobre las vistas de la base de datos, con descarga en PDF" />
      <Tabs
        value={indice} onChange={(e, v) => { setIndice(v); setFiltro(''); }}
        variant="scrollable" scrollButtons="auto" textColor="secondary" indicatorColor="secondary" sx={{ mb: 2 }}
      >
        {lista.datos.map((r) => <Tab key={r.clave} label={r.titulo} />)}
      </Tabs>
      {/* key: al cambiar de reporte se vuelve a montar y carga sus datos */}
      <DetalleReporte key={`${reporte.clave}-${filtro}`} reporte={reporte} filtro={filtro} setFiltro={setFiltro} />
    </>
  );
}

function DetalleReporte({ reporte, filtro, setFiltro }) {
  const avisar = useAvisar();
  const [descargando, setDescargando] = useState(false);

  // Parámetro de filtro opcional (por ejemplo ?plan=Pro); lo valida la API contra su lista blanca
  const consulta = filtro && reporte.filtro ? `?${reporte.filtro.parametro}=${encodeURIComponent(filtro)}` : '';
  const { datos, cargando, error, recargar } = useDatos(`/reportes/${reporte.clave}${consulta}`);

  // Descarga el PDF con el token (por eso no se usa un enlace directo)
  async function descargarPdf() {
    setDescargando(true);
    try {
      const r = await cliente.get(`/reportes/${reporte.clave}/pdf${consulta}`, { responseType: 'blob' });
      const url = URL.createObjectURL(r.data);
      const enlace = document.createElement('a');
      enlace.href = url;
      enlace.download = `kao-${reporte.clave}-${dayjs().format('YYYY-MM-DD')}.pdf`;
      document.body.appendChild(enlace);
      enlace.click();
      enlace.remove();
      URL.revokeObjectURL(url);
      avisar('PDF descargado');
    } catch (err) {
      // Con responseType 'blob' el error también llega como blob: se lee como texto
      let mensaje = mensajeError(err);
      if (err.response?.data instanceof Blob) {
        try { mensaje = JSON.parse(await err.response.data.text()).error ?? mensaje; } catch { /* se deja el mensaje genérico */ }
      }
      avisar(mensaje, 'error');
    } finally {
      setDescargando(false);
    }
  }

  // Columnas del DataGrid a partir de la definición que envía la API
  const columnas = reporte.columnas.map((c) => ({
    field: c.campo,
    headerName: c.titulo,
    type: ['entero', 'moneda', 'porcentaje'].includes(c.formato) ? 'number' : 'string',
    flex: c.formato === 'texto' ? 1 : undefined,
    minWidth: c.formato === 'texto' ? 150 : 115,
    valueFormatter: (v) => formatear(v, c.formato),
  }));
  const filas = (datos?.filas ?? []).map((f, i) => ({ ...f, _id: i }));

  return (
    <>
      <Card sx={{ mb: 2 }}>
        <CardContent sx={{ display: 'flex', flexWrap: 'wrap', gap: 2, alignItems: 'center' }}>
          <Box sx={{ flexGrow: 1, minWidth: 220 }}>
            <Typography variant="h6">{reporte.titulo}</Typography>
            <Typography variant="body2" color="text.secondary">{reporte.descripcion}</Typography>
          </Box>
          {reporte.filtro && (
            <TextField select label={reporte.filtro.etiqueta} value={filtro} onChange={(e) => setFiltro(e.target.value)} sx={{ width: 180 }}>
              <MenuItem value="">Todos</MenuItem>
              {reporte.filtro.opciones.map((o) => <MenuItem key={o} value={o}>{o}</MenuItem>)}
            </TextField>
          )}
          <Button
            variant="contained" color="secondary" onClick={descargarPdf} disabled={descargando}
            startIcon={descargando ? <CircularProgress size={18} color="inherit" /> : <PictureAsPdfIcon />}
          >
            Descargar PDF
          </Button>
        </CardContent>
      </Card>

      {error && <MensajeError mensaje={error} onReintentar={recargar} />}

      {/* Gráfico para ventas por plan y productos más vendidos */}
      {!cargando && filas.length > 0 && <Grafico clave={reporte.clave} filas={filas} />}

      <Tabla filas={filas} columnas={columnas} idFila="_id" cargando={cargando} />
    </>
  );
}

function Grafico({ clave, filas }) {
  let contenido = null;
  if (clave === 'ventas-plan') {
    contenido = (
      <GraficoBarras
        titulo="Ventas netas por plan"
        datos={filas.map((f) => ({ etiqueta: f.nombre_plan, valor: f.ventas_netas, color: COLORES_PLAN[f.nombre_plan] }))}
        formato={moneda}
      />
    );
  } else if (clave === 'productos') {
    contenido = (
      <GraficoBarras
        titulo="Top 10 productos por unidades vendidas"
        datos={[...filas].sort((a, b) => b.unidades_vendidas - a.unidades_vendidas).slice(0, 10)
          .map((f) => ({ etiqueta: f.nombre_producto, valor: f.unidades_vendidas }))}
        formato={(v) => `${numero(v)} u.`}
      />
    );
  }
  if (!contenido) return null;
  return <Card sx={{ mb: 2 }}><CardContent>{contenido}</CardContent></Card>;
}
