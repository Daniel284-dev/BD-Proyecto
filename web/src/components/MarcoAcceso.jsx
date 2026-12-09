// Fondo y tarjeta compartidos por las páginas de Login y Registro.
import { Box, Card, CardContent, Typography } from '@mui/material';
import Logo from './Logo';

export default function MarcoAcceso({ titulo, subtitulo, ancho = 420, children }) {
  return (
    <Box
      sx={{
        minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', p: 2,
        // Fondo deportivo: degradado azul noche con un toque naranja
        background: 'radial-gradient(circle at 15% 20%, rgba(255,87,34,0.35), transparent 40%), linear-gradient(135deg, #0D1B2A 0%, #1B2F4A 100%)',
      }}
    >
      <Box sx={{ width: '100%', maxWidth: ancho }}>
        <Box sx={{ display: 'flex', justifyContent: 'center', mb: 2 }}>
          <Logo tamano={40} />
        </Box>
        <Card sx={{ border: 0, boxShadow: '0 20px 50px rgba(0,0,0,0.35)' }}>
          <CardContent sx={{ p: { xs: 3, sm: 4 } }}>
            <Typography variant="h5" component="h1">{titulo}</Typography>
            <Typography color="text.secondary" sx={{ mb: 3 }}>{subtitulo}</Typography>
            {children}
          </CardContent>
        </Card>
        <Typography variant="caption" sx={{ display: 'block', textAlign: 'center', mt: 2, color: 'rgba(255,255,255,0.7)' }}>
          Suma puntos en eventos y retos, sube de plan y ahorra en la tienda KAO.
        </Typography>
      </Box>
    </Box>
  );
}
