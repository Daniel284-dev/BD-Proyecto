// Inicio de sesión. El miembro va a /perfil y marketing a /admin.
import { useState } from 'react';
import { Link as RouterLink, useNavigate } from 'react-router-dom';
import { Alert, Box, Button, CircularProgress, IconButton, InputAdornment, Link, TextField, Typography } from '@mui/material';
import Visibility from '@mui/icons-material/Visibility';
import VisibilityOff from '@mui/icons-material/VisibilityOff';
import { useAuth, inicioSegunRol } from '../context/AuthContext';
import { mensajeError } from '../api/cliente';
import MarcoAcceso from '../components/MarcoAcceso';

export default function Login() {
  const { iniciarSesion } = useAuth();
  const navigate = useNavigate();
  const [form, setForm] = useState({ email: '', password: '' });
  const [errores, setErrores] = useState({});
  const [errorServidor, setErrorServidor] = useState('');
  const [verClave, setVerClave] = useState(false);
  const [enviando, setEnviando] = useState(false);

  const cambiar = (e) => setForm({ ...form, [e.target.name]: e.target.value });

  // Validación en el navegador antes de llamar a la API
  function validar() {
    const e = {};
    if (!/^\S+@\S+\.\S+$/.test(form.email.trim())) e.email = 'Escribe un correo válido';
    if (!form.password) e.password = 'Escribe tu contraseña';
    setErrores(e);
    return Object.keys(e).length === 0;
  }

  async function enviar(evento) {
    evento.preventDefault();
    setErrorServidor('');
    if (!validar()) return;
    setEnviando(true);
    try {
      const usuario = await iniciarSesion(form.email.trim(), form.password);
      navigate(inicioSegunRol(usuario.rol), { replace: true });
    } catch (err) {
      setErrorServidor(mensajeError(err)); // por ejemplo: "Correo o contraseña incorrectos"
    } finally {
      setEnviando(false);
    }
  }

  return (
    <MarcoAcceso titulo="Bienvenido de vuelta" subtitulo="Ingresa a tu cuenta de KAO Fidelización">
      <Box component="form" onSubmit={enviar} noValidate sx={{ display: 'grid', gap: 2 }}>
        {errorServidor && <Alert severity="error">{errorServidor}</Alert>}
        <TextField
          label="Correo electrónico" name="email" type="email" autoComplete="email" autoFocus
          value={form.email} onChange={cambiar} error={Boolean(errores.email)} helperText={errores.email}
        />
        <TextField
          label="Contraseña" name="password" type={verClave ? 'text' : 'password'} autoComplete="current-password"
          value={form.password} onChange={cambiar} error={Boolean(errores.password)} helperText={errores.password}
          slotProps={{
            input: {
              endAdornment: (
                <InputAdornment position="end">
                  <IconButton onClick={() => setVerClave(!verClave)} edge="end" aria-label="Mostrar u ocultar contraseña">
                    {verClave ? <VisibilityOff /> : <Visibility />}
                  </IconButton>
                </InputAdornment>
              ),
            },
          }}
        />
        <Button
          type="submit" variant="contained" color="secondary" size="large" disabled={enviando}
          startIcon={enviando ? <CircularProgress size={18} color="inherit" /> : null}
        >
          {enviando ? 'Ingresando…' : 'Iniciar sesión'}
        </Button>
        <Typography variant="body2" sx={{ textAlign: 'center' }}>
          ¿Todavía no eres miembro?{' '}
          <Link component={RouterLink} to="/registro" color="secondary" sx={{ fontWeight: 700 }}>Regístrate gratis</Link>
        </Typography>
      </Box>
    </MarcoAcceso>
  );
}
