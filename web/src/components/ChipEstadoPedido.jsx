// Etiqueta de color para el estado de un pedido.
import { Chip } from '@mui/material';

const COLORES = {
  PENDIENTE: 'warning',
  PAGADO: 'info',
  ENVIADO: 'secondary',
  ENTREGADO: 'success',
  CANCELADO: 'default',
};

export default function ChipEstadoPedido({ estado }) {
  return <Chip label={estado} color={COLORES[estado] ?? 'default'} size="small" variant={estado === 'CANCELADO' ? 'outlined' : 'filled'} />;
}
