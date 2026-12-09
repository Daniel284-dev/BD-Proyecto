// Barra de progreso hacia el siguiente plan: "Te faltan X puntos para Pro".
import { Box, LinearProgress, Typography } from '@mui/material';
import { numero } from '../utils/formato';

/**
 * @param saldo   puntos actuales del miembro
 * @param planes  lista de planes ordenada por puntos_minimos (viene de /miembro/perfil)
 */
export default function BarraProgresoPlan({ saldo, planes }) {
  // Plan actual = el de mayor mínimo que el saldo alcanza; siguiente = el primero que no alcanza
  const actual = [...planes].reverse().find((p) => saldo >= p.puntos_minimos) ?? planes[0];
  const siguiente = planes.find((p) => p.puntos_minimos > saldo);

  if (!siguiente) {
    return (
      <Box>
        <LinearProgress variant="determinate" value={100} sx={barra(actual.color)} />
        <Typography variant="body2" sx={{ mt: 1, fontWeight: 600 }}>
          ¡Alcanzaste el plan máximo! Disfruta todos los beneficios de {actual.nombre_plan}.
        </Typography>
      </Box>
    );
  }

  // Porcentaje recorrido entre el mínimo del plan actual y el del siguiente
  const avance = ((saldo - actual.puntos_minimos) / (siguiente.puntos_minimos - actual.puntos_minimos)) * 100;
  const faltan = siguiente.puntos_minimos - saldo;

  return (
    <Box>
      <Box sx={{ display: 'flex', justifyContent: 'space-between', mb: 0.5 }}>
        <Typography variant="caption" sx={{ fontWeight: 700, color: actual.color }}>
          {actual.nombre_plan} · {numero(actual.puntos_minimos)}
        </Typography>
        <Typography variant="caption" sx={{ fontWeight: 700, color: siguiente.color }}>
          {siguiente.nombre_plan} · {numero(siguiente.puntos_minimos)}
        </Typography>
      </Box>
      <LinearProgress variant="determinate" value={Math.min(100, Math.max(0, avance))} sx={barra(siguiente.color)} />
      <Typography variant="body2" sx={{ mt: 1 }}>
        Te faltan <strong>{numero(faltan)} puntos</strong> para {siguiente.nombre_plan}
        {' '}({numero(siguiente.porcentaje_descuento)} % de descuento en la tienda).
      </Typography>
    </Box>
  );
}

// Estilo de la barra con el color del plan
function barra(color) {
  return {
    height: 12, borderRadius: 6, bgcolor: '#E3E8EE',
    '& .MuiLinearProgress-bar': { borderRadius: 6, bgcolor: color },
  };
}
