// Eventos para el miembro: próximos (inscribirse / retirarse) y su historial.
import { useState } from 'react';
import {
  Box, Button, Card, CardActions, CardContent, Chip, Grid, LinearProgress, Tab, Tabs, Typography,
} from '@mui/material';
import CalendarMonthIcon from '@mui/icons-material/CalendarMonth';
import PlaceIcon from '@mui/icons-material/Place';
import StarIcon from '@mui/icons-material/Star';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import DialogoConfirmar from '../../components/DialogoConfirmar';
import { aDate, fechaHora, numero } from '../../utils/formato';

export default function Eventos() {
  const { datos, cargando, error, recargar } = useDatos('/eventos');
  const avisar = useAvisar();
  const [pestana, setPestana] = useState(0);
  const [confirmar, setConfirmar] = useState(null); // { evento, accion: 'inscribir' | 'retirar' }

  if (cargando) return <Cargando texto="Cargando eventos…" />;
  if (error) return <MensajeError mensaje={error} onReintentar={recargar} />;

  const ahora = new Date();
  // Próximos: programados y con fecha futura. Historial: eventos pasados en los que me inscribí.
  const proximos = datos.filter((e) => e.estado_evento === 'PROGRAMADO' && aDate(e.fecha_evento) > ahora);
  const historial = datos.filter((e) => e.inscrito && !proximos.includes(e)).reverse();
  const lista = pestana === 0 ? proximos : historial;

  // Ejecuta la inscripción (POST) o el retiro (DELETE) y refresca la lista
  async function ejecutar() {
    const { evento, accion } = confirmar;
    try {
      if (accion === 'inscribir') {
        const r = await cliente.post(`/eventos/${evento.id_evento}/inscripcion`);
        avisar(`¡Inscrito en ${evento.nombre_evento}! Quedan ${r.data.cupos_restantes} cupos`);
      } else {
        await cliente.delete(`/eventos/${evento.id_evento}/inscripcion`);
        avisar(`Te retiraste de ${evento.nombre_evento}`, 'info');
      }
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error');
    } finally {
      setConfirmar(null);
    }
  }

  return (
    <>
      <TituloPagina titulo="Eventos" subtitulo="Asiste a los eventos de KAO y suma puntos" />
      <Tabs value={pestana} onChange={(e, v) => setPestana(v)} textColor="secondary" indicatorColor="secondary" sx={{ mb: 2 }}>
        <Tab label={`Próximos (${proximos.length})`} />
        <Tab label={`Mi historial (${historial.length})`} />
      </Tabs>

      {lista.length === 0 && (
        <Vacio texto={pestana === 0 ? 'No hay eventos programados por ahora' : 'Aún no te has inscrito en eventos pasados'} />
      )}

      <Grid container spacing={2}>
        {lista.map((e) => (
          <Grid key={e.id_evento} size={{ xs: 12, sm: 6, lg: 4 }}>
            <TarjetaEvento evento={e} proximo={pestana === 0} onAccion={(accion) => setConfirmar({ evento: e, accion })} />
          </Grid>
        ))}
      </Grid>

      <DialogoConfirmar
        abierto={Boolean(confirmar)}
        titulo={confirmar?.accion === 'inscribir' ? 'Confirmar inscripción' : 'Retirarte del evento'}
        mensaje={confirmar?.accion === 'inscribir'
          ? `¿Quieres inscribirte en "${confirmar?.evento.nombre_evento}"? Ganarás ${confirmar?.evento.puntos} puntos si asistes.`
          : `¿Seguro que quieres retirarte de "${confirmar?.evento.nombre_evento}"? Liberarás tu cupo.`}
        textoConfirmar={confirmar?.accion === 'inscribir' ? 'Inscribirme' : 'Retirarme'}
        color={confirmar?.accion === 'inscribir' ? 'secondary' : 'error'}
        onConfirmar={ejecutar}
        onCerrar={() => setConfirmar(null)}
      />
    </>
  );
}

function TarjetaEvento({ evento: e, proximo, onAccion }) {
  const ocupacion = Math.round((e.inscritos / e.cupo_evento) * 100);
  return (
    <Card sx={{ height: '100%', display: 'flex', flexDirection: 'column' }}>
      <CardContent sx={{ flexGrow: 1 }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 1, mb: 1 }}>
          <Typography variant="h6" sx={{ lineHeight: 1.2 }}>{e.nombre_evento}</Typography>
          <Chip icon={<StarIcon />} label={`${numero(e.puntos)} pts`} color="secondary" size="small" />
        </Box>
        <Linea icono={<CalendarMonthIcon fontSize="small" />} texto={fechaHora(e.fecha_evento)} />
        <Linea icono={<PlaceIcon fontSize="small" />} texto={e.lugar_evento} />
        {e.descripcion && <Typography variant="body2" color="text.secondary" sx={{ mt: 1 }}>{e.descripcion}</Typography>}

        {proximo && (
          <Box sx={{ mt: 2 }}>
            <Box sx={{ display: 'flex', justifyContent: 'space-between' }}>
              <Typography variant="caption">{e.inscritos} inscritos</Typography>
              <Typography variant="caption" sx={{ fontWeight: 700 }} color={e.cupos_libres > 0 ? 'text.primary' : 'error'}>
                {e.cupos_libres > 0 ? `${e.cupos_libres} cupos libres` : 'Sin cupos'}
              </Typography>
            </Box>
            <LinearProgress variant="determinate" value={Math.min(100, ocupacion)} color={ocupacion >= 90 ? 'error' : 'secondary'} sx={{ height: 6, borderRadius: 3 }} />
          </Box>
        )}
      </CardContent>
      <CardActions sx={{ px: 2, pb: 2 }}>
        {proximo && !e.inscrito && (
          <Button variant="contained" color="secondary" fullWidth disabled={e.cupos_libres <= 0} onClick={() => onAccion('inscribir')}>
            {e.cupos_libres > 0 ? 'Inscribirme' : 'Evento lleno'}
          </Button>
        )}
        {proximo && e.inscrito === 1 && (
          <Box sx={{ display: 'flex', gap: 1, width: '100%', alignItems: 'center' }}>
            <Chip label="Inscrito" color="success" />
            <Box sx={{ flexGrow: 1 }} />
            <Button variant="outlined" color="error" onClick={() => onAccion('retirar')}>Retirarme</Button>
          </Box>
        )}
        {!proximo && <EstadoHistorial evento={e} />}
      </CardActions>
    </Card>
  );
}

// En el historial: si asistió (y ganó puntos), si no asistió o si el evento se canceló
function EstadoHistorial({ evento: e }) {
  if (e.estado_evento === 'CANCELADO') return <Chip label="Evento cancelado" />;
  if (e.asistio === 1) return <Chip label={`Asististe · +${numero(e.puntos)} pts`} color="success" />;
  if (e.estado_evento === 'FINALIZADO') return <Chip label="No se registró tu asistencia" variant="outlined" />;
  return <Chip label="Pendiente de registrar asistencia" color="info" variant="outlined" />;
}

function Linea({ icono, texto }) {
  return (
    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, color: 'text.secondary', mt: 0.5 }}>
      {icono}<Typography variant="body2">{texto}</Typography>
    </Box>
  );
}
