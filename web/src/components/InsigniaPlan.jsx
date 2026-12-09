// Insignia del plan del miembro (Normal, Pro o Extreme) con su color.
import { Chip } from '@mui/material';
import WorkspacePremiumIcon from '@mui/icons-material/WorkspacePremium';
import { COLORES_PLAN } from '../theme';

export default function InsigniaPlan({ plan, color, size = 'small' }) {
  const fondo = color || COLORES_PLAN[plan] || '#78909C';
  return (
    <Chip
      icon={<WorkspacePremiumIcon style={{ color: 'white' }} />}
      label={plan ?? '—'}
      size={size}
      sx={{ bgcolor: fondo, color: 'white', fontWeight: 700 }}
    />
  );
}
