// Retos para el miembro: unirse y ver el avance que registra marketing.
import { useState } from 'react';
import {
  Box, Button, Card, CardActions, CardContent, Chip, CircularProgress, Grid, LinearProgress, Typography,
} from '@mui/material';
import FlagIcon from '@mui/icons-material/Flag';
import StarIcon from '@mui/icons-material/Star';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import { fecha, numero } from '../../utils/formato';

export default function Retos() {
  const { datos, cargando, error, recargar } = useDatos('/retos');
  const avisar = useAvisar();
  const [uniendo, setUniendo] = useState(null); // id del reto que se está procesando

  if (cargando) return <Cargando texto="Cargando retos…" />;
  if (error) return <MensajeError mensaje={error} onReintentar={recargar} />;

  async function unirse(reto) {
    setUniendo(reto.id_reto);
    try {
      await cliente.post(`/retos/${reto.id_reto}/participacion`);
      avisar(`¡Te uniste a "${reto.nombre_reto}"! Marketing registrará tu avance`);
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error');
    } finally {
      setUniendo(null);
    }
  }

  return (
    <>
      <TituloPagina titulo="Retos" subtitulo="Cumple la meta antes de la fecha límite y gana puntos" />
      {datos.length === 0 && <Vacio texto="No hay retos disponibles por ahora" icono={<FlagIcon sx={{ fontSize: 48 }} />} />}

      <Grid container spacing={2}>
        {datos.map((r) => {
          const avance = r.participa ? Math.min(100, (r.progreso / r.meta_reto) * 100) : 0;
          return (
            <Grid key={r.id_reto} size={{ xs: 12, sm: 6, lg: 4 }}>
              <Card sx={{ height: '100%', display: 'flex', flexDirection: 'column', opacity: r.vigente ? 1 : 0.85 }}>
                <CardContent sx={{ flexGrow: 1 }}>
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', gap: 1, mb: 1 }}>
                    <Typography variant="h6" sx={{ lineHeight: 1.2 }}>{r.nombre_reto}</Typography>
                    <Chip icon={<StarIcon />} label={`${numero(r.puntos_reto)} pts`} color="secondary" size="small" />
                  </Box>
                  <Typography variant="body2" color="text.secondary">{r.descripcion_reto}</Typography>
                  <Box sx={{ display: 'flex', gap: 1, flexWrap: 'wrap', mt: 1.5 }}>
                    <Chip size="small" variant="outlined" label={`Meta: ${numero(r.meta_reto)} ${r.unidad_reto}`} />
                    <Chip size="small" variant="outlined" label={`${fecha(r.fecha_inicio)} – ${fecha(r.fecha_fin)}`} />
                    {!r.vigente && <Chip size="small" label="Finalizado" />}
                  </Box>

                  {r.participa === 1 && (
                    <Box sx={{ mt: 2 }}>
                      <Box sx={{ display: 'flex', justifyContent: 'space-between' }}>
                        <Typography variant="caption">Tu avance: {numero(r.progreso)} / {numero(r.meta_reto)} {r.unidad_reto}</Typography>
                        <Typography variant="caption" sx={{ fontWeight: 700 }}>{Math.round(avance)} %</Typography>
                      </Box>
                      <LinearProgress
                        variant="determinate" value={avance} color={r.completado ? 'success' : 'secondary'}
                        sx={{ height: 8, borderRadius: 4 }}
                      />
                    </Box>
                  )}
                </CardContent>
                <CardActions sx={{ px: 2, pb: 2 }}>
                  {r.participa === 1 && r.completado === 1 && <Chip color="success" label={`¡Completado! +${numero(r.puntos_reto)} pts`} />}
                  {r.participa === 1 && r.completado === 0 && <Chip color="info" variant="outlined" label="Participando" />}
                  {r.participa === 0 && r.vigente === 1 && (
                    <Button
                      variant="contained" color="secondary" fullWidth onClick={() => unirse(r)} disabled={uniendo === r.id_reto}
                      startIcon={uniendo === r.id_reto ? <CircularProgress size={16} color="inherit" /> : null}
                    >
                      Unirme
                    </Button>
                  )}
                </CardActions>
              </Card>
            </Grid>
          );
        })}
      </Grid>
    </>
  );
}
