// Panel de marketing: indicadores rápidos (miembros por plan, ventas del mes, próximos eventos).
import { Link as RouterLink } from 'react-router-dom';
import {
  Avatar, Box, Button, Card, CardContent, Divider, Grid, LinearProgress, List, ListItem, ListItemText, Typography,
} from '@mui/material';
import GroupIcon from '@mui/icons-material/Group';
import PaidIcon from '@mui/icons-material/Paid';
import FlagIcon from '@mui/icons-material/Flag';
import WarningIcon from '@mui/icons-material/WarningAmber';
import { useDatos } from '../../hooks/useDatos';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import { fechaHora, moneda, numero } from '../../utils/formato';

export default function Panel() {
  const { datos, cargando, error, recargar } = useDatos('/admin/panel');

  if (cargando) return <Cargando texto="Cargando indicadores…" />;
  if (error) return <MensajeError mensaje={error} onReintentar={recargar} />;

  const mes = new Date().toLocaleDateString('es-EC', { month: 'long', year: 'numeric' });

  return (
    <>
      <TituloPagina titulo="Panel de marketing" subtitulo="Resumen del programa de fidelización" />

      <Grid container spacing={2} sx={{ mb: 3 }}>
        <Grid size={{ xs: 12, sm: 6, lg: 3 }}>
          <Indicador icono={<GroupIcon />} color="#0D1B2A" titulo="Miembros" valor={numero(datos.total_miembros)} />
        </Grid>
        <Grid size={{ xs: 12, sm: 6, lg: 3 }}>
          <Indicador icono={<PaidIcon />} color="#2E7D32" titulo={`Ventas de ${mes}`} valor={moneda(datos.ventas_mes.total)}
            detalle={`${datos.ventas_mes.pedidos} pedidos · ${moneda(datos.ventas_mes.descuento)} en descuentos`} />
        </Grid>
        <Grid size={{ xs: 12, sm: 6, lg: 3 }}>
          <Indicador icono={<FlagIcon />} color="#FF5722" titulo="Retos vigentes" valor={datos.retos_vigentes} />
        </Grid>
        <Grid size={{ xs: 12, sm: 6, lg: 3 }}>
          <Indicador icono={<WarningIcon />} color="#ED6C02" titulo="Productos con stock bajo (≤ 5)" valor={datos.productos_stock_bajo} />
        </Grid>
      </Grid>

      <Grid container spacing={2}>
        <Grid size={{ xs: 12, md: 5 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent>
              <Typography variant="h6" gutterBottom>Miembros por plan</Typography>
              {datos.miembros_por_plan.map((p) => {
                const pct = datos.total_miembros ? (p.miembros / datos.total_miembros) * 100 : 0;
                return (
                  <Box key={p.id_plan} sx={{ mb: 2 }}>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between' }}>
                      <Typography sx={{ fontWeight: 700, color: p.color }}>{p.nombre_plan}</Typography>
                      <Typography>{p.miembros} ({Math.round(pct)} %)</Typography>
                    </Box>
                    <LinearProgress variant="determinate" value={pct}
                      sx={{ height: 10, borderRadius: 5, bgcolor: '#EEF1F4', '& .MuiLinearProgress-bar': { bgcolor: p.color, borderRadius: 5 } }} />
                  </Box>
                );
              })}
              <Button component={RouterLink} to="/admin/miembros" size="small">Ver miembros</Button>
            </CardContent>
          </Card>
        </Grid>

        <Grid size={{ xs: 12, md: 7 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent>
              <Typography variant="h6" gutterBottom>Próximos eventos</Typography>
              {datos.proximos_eventos.length === 0 && <Vacio texto="No hay eventos programados" />}
              <List disablePadding>
                {datos.proximos_eventos.map((e, i) => (
                  <Box key={e.id_evento}>
                    {i > 0 && <Divider component="li" />}
                    <ListItem disableGutters>
                      <ListItemText primary={e.nombre_evento} secondary={`${fechaHora(e.fecha_evento)} · ${e.lugar_evento}`} />
                      <Box sx={{ minWidth: 110, textAlign: 'right' }}>
                        <Typography variant="body2" sx={{ fontWeight: 700 }}>{e.inscritos} / {e.cupo_evento}</Typography>
                        <Typography variant="caption" color="text.secondary">inscritos</Typography>
                      </Box>
                    </ListItem>
                  </Box>
                ))}
              </List>
              <Button component={RouterLink} to="/admin/eventos" size="small">Gestionar eventos</Button>
            </CardContent>
          </Card>
        </Grid>
      </Grid>
    </>
  );
}

function Indicador({ icono, color, titulo, valor, detalle }) {
  return (
    <Card sx={{ height: '100%' }}>
      <CardContent sx={{ display: 'flex', gap: 2, alignItems: 'center' }}>
        <Avatar sx={{ bgcolor: color, width: 48, height: 48 }}>{icono}</Avatar>
        <Box>
          <Typography variant="body2" color="text.secondary">{titulo}</Typography>
          <Typography variant="h5">{valor}</Typography>
          {detalle && <Typography variant="caption" color="text.secondary">{detalle}</Typography>}
        </Box>
      </CardContent>
    </Card>
  );
}
