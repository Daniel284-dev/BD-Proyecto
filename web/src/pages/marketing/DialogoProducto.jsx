// Formulario (modal) para crear o editar un producto.
import { useState } from 'react';
import {
  Alert, Button, CircularProgress, Dialog, DialogActions, DialogContent, DialogTitle, Grid, InputAdornment, MenuItem, TextField,
} from '@mui/material';
import cliente, { mensajeError } from '../../api/cliente';
import { useAvisar } from '../../context/NotificacionContext';

export default function DialogoProducto({ producto, categorias, onCerrar, onGuardado }) {
  const avisar = useAvisar();
  const [form, setForm] = useState({
    nombre_producto: producto?.nombre_producto ?? '',
    descripcion_producto: producto?.descripcion_producto ?? '',
    precio_producto: producto?.precio_producto ?? '',
    stock_producto: producto?.stock_producto ?? '',
    id_categoria_producto: producto?.id_categoria_producto ?? '',
  });
  const [errores, setErrores] = useState({});
  const [errorServidor, setErrorServidor] = useState('');
  const [guardando, setGuardando] = useState(false);

  const cambiar = (e) => setForm({ ...form, [e.target.name]: e.target.value });

  function validar() {
    const e = {};
    if (!form.nombre_producto.trim()) e.nombre_producto = 'Obligatorio';
    if (!(Number(form.precio_producto) > 0)) e.precio_producto = 'Precio mayor a 0';
    if (!/^\d+$/.test(String(form.stock_producto))) e.stock_producto = 'Número entero de 0 o más';
    if (!form.id_categoria_producto) e.id_categoria_producto = 'Elige una categoría';
    setErrores(e);
    return Object.keys(e).length === 0;
  }

  async function guardar() {
    setErrorServidor('');
    if (!validar()) return;
    setGuardando(true);
    const datos = {
      ...form,
      precio_producto: Number(form.precio_producto),
      stock_producto: Number(form.stock_producto),
      id_categoria_producto: Number(form.id_categoria_producto),
    };
    try {
      if (producto) await cliente.put(`/admin/productos/${producto.id_producto}`, datos);
      else await cliente.post('/admin/productos', datos);
      avisar(producto ? 'Producto actualizado' : 'Producto creado');
      onGuardado();
    } catch (err) {
      setErrorServidor(mensajeError(err));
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
      <DialogTitle>{producto ? 'Editar producto' : 'Nuevo producto'}</DialogTitle>
      <DialogContent>
        {errorServidor && <Alert severity="error" sx={{ mb: 2 }}>{errorServidor}</Alert>}
        <Grid container spacing={2} sx={{ mt: 0.5 }}>
          <Grid size={12}><TextField {...campo('nombre_producto', 'Nombre', { autoFocus: true })} /></Grid>
          <Grid size={12}><TextField {...campo('descripcion_producto', 'Descripción (opcional)', { multiline: true, minRows: 2 })} /></Grid>
          <Grid size={{ xs: 12, sm: 4 }}>
            <TextField {...campo('precio_producto', 'Precio', { type: 'number' })}
              slotProps={{ input: { startAdornment: <InputAdornment position="start">$</InputAdornment> }, htmlInput: { step: '0.01', min: 0 } }} />
          </Grid>
          <Grid size={{ xs: 12, sm: 3 }}><TextField {...campo('stock_producto', 'Stock', { type: 'number' })} /></Grid>
          <Grid size={{ xs: 12, sm: 5 }}>
            <TextField {...campo('id_categoria_producto', 'Categoría')} select>
              {categorias.map((c) => <MenuItem key={c.id_categoria_producto} value={c.id_categoria_producto}>{c.nombre_cp}</MenuItem>)}
            </TextField>
          </Grid>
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
