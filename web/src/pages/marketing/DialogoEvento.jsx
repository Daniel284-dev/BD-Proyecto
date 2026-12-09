// Formulario (modal) para crear o editar un evento. Valida antes de llamar a la API.
import { useState } from 'react';
import {
  Alert, Button, CircularProgress, Dialog, DialogActions, DialogContent, DialogTitle, Grid, TextField,
} from '@mui/material';
import { DateTimePicker } from '@mui/x-date-pickers/DateTimePicker';
import dayjs from 'dayjs';
import cliente, { mensajeError } from '../../api/cliente';
import { useAvisar } from '../../context/NotificacionContext';

/** evento: null para crear, o el evento a editar */
export default function DialogoEvento({ evento, onCerrar, onGuardado }) {
  const avisar = useAvisar();
  const [form, setForm] = useState({
    nombre_evento: evento?.nombre_evento ?? '',
    descripcion: evento?.descripcion ?? '',
    lugar_evento: evento?.lugar_evento ?? '',
    cupo_evento: evento?.cupo_evento ?? '',
    puntos: evento?.puntos ?? '',
  });
  const [fecha, setFecha] = useState(evento ? dayjs(evento.fecha_evento) : null);
  const [errores, setErrores] = useState({});
  const [errorServidor, setErrorServidor] = useState('');
  const [guardando, setGuardando] = useState(false);

  const cambiar = (e) => setForm({ ...form, [e.target.name]: e.target.value });
  const esEntero = (v) => /^\d+$/.test(String(v)) && Number(v) > 0;

  // Validación en el cliente: los formularios inválidos no llegan a la API
  function validar() {
    const e = {};
    if (!form.nombre_evento.trim()) e.nombre_evento = 'Obligatorio';
    if (!form.lugar_evento.trim()) e.lugar_evento = 'Obligatorio';
    if (!esEntero(form.cupo_evento)) e.cupo_evento = 'Número entero mayor a 0';
    if (!esEntero(form.puntos)) e.puntos = 'Número entero mayor a 0';
    if (!fecha || !fecha.isValid()) e.fecha = 'Elige la fecha y hora';
    else if (!evento && fecha.isBefore(dayjs())) e.fecha = 'Un evento nuevo debe tener fecha futura';
    setErrores(e);
    return Object.keys(e).length === 0;
  }

  async function guardar() {
    setErrorServidor('');
    if (!validar()) return;
    setGuardando(true);
    const datos = {
      ...form,
      cupo_evento: Number(form.cupo_evento),
      puntos: Number(form.puntos),
      fecha_evento: fecha.format('YYYY-MM-DD HH:mm'),
    };
    try {
      if (evento) await cliente.put(`/admin/eventos/${evento.id_evento}`, datos);
      else await cliente.post('/admin/eventos', datos);
      avisar(evento ? 'Evento actualizado' : 'Evento creado');
      onGuardado();
    } catch (err) {
      setErrorServidor(mensajeError(err)); // incluye los mensajes del trigger de eventos
    } finally {
      setGuardando(false);
    }
  }

  const campo = (nombre, etiqueta, extra = {}) => ({
    name: nombre, label: etiqueta, value: form[nombre], onChange: cambiar,
    error: Boolean(errores[nombre]), helperText: errores[nombre], ...extra,
  });

  return (
    <Dialog open onClose={guardando ? undefined : onCerrar} maxWidth="sm" fullWidth>
      <DialogTitle>{evento ? 'Editar evento' : 'Nuevo evento'}</DialogTitle>
      <DialogContent>
        {errorServidor && <Alert severity="error" sx={{ mb: 2 }}>{errorServidor}</Alert>}
        <Grid container spacing={2} sx={{ mt: 0.5 }}>
          <Grid size={12}><TextField {...campo('nombre_evento', 'Nombre del evento', { autoFocus: true })} /></Grid>
          <Grid size={12}><TextField {...campo('descripcion', 'Descripción (opcional)', { multiline: true, minRows: 2 })} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <DateTimePicker
              label="Fecha y hora" value={fecha} onChange={setFecha} ampm={false} format="DD/MM/YYYY HH:mm"
              slotProps={{ textField: { size: 'small', fullWidth: true, error: Boolean(errores.fecha), helperText: errores.fecha } }}
            />
          </Grid>
          <Grid size={{ xs: 12, sm: 6 }}><TextField {...campo('lugar_evento', 'Lugar')} /></Grid>
          <Grid size={{ xs: 6 }}><TextField {...campo('cupo_evento', 'Cupo', { type: 'number' })} /></Grid>
          <Grid size={{ xs: 6 }}><TextField {...campo('puntos', 'Puntos por asistir', { type: 'number' })} /></Grid>
        </Grid>
      </DialogContent>
      <DialogActions>
        <Button onClick={onCerrar} disabled={guardando}>Cancelar</Button>
        <Button variant="contained" color="secondary" onClick={guardar} disabled={guardando}
          startIcon={guardando ? <CircularProgress size={16} color="inherit" /> : null}>
          Guardar
        </Button>
      </DialogActions>
    </Dialog>
  );
}
