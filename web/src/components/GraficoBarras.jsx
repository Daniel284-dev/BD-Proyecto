// Gráfico de barras horizontales hecho solo con MUI (sin librerías de gráficos).
// datos: [{ etiqueta, valor, color? }] · formato: función para mostrar el valor
import { Box, Typography } from '@mui/material';

export default function GraficoBarras({ titulo, datos, formato = (v) => v, colorBase = '#FF5722' }) {
  const maximo = Math.max(...datos.map((d) => d.valor), 1); // la barra más larga ocupa el 100 %
  return (
    <Box>
      <Typography variant="subtitle1" sx={{ fontWeight: 700 }} gutterBottom>{titulo}</Typography>
      {datos.map((d) => (
        <Box key={d.etiqueta} sx={{ display: 'flex', alignItems: 'center', gap: 1.5, mb: 1 }}>
          <Typography variant="body2" sx={{ width: { xs: 110, sm: 200 }, flexShrink: 0 }} noWrap title={d.etiqueta}>
            {d.etiqueta}
          </Typography>
          <Box sx={{ flexGrow: 1, bgcolor: '#EEF1F4', borderRadius: 1, height: 22, overflow: 'hidden' }}>
            <Box
              sx={{
                width: `${(d.valor / maximo) * 100}%`, height: '100%', bgcolor: d.color ?? colorBase,
                borderRadius: 1, transition: 'width 0.6s ease',
              }}
            />
          </Box>
          <Typography variant="body2" sx={{ fontWeight: 700, width: { xs: 80, sm: 100 }, textAlign: 'right', flexShrink: 0 }}>
            {formato(d.valor)}
          </Typography>
        </Box>
      ))}
    </Box>
  );
}
