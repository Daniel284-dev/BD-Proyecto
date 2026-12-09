// Modal con los inscritos de un evento y el botón "Registrar asistencia" (sp_registrar_asistencia).
import { useState } from 'react';
import {
  Alert, Box, Button, Chip, CircularProgress, Dialog, DialogActions, DialogContent, DialogTitle, Typography,
} from '@mui/material';
import CheckIcon from '@mui/icons-material/Check';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import Tabla from '../../components/Tabla';
import InsigniaPlan from '../../components/InsigniaPlan';
import { fechaHora, numero } from '../../utils/formato';

export default function DialogoInscritos({ evento, onCerrar }) {
  const { datos, cargando, error, recargar } = useDatos(`/admin/eventos/${evento.id_evento}/inscritos`);
  const avisar = useAvisar();
  const [procesando, setProcesando] = useState(null); // id del miembro en proceso
  const [resultado, setResultado] = useState(null);   // último resultado para mostrar arriba

  async function registrar(fila) {
    setProcesando(fila.id_miembro);
    try {
      const r = await cliente.post(`/admin/eventos/${evento.id_evento}/asistencia/${fila.id_miembro}`);
      const texto = r.data.subio_plan
        ? `${fila.miembro}: nuevo saldo ${numero(r.data.saldo)} pts. ¡Subió de ${r.data.plan_anterior} a ${r.data.plan}!`
        : `${fila.miembro}: nuevo saldo ${numero(r.data.saldo)} pts · plan ${r.data.plan}`;
      setResultado({ tipo: r.data.subio_plan ? 'success' : 'info', texto });
      avisar('Asistencia registrada');
      await recargar();
    } catch (err) {
      setResultado({ tipo: 'error', texto: mensajeError(err) }); // p. ej. "El evento todavía no se realiza"
    } finally {
      setProcesando(null);
    }
  }

  const columnas = [
    { field: 'miembro', headerName: 'Miembro', flex: 1, minWidth: 170 },
    { field: 'cedula_miembro', headerName: 'Cédula', width: 115 },
    {
      field: 'nombre_plan', headerName: 'Plan', width: 120,
      renderCell: ({ row }) => <InsigniaPlan plan={row.nombre_plan} color={row.color} />,
    },
    { field: 'fecha_inscripcion', headerName: 'Inscripción', width: 145, valueFormatter: (v) => fechaHora(v) },
    {
      field: 'asistio', headerName: 'Asistencia', width: 190, sortable: true,
      renderCell: ({ row }) => (row.asistio
        ? <Chip icon={<CheckIcon />} label="Asistió" color="success" size="small" />
        : (
          <Button size="small" variant="contained" color="secondary" disabled={procesando !== null}
            onClick={() => registrar(row)}
            startIcon={procesando === row.id_miembro ? <CircularProgress size={14} color="inherit" /> : null}>
            Registrar asistencia
          </Button>
        )),
    },
  ];

  const asistentes = datos?.filter((d) => d.asistio).length ?? 0;

  return (
    <Dialog open onClose={onCerrar} maxWidth="lg" fullWidth>
      <DialogTitle>
        Inscritos: {evento.nombre_evento}
        <Typography variant="body2" color="text.secondary">
          {fechaHora(evento.fecha_evento)} · {datos?.length ?? 0} inscritos · {asistentes} asistentes · {evento.puntos} pts por asistir
        </Typography>
      </DialogTitle>
      <DialogContent>
        {resultado && <Alert severity={resultado.tipo} sx={{ mb: 2 }} onClose={() => setResultado(null)}>{resultado.texto}</Alert>}
        {error && <Alert severity="error">{error}</Alert>}
        <Box>
          <Tabla filas={datos} columnas={columnas} idFila="id_miembro" cargando={cargando} porPagina={5} />
        </Box>
      </DialogContent>
      <DialogActions>
        <Button onClick={onCerrar}>Cerrar</Button>
      </DialogActions>
    </Dialog>
  );
}
