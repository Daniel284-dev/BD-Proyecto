// Gestión de retos (marketing): tabla, crear/editar y participantes con registro de avance.
import { useState } from 'react';
import { Box, Button, Chip, IconButton, Tooltip } from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import EditIcon from '@mui/icons-material/Edit';
import PeopleIcon from '@mui/icons-material/People';
import { useDatos } from '../../hooks/useDatos';
import { MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import DialogoReto from './DialogoReto';
import DialogoParticipantes from './DialogoParticipantes';
import dayjs from 'dayjs';
import { fecha, numero } from '../../utils/formato';

export default function RetosAdmin() {
  const { datos, cargando, error, recargar } = useDatos('/admin/retos');
  const [editando, setEditando] = useState(null);        // null cerrado, {} nuevo, reto = editar
  const [participantesDe, setParticipantesDe] = useState(null);

  const hoy = dayjs().format('YYYY-MM-DD'); // fecha local (no UTC)
  const estadoReto = (r) => (hoy < r.fecha_inicio ? 'Próximo' : hoy > r.fecha_fin ? 'Terminado' : 'Vigente');

  const columnas = [
    { field: 'nombre_reto', headerName: 'Reto', flex: 1, minWidth: 200 },
    {
      field: 'acciones', headerName: 'Acciones', width: 110, sortable: false, filterable: false,
      renderCell: ({ row }) => (
        <Box>
          <Tooltip title="Participantes y avance"><IconButton size="small" onClick={() => setParticipantesDe(row)}><PeopleIcon fontSize="small" /></IconButton></Tooltip>
          <Tooltip title="Editar"><IconButton size="small" onClick={() => setEditando(row)}><EditIcon fontSize="small" /></IconButton></Tooltip>
        </Box>
      ),
    },
    { field: 'fecha_inicio', headerName: 'Inicio', width: 110, valueFormatter: (v) => fecha(v) },
    { field: 'fecha_fin', headerName: 'Fin', width: 110, valueFormatter: (v) => fecha(v) },
    { field: 'meta_reto', headerName: 'Meta', width: 140, valueGetter: (v, row) => `${numero(row.meta_reto)} ${row.unidad_reto}` },
    { field: 'puntos_reto', headerName: 'Puntos', type: 'number', width: 90 },
    { field: 'participantes', headerName: 'Participantes', type: 'number', width: 120 },
    { field: 'completados', headerName: 'Completados', type: 'number', width: 115 },
    {
      field: 'estado', headerName: 'Estado', width: 115, valueGetter: (v, row) => estadoReto(row),
      renderCell: ({ value }) => <Chip size="small" label={value} color={value === 'Vigente' ? 'success' : value === 'Próximo' ? 'info' : 'default'} />,
    },
  ];

  return (
    <>
      <TituloPagina titulo="Retos" subtitulo="Crea retos y registra el avance de los participantes">
        <Button variant="contained" color="secondary" startIcon={<AddIcon />} onClick={() => setEditando({})}>Nuevo reto</Button>
      </TituloPagina>
      {error && <MensajeError mensaje={error} onReintentar={recargar} />}
      <Tabla filas={datos} columnas={columnas} idFila="id_reto" cargando={cargando} />

      {editando && (
        <DialogoReto
          reto={editando.id_reto ? editando : null}
          onCerrar={() => setEditando(null)}
          onGuardado={() => { setEditando(null); recargar(); }}
        />
      )}
      {participantesDe && <DialogoParticipantes reto={participantesDe} onCerrar={() => { setParticipantesDe(null); recargar(); }} />}
    </>
  );
}
