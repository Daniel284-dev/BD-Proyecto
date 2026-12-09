// Registro de un miembro nuevo. Al terminar inicia sesión automáticamente.
import { useState } from 'react';
import { Link as RouterLink, useNavigate } from 'react-router-dom';
import {
  Alert, Box, Button, CircularProgress, Grid, Link, MenuItem, TextField, Typography,
} from '@mui/material';
import { DatePicker } from '@mui/x-date-pickers/DatePicker';
import dayjs from 'dayjs';
import cliente, { mensajeError } from '../api/cliente';
import { useAuth } from '../context/AuthContext';
import { useAvisar } from '../context/NotificacionContext';
import MarcoAcceso from '../components/MarcoAcceso';

const TALLAS = ['XS', 'S', 'M', 'L', 'XL', 'XXL'];
const VACIO = { nombre: '', apellido: '', cedula: '', telefono: '', email: '', password: '', confirmar: '', talla: '' };

export default function Registro() {
  const { iniciarSesion } = useAuth();
  const avisar = useAvisar();
  const navigate = useNavigate();
  const [form, setForm] = useState(VACIO);
  const [nacimiento, setNacimiento] = useState(null); // objeto dayjs o null
  const [errores, setErrores] = useState({});
  const [errorServidor, setErrorServidor] = useState('');
  const [enviando, setEnviando] = useState(false);

  const cambiar = (e) => setForm({ ...form, [e.target.name]: e.target.value });

  // Mismas reglas que la API y la base (cédula de 10 dígitos, contraseña de 8+ caracteres…)
  function validar() {
    const e = {};
    if (!form.nombre.trim()) e.nombre = 'Obligatorio';
    if (!form.apellido.trim()) e.apellido = 'Obligatorio';
    if (!/^\d{10}$/.test(form.cedula)) e.cedula = 'Debe tener 10 dígitos';
    if (form.telefono && !/^[0-9+\s-]{7,25}$/.test(form.telefono)) e.telefono = 'Teléfono no válido';
    if (!/^\S+@\S+\.\S+$/.test(form.email.trim())) e.email = 'Correo no válido';
    if (form.password.length < 8) e.password = 'Mínimo 8 caracteres';
    if (form.confirmar !== form.password) e.confirmar = 'Las contraseñas no coinciden';
    if (nacimiento && (!nacimiento.isValid() || nacimiento.isAfter(dayjs()))) e.nacimiento = 'Fecha no válida';
    setErrores(e);
    return Object.keys(e).length === 0;
  }

  async function enviar(evento) {
    evento.preventDefault();
    setErrorServidor('');
    if (!validar()) return;
    setEnviando(true);
    try {
      await cliente.post('/auth/registro', {
        email: form.email.trim(),
        password: form.password,
        cedula: form.cedula,
        nombre: form.nombre.trim(),
        apellido: form.apellido.trim(),
        telefono: form.telefono.trim() || null,
        fecha_nacimiento: nacimiento ? nacimiento.format('YYYY-MM-DD') : null,
        talla: form.talla || null,
      });
      await iniciarSesion(form.email.trim(), form.password);
      avisar('¡Bienvenido a KAO! Tu cuenta fue creada');
      navigate('/perfil', { replace: true });
    } catch (err) {
      setErrorServidor(mensajeError(err)); // por ejemplo: "Ya existe una cuenta con ese correo o esa cédula"
    } finally {
      setEnviando(false);
    }
  }

  // Propiedades comunes de cada campo de texto
  const campo = (nombre, etiqueta, extra = {}) => ({
    name: nombre, label: etiqueta, value: form[nombre], onChange: cambiar,
    error: Boolean(errores[nombre]), helperText: errores[nombre], ...extra,
  });

  return (
    <MarcoAcceso titulo="Crea tu cuenta" subtitulo="Empiezas en el plan Normal y subes con tus puntos" ancho={560}>
      <Box component="form" onSubmit={enviar} noValidate>
        {errorServidor && <Alert severity="error" sx={{ mb: 2 }}>{errorServidor}</Alert>}
        <Grid container spacing={2}>
          <Grid size={{ xs: 12, sm: 6 }}><TextField {...campo('nombre', 'Nombre', { autoFocus: true })} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}><TextField {...campo('apellido', 'Apellido')} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <TextField {...campo('cedula', 'Cédula')} slotProps={{ htmlInput: { inputMode: 'numeric', maxLength: 10 } }} />
          </Grid>
          <Grid size={{ xs: 12, sm: 6 }}><TextField {...campo('telefono', 'Teléfono (opcional)')} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <DatePicker
              label="Nacimiento (opcional)" value={nacimiento} onChange={setNacimiento}
              disableFuture format="DD/MM/YYYY"
              slotProps={{ textField: { size: 'small', fullWidth: true, error: Boolean(errores.nacimiento), helperText: errores.nacimiento } }}
            />
          </Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <TextField {...campo('talla', 'Talla (opcional)')} select>
              <MenuItem value="">Sin especificar</MenuItem>
              {TALLAS.map((t) => <MenuItem key={t} value={t}>{t}</MenuItem>)}
            </TextField>
          </Grid>
          <Grid size={12}><TextField {...campo('email', 'Correo electrónico', { type: 'email', autoComplete: 'email' })} /></Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <TextField {...campo('password', 'Contraseña', { type: 'password', autoComplete: 'new-password' })} />
          </Grid>
          <Grid size={{ xs: 12, sm: 6 }}>
            <TextField {...campo('confirmar', 'Repite la contraseña', { type: 'password', autoComplete: 'new-password' })} />
          </Grid>
        </Grid>
        <Button
          type="submit" fullWidth variant="contained" color="secondary" size="large" sx={{ mt: 3 }} disabled={enviando}
          startIcon={enviando ? <CircularProgress size={18} color="inherit" /> : null}
        >
          {enviando ? 'Creando cuenta…' : 'Registrarme'}
        </Button>
        <Typography variant="body2" sx={{ textAlign: 'center', mt: 2 }}>
          ¿Ya tienes cuenta?{' '}
          <Link component={RouterLink} to="/login" color="secondary" sx={{ fontWeight: 700 }}>Inicia sesión</Link>
        </Typography>
      </Box>
    </MarcoAcceso>
  );
}
