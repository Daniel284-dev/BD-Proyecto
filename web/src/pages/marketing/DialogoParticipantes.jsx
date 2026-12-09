// Modal con los participantes de un reto y un campo para registrar su avance (sp_completar_reto).
import { useState } from 'react';
import {
  Alert, Box, Button, Chip, Dialog, DialogActions, DialogContent, DialogTitle, LinearProgress, TextField, Typography,
} from '@mui/material';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import Tabla from '../../components/Tabla';
import InsigniaPlan from '../../components/InsigniaPlan';
import { fecha, numero } from '../../utils/formato';

export default function DialogoParticipantes({ reto, onCerrar }) {
  const { datos, cargando, error, recargar } = useDatos(`/admin/retos/${reto.id_reto}/participantes`);
  const avisar = useAvisar();
  const [avances, setAvances] = useState({}); // { id_miembro: 'valor escrito' }
  const [resultado, setResultado] = useState(null);

  async function registrar(fila) {
    const valor = Number(avances[fila.id_miembro]);
    // Validación en el cliente: número mayor al avance actual
    if (!(valor > 0) || valor <= fila.progreso) {
      setResultado({ tipo: 'warning', texto: `El nuevo avance de ${fila.miembro} debe ser mayor a ${numero(fila.progreso)}` });
      return;
    }
    try {
      const r = await cliente.post(`/admin/retos/${reto.id_reto}/avance/${fila.id_miembro}`, { progreso: valor });
      setResultado({
        tipo: r.data.completado ? 'success' : 'info',
        texto: r.data.completado
          ? `¡${fila.miembro} completó el reto! Nuevo saldo ${numero(r.data.saldo)} pts · plan ${r.data.plan}`
          : `Avance de ${fila.miembro} registrado: ${numero(valor)} ${reto.unidad_reto}`,
      });
      avisar(r.data.mensaje);
      setAvances({ ...avances, [fila.id_miembro]: '' });
      await recargar();
    } catch (err) {
      setResultado({ tipo: 'error', texto: mensajeError(err) });
    }
  }

  const columnas = [
    { field: 'miembro', headerName: 'Miembro', flex: 1, minWidth: 160 },
    { field: 'nombre_plan', headerName: 'Plan', width: 120, renderCell: ({ row }) => <InsigniaPlan plan={row.nombre_plan} color={row.color} /> },
    {
      field: 'progreso', headerName: 'Avance', width: 200, type: 'number',
      renderCell: ({ row }) => (
        <Box sx={{ width: '100%', pt: 1.5 }}>
          <Typography variant="caption">{numero(row.progreso)} / {numero(reto.meta_reto)} {reto.unidad_reto}</Typography>
          <LinearProgress variant="determinate" value={Math.min(100, (row.progreso / reto.meta_reto) * 100)}
            color={row.completado ? 'success' : 'secondary'} />
        </Box>
      ),
    },
    {
      field: 'registrar', headerName: 'Registrar avance', width: 230, sortable: false, filterable: false,
      renderCell: ({ row }) => (row.completado
        ? <Chip label={`Completado ${fecha(row.fecha_completado)}`} color="success" size="small" />
        : (
          <Box sx={{ display: 'flex', gap: 1, alignItems: 'center', height: '100%' }}>
            <TextField
              size="small" type="number" placeholder="Nuevo total" value={avances[row.id_miembro] ?? ''}
              onChange={(e) => setAvances({ ...avances, [row.id_miembro]: e.target.value })}
              onKeyDown={(e) => e.stopPropagation()} // para que la tabla no capture las teclas
              sx={{ width: 120 }}
            />
            <Button size="small" variant="contained" color="secondary" onClick={() => registrar(row)}>Guardar</Button>
          </Box>
        )),
    },
  ];

  return (
    <Dialog open onClose={onCerrar} maxWidth="md" fullWidth>
      <DialogTitle>
        Participantes: {reto.nombre_reto}
        <Typography variant="body2" color="text.secondary">
          Meta {numero(reto.meta_reto)} {reto.unidad_reto} · {reto.puntos_reto} pts · {fecha(reto.fecha_inicio)} – {fecha(reto.fecha_fin)}
        </Typography>
      </DialogTitle>
      <DialogContent>
        {resultado && <Alert severity={resultado.tipo} sx={{ mb: 2 }} onClose={() => setResultado(null)}>{resultado.texto}</Alert>}
        {error && <Alert severity="error">{error}</Alert>}
        <Tabla filas={datos} columnas={columnas} idFila="id_miembro" cargando={cargando} porPagina={5} rowHeight={60} />
      </DialogContent>
      <DialogActions><Button onClick={onCerrar}>Cerrar</Button></DialogActions>
    </Dialog>
  );
}
