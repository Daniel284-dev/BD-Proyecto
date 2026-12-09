// Gestión de eventos (marketing): tabla, crear/editar, cambiar estado, eliminar e inscritos.
import { useState } from 'react';
import { Box, Button, Chip, IconButton, Menu, MenuItem, Tooltip } from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import EditIcon from '@mui/icons-material/Edit';
import DeleteIcon from '@mui/icons-material/Delete';
import PeopleIcon from '@mui/icons-material/People';
import SwapHorizIcon from '@mui/icons-material/SwapHoriz';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import DialogoConfirmar from '../../components/DialogoConfirmar';
import DialogoEvento from './DialogoEvento';
import DialogoInscritos from './DialogoInscritos';
import { fechaHora } from '../../utils/formato';

const COLOR_ESTADO = { PROGRAMADO: 'info', FINALIZADO: 'success', CANCELADO: 'default' };

export default function EventosAdmin() {
  const { datos, cargando, error, recargar } = useDatos('/admin/eventos');
  const avisar = useAvisar();
  const [editando, setEditando] = useState(null);   // null = cerrado, {} = nuevo, evento = editar
  const [inscritosDe, setInscritosDe] = useState(null);
  const [eliminar, setEliminar] = useState(null);
  const [menuEstado, setMenuEstado] = useState(null); // { ancla, evento }
  const [cambioEstado, setCambioEstado] = useState(null); // { evento, estado }

  async function confirmarEliminar() {
    try {
      await cliente.delete(`/admin/eventos/${eliminar.id_evento}`);
      avisar('Evento eliminado');
      await recargar();
    } catch (err) {
      // Si tiene inscritos, aquí llega el mensaje del trigger trg_evento_no_borrar
      avisar(mensajeError(err), 'error');
    } finally {
      setEliminar(null);
    }
  }

  async function confirmarEstado() {
    const { evento, estado } = cambioEstado;
    try {
      await cliente.patch(`/admin/eventos/${evento.id_evento}/estado`, { estado });
      avisar(`"${evento.nombre_evento}" ahora está ${estado}`);
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error'); // mensajes de trg_evento_valida_cambios
    } finally {
      setCambioEstado(null);
    }
  }

  const columnas = [
    { field: 'nombre_evento', headerName: 'Evento', flex: 1, minWidth: 170 },
    {
      field: 'acciones', headerName: 'Acciones', width: 170, sortable: false, filterable: false,
      renderCell: ({ row }) => (
        <Box>
          <Tooltip title="Inscritos y asistencia"><IconButton size="small" onClick={() => setInscritosDe(row)}><PeopleIcon fontSize="small" /></IconButton></Tooltip>
          <Tooltip title="Editar"><IconButton size="small" onClick={() => setEditando(row)}><EditIcon fontSize="small" /></IconButton></Tooltip>
          <Tooltip title="Cambiar estado">
            <IconButton size="small" onClick={(e) => setMenuEstado({ ancla: e.currentTarget, evento: row })}><SwapHorizIcon fontSize="small" /></IconButton>
          </Tooltip>
          <Tooltip title="Eliminar"><IconButton size="small" color="error" onClick={() => setEliminar(row)}><DeleteIcon fontSize="small" /></IconButton></Tooltip>
        </Box>
      ),
    },
    { field: 'fecha_evento', headerName: 'Fecha', width: 140, valueFormatter: (v) => fechaHora(v) },
    { field: 'lugar_evento', headerName: 'Lugar', flex: 1, minWidth: 120 },
    { field: 'cupo_evento', headerName: 'Cupo', type: 'number', width: 70 },
    { field: 'inscritos', headerName: 'Inscritos', type: 'number', width: 90 },
    { field: 'asistentes', headerName: 'Asist.', type: 'number', width: 80 },
    { field: 'puntos', headerName: 'Puntos', type: 'number', width: 80 },
    {
      field: 'estado_evento', headerName: 'Estado', width: 140,
      renderCell: ({ value }) => <Chip label={value} color={COLOR_ESTADO[value]} size="small" />,
    },
  ];

  return (
    <>
      <TituloPagina titulo="Eventos" subtitulo="Crea eventos, registra asistencias y entrega puntos">
        <Button variant="contained" color="secondary" startIcon={<AddIcon />} onClick={() => setEditando({})}>Nuevo evento</Button>
      </TituloPagina>
      {error && <MensajeError mensaje={error} onReintentar={recargar} />}
      <Tabla filas={datos} columnas={columnas} idFila="id_evento" cargando={cargando} />

      {/* Menú para elegir el nuevo estado */}
      <Menu anchorEl={menuEstado?.ancla} open={Boolean(menuEstado)} onClose={() => setMenuEstado(null)}>
        {['PROGRAMADO', 'FINALIZADO', 'CANCELADO']
          .filter((estado) => estado !== menuEstado?.evento.estado_evento)
          .map((estado) => (
            <MenuItem key={estado} onClick={() => { setCambioEstado({ evento: menuEstado.evento, estado }); setMenuEstado(null); }}>
              Cambiar a {estado}
            </MenuItem>
          ))}
      </Menu>

      {editando && (
        <DialogoEvento
          evento={editando.id_evento ? editando : null}
          onCerrar={() => setEditando(null)}
          onGuardado={() => { setEditando(null); recargar(); }}
        />
      )}
      {inscritosDe && <DialogoInscritos evento={inscritosDe} onCerrar={() => { setInscritosDe(null); recargar(); }} />}

      <DialogoConfirmar
        abierto={Boolean(eliminar)}
        titulo="Eliminar evento"
        mensaje={`¿Eliminar "${eliminar?.nombre_evento}"? Solo se pueden eliminar eventos sin inscritos; los demás se cancelan.`}
        textoConfirmar="Eliminar"
        onConfirmar={confirmarEliminar}
        onCerrar={() => setEliminar(null)}
      />
      <DialogoConfirmar
        abierto={Boolean(cambioEstado)}
        titulo="Cambiar estado"
        mensaje={`¿Cambiar "${cambioEstado?.evento.nombre_evento}" a ${cambioEstado?.estado}?${cambioEstado?.estado === 'CANCELADO' ? ' Un evento cancelado no se puede reactivar.' : ''}`}
        textoConfirmar="Cambiar"
        color={cambioEstado?.estado === 'CANCELADO' ? 'error' : 'primary'}
        onConfirmar={confirmarEstado}
        onCerrar={() => setCambioEstado(null)}
      />
    </>
  );
}
