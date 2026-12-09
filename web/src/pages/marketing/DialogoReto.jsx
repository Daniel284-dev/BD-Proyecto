// Formulario (modal) para crear o editar un reto. Valida fecha fin ≥ inicio y números > 0.
import { useState } from 'react';
import {
  Alert, Button, CircularProgress, Dialog, DialogActions, DialogContent, DialogTitle, Grid, TextField,
} from '@mui/material';
import { DatePicker } from '@mui/x-date-pickers/DatePicker';
import dayjs from 'dayjs';
import cliente, { mensajeError } from '../../api/cliente';
import { useAvisar } from '../../context/NotificacionContext';

/** reto: null para crear, o el reto a editar */
export default function DialogoReto({ reto, onCerrar, onGuardado }) {
  const avisar = useAvisar();
  const [form, setForm] = useState({
    nombre_reto: reto?.nombre_reto ?? '',
    descripcion_reto: reto?.descripcion_reto ?? '',
    meta_reto: reto?.meta_reto ?? '',
    unidad_reto: reto?.unidad_reto ?? '',
    puntos_reto: reto?.puntos_reto ?? '',
  });
  const [inicio, setInicio] = useState(reto ? dayjs(reto.fecha_inicio) : null);
  const [fin, setFin] = useState(reto ? dayjs(reto.fecha_fin) : null);
  const [errores, setErrores] = useState({});
  const [errorServidor, setErrorServidor] = useState('');
  const [guardando, setGuardando] = useState(false);

  const cambiar = (e) => setForm({ ...form, [e.target.name]: e.target.value });

  function validar() {
    const e = {};
    if (!form.nombre_reto.trim()) e.nombre_reto = 'Obligatorio';
    if (!form.unidad_reto.trim()) e.unidad_reto = 'Obligatorio (km, días, sesiones…)';
    if (!(Number(form.meta_reto) > 0)) e.meta_reto = 'Número mayor a 0';
    if (!/^\d+$/.test(String(form.puntos_reto)) || Number(form.puntos_reto) <= 0) e.puntos_reto = 'Número entero mayor a 0';
    if (!inicio || !inicio.isValid()) e.inicio = 'Elige la fecha de inicio';
    if (!fin || !fin.isValid()) e.fin = 'Elige la fecha de fin';
    else if (inicio?.isValid() && fin.isBefore(inicio, 'day')) e.fin = 'La fecha de fin no puede ser anterior al inicio';
    setErrores(e);
    return Object.keys(e).length === 0;
  }

  async function guardar() {
    setErrorServidor('');
    if (!validar()) return;
    setGuardando(true);
    const datos = {
      ...form,
      meta_reto: Number(form.meta_reto),
      puntos_reto: Number(form.puntos_reto),
      fecha_inicio: inicio.format('YYYY-MM-DD'),
      fecha_fin: fin.format('YYYY-MM-DD'),
    };
    try {
      if (reto) await cliente.put(`/admin/retos/${reto.id_reto}`, datos);
      else await cliente.post('/admin/retos', datos);
      avisar(reto ? 'Reto actualizado' : 'Reto creado');
      onGuardado();
    } catch (err) {
      setErrorServidor(mensajeError(err)); // p. ej. mensaje de trg_reto_valida_cambios
    } finally {
      setGuardando(false);
    }
  }

  const campo = (nombre, etiqueta, extra = {}) => ({
    name: nombre, label: etiqueta, value: form[nombre], onChange: cambiar,
    error: Boolean(errores[nombre]), helperText: errores[nombre], ...extra,
  });
  const fechaProps = (clave) => ({
    format: 'DD/MM/YYYY',
    slotProps: { textField: { size: 'small', fullWidth: true, error: Boolean(errores[clave]), helperText: errores[clave] } },
  });

  return (
    <Dialog open onClose={guardando ? undefined : onCerrar} maxWidth="sm" fullWidth>
      <DialogTitle>{reto ? 'Editar reto' : 'Nuevo reto'}</DialogTitle>
      <DialogContent>
        {errorServidor && <Alert severity="error" sx={{ mb: 2 }}>{errorServidor}</Alert>}
        <Grid container spacing={2} sx={{ mt: 0.5 }}>
          <Grid size={12}><TextField {...campo('nombre_reto', 'Nombre del reto', { autoFocus: true })} /></Grid>
          <Grid size={12}><TextField {...campo('descripcion_reto', 'Descripción (opcional)', { multiline: true, minRows: 2 })} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}><DatePicker label="Inicio" value={inicio} onChange={setInicio} {...fechaProps('inicio')} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}><DatePicker label="Fin" value={fin} onChange={setFin} minDate={inicio ?? undefined} {...fechaProps('fin')} /></Grid>
          <Grid size={{ xs: 6, sm: 4 }}><TextField {...campo('meta_reto', 'Meta', { type: 'number' })} /></Grid>
          <Grid size={{ xs: 6, sm: 4 }}><TextField {...campo('unidad_reto', 'Unidad')} /></Grid>
          <Grid size={{ xs: 12, sm: 4 }}><TextField {...campo('puntos_reto', 'Puntos', { type: 'number' })} /></Grid>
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
