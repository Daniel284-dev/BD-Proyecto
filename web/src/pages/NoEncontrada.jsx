// Página para rutas que no existen.
import { Link as RouterLink } from 'react-router-dom';
import { Box, Button, Typography } from '@mui/material';

export default function NoEncontrada() {
  return (
    <Box sx={{ minHeight: '100vh', display: 'grid', placeItems: 'center', textAlign: 'center', p: 3 }}>
      <Box>
        <Typography variant="h2" sx={{ fontWeight: 800, color: 'secondary.main' }}>404</Typography>
        <Typography variant="h5" sx={{ mb: 2 }}>Esta página no existe</Typography>
        <Button variant="contained" component={RouterLink} to="/">Ir al inicio</Button>
      </Box>
    </Box>
  );
}
