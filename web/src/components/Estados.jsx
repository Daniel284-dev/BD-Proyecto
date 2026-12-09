// Componentes pequeños para los estados de una pantalla: cargando, error, vacío y título.
import { Alert, Box, Button, CircularProgress, Typography } from '@mui/material';
import InboxIcon from '@mui/icons-material/Inbox';

export function Cargando({ texto = 'Cargando…' }) {
  return (
    <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 2, py: 8 }}>
      <CircularProgress color="secondary" />
      <Typography color="text.secondary">{texto}</Typography>
    </Box>
  );
}

export function MensajeError({ mensaje, onReintentar }) {
  return (
    <Alert
      severity="error"
      sx={{ my: 2 }}
      action={onReintentar ? <Button color="inherit" size="small" onClick={onReintentar}>Reintentar</Button> : null}
    >
      {mensaje}
    </Alert>
  );
}

export function Vacio({ texto = 'No hay datos para mostrar', icono = <InboxIcon sx={{ fontSize: 48 }} /> }) {
  return (
    <Box sx={{ textAlign: 'center', py: 6, color: 'text.secondary' }}>
      {icono}
      <Typography sx={{ mt: 1 }}>{texto}</Typography>
    </Box>
  );
}

// Título de página con subtítulo y espacio para botones a la derecha
export function TituloPagina({ titulo, subtitulo, children }) {
  return (
    <Box sx={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 2, mb: 3 }}>
      <Box sx={{ flexGrow: 1 }}>
        <Typography variant="h4" component="h1" sx={{ fontSize: { xs: 26, md: 32 } }}>{titulo}</Typography>
        {subtitulo && <Typography color="text.secondary">{subtitulo}</Typography>}
      </Box>
      {children}
    </Box>
  );
}
