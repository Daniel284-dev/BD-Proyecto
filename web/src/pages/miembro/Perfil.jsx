// Perfil del miembro: plan, saldo, progreso al siguiente plan, beneficios e historial de puntos.
import {
  Avatar, Box, Card, CardContent, Chip, Divider, Grid, List, ListItem, ListItemIcon, ListItemText, Typography,
} from '@mui/material';
import CheckCircleIcon from '@mui/icons-material/CheckCircle';
import EventIcon from '@mui/icons-material/Event';
import EmojiEventsIcon from '@mui/icons-material/EmojiEvents';
import { useDatos } from '../../hooks/useDatos';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import InsigniaPlan from '../../components/InsigniaPlan';
import BarraProgresoPlan from '../../components/BarraProgresoPlan';
import { fecha, fechaHora, numero } from '../../utils/formato';

export default function Perfil() {
  const perfil = useDatos('/miembro/perfil');
  const puntos = useDatos('/miembro/puntos');

  if (perfil.cargando) return <Cargando texto="Cargando tu perfil…" />;
  if (perfil.error) return <MensajeError mensaje={perfil.error} onReintentar={perfil.recargar} />;

  const { miembro, beneficios, planes } = perfil.datos;
  const iniciales = `${miembro.nombre_miembro[0]}${miembro.apellido_miembro[0]}`.toUpperCase();

  return (
    <>
      <TituloPagina titulo={`Hola, ${miembro.nombre_miembro}`} subtitulo="Este es tu resumen en KAO Fidelización" />

      <Grid container spacing={3}>
        {/* Tarjeta principal: plan y puntos */}
        <Grid size={{ xs: 12, md: 8 }}>
          <Card sx={{ overflow: 'hidden' }}>
            <Box sx={{ height: 8, bgcolor: miembro.color }} />
            <CardContent sx={{ p: 3 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2, flexWrap: 'wrap' }}>
                <Avatar sx={{ width: 64, height: 64, bgcolor: miembro.color, fontSize: 24, fontWeight: 700 }}>{iniciales}</Avatar>
                <Box sx={{ flexGrow: 1 }}>
                  <Typography variant="h5">{miembro.nombre_miembro} {miembro.apellido_miembro}</Typography>
                  <Typography color="text.secondary">{miembro.email_usr}</Typography>
                </Box>
                <InsigniaPlan plan={miembro.nombre_plan} color={miembro.color} size="medium" />
              </Box>

              <Grid container spacing={2} sx={{ my: 2 }}>
                <Grid size={{ xs: 6, sm: 4 }}>
                  <Typography variant="caption" color="text.secondary">Saldo de puntos</Typography>
                  <Typography variant="h4" sx={{ color: miembro.color }}>{numero(miembro.saldo_puntos)}</Typography>
                </Grid>
                <Grid size={{ xs: 6, sm: 4 }}>
                  <Typography variant="caption" color="text.secondary">Descuento en tienda</Typography>
                  <Typography variant="h4">{numero(miembro.porcentaje_descuento)} %</Typography>
                </Grid>
                <Grid size={{ xs: 12, sm: 4 }}>
                  <Typography variant="caption" color="text.secondary">Posición en el ranking</Typography>
                  <Typography variant="h4">#{miembro.posicion}</Typography>
                </Grid>
              </Grid>

              <BarraProgresoPlan saldo={miembro.saldo_puntos} planes={planes} />
            </CardContent>
          </Card>
        </Grid>

        {/* Beneficios del plan */}
        <Grid size={{ xs: 12, md: 4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent>
              <Typography variant="h6" gutterBottom>Beneficios de tu plan</Typography>
              {beneficios.length === 0 ? (
                <Typography color="text.secondary">Tu plan aún no tiene beneficios extra. ¡Sigue sumando puntos!</Typography>
              ) : (
                <List dense disablePadding>
                  {beneficios.map((b) => (
                    <ListItem key={b.id_beneficio} disableGutters alignItems="flex-start">
                      <ListItemIcon sx={{ minWidth: 34, mt: 0.5 }}><CheckCircleIcon sx={{ color: miembro.color }} /></ListItemIcon>
                      <ListItemText primary={b.nombre_beneficio} secondary={b.detalle_pb || b.descripcion_beneficio} />
                    </ListItem>
                  ))}
                </List>
              )}
            </CardContent>
          </Card>
        </Grid>

        {/* Datos personales */}
        <Grid size={{ xs: 12, md: 4 }}>
          <Card sx={{ height: '100%' }}>
            <CardContent>
              <Typography variant="h6" gutterBottom>Mis datos</Typography>
              <Dato etiqueta="Cédula" valor={miembro.cedula_miembro} />
              <Dato etiqueta="Teléfono" valor={miembro.telefono_miembro || '—'} />
              <Dato etiqueta="Fecha de nacimiento" valor={fecha(miembro.fecha_nacimiento)} />
              <Dato etiqueta="Talla" valor={miembro.talla || '—'} />
              <Dato etiqueta="Miembro desde" valor={fecha(miembro.fecha_registro)} />
            </CardContent>
          </Card>
        </Grid>

        {/* Historial de puntos */}
        <Grid size={{ xs: 12, md: 8 }}>
          <Card>
            <CardContent>
              <Typography variant="h6" gutterBottom>Historial de puntos</Typography>
              {puntos.cargando && <Cargando />}
              {puntos.error && <MensajeError mensaje={puntos.error} onReintentar={puntos.recargar} />}
              {puntos.datos?.length === 0 && <Vacio texto="Todavía no tienes puntos. Inscríbete en un evento o únete a un reto." />}
              <List disablePadding>
                {puntos.datos?.map((m, i) => (
                  <Box key={m.id_movimiento_puntos}>
                    {i > 0 && <Divider component="li" />}
                    <ListItem disableGutters secondaryAction={<Chip label={`+${numero(m.puntos_mov)}`} color="success" size="small" />}>
                      <ListItemIcon sx={{ minWidth: 40 }}>
                        {m.origen === 'EVENTO' ? <EventIcon color="secondary" /> : <EmojiEventsIcon color="secondary" />}
                      </ListItemIcon>
                      <ListItemText primary={m.descripcion_mov} secondary={fechaHora(m.fecha_mov)} sx={{ pr: 8 }} />
                    </ListItem>
                  </Box>
                ))}
              </List>
            </CardContent>
          </Card>
        </Grid>
      </Grid>
    </>
  );
}

function Dato({ etiqueta, valor }) {
  return (
    <Box sx={{ display: 'flex', justifyContent: 'space-between', py: 0.75, borderBottom: '1px dashed #E3E8EE' }}>
      <Typography color="text.secondary" variant="body2">{etiqueta}</Typography>
      <Typography variant="body2" sx={{ fontWeight: 600 }}>{valor}</Typography>
    </Box>
  );
}
