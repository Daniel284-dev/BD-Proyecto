// Logo de KAO (montañas en naranja) con el nombre del programa.
import { Box, Typography } from '@mui/material';

export default function Logo({ color = 'white', tamano = 32 }) {
  return (
    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
      <svg width={tamano} height={tamano} viewBox="0 0 64 64" aria-hidden="true">
        <rect width="64" height="64" rx="14" fill="#FF5722" />
        <path d="M14 46 L30 18 L36 28 L42 18 L50 46" fill="none" stroke="#FFFFFF" strokeWidth="6"
          strokeLinecap="round" strokeLinejoin="round" />
      </svg>
      <Typography sx={{ fontWeight: 800, letterSpacing: 2, color }}>KAO</Typography>
      <Typography sx={{ fontWeight: 500, color, opacity: 0.8, display: { xs: 'none', sm: 'block' } }}>
        Fidelización
      </Typography>
    </Box>
  );
}
