// Miembros (marketing): ranking con plan y saldo de puntos.
import { useDatos } from '../../hooks/useDatos';
import { MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import InsigniaPlan from '../../components/InsigniaPlan';
import { fechaHora, numero } from '../../utils/formato';

export default function Miembros() {
  const { datos, cargando, error, recargar } = useDatos('/admin/miembros');

  const columnas = [
    { field: 'posicion', headerName: 'Pos.', type: 'number', width: 70 },
    { field: 'miembro', headerName: 'Miembro', flex: 1, minWidth: 180 },
    { field: 'cedula_miembro', headerName: 'Cédula', width: 115 },
    { field: 'email_usr', headerName: 'Correo', flex: 1, minWidth: 200 },
    { field: 'plan_actual', headerName: 'Plan', width: 120, renderCell: ({ row }) => <InsigniaPlan plan={row.plan_actual} color={row.color} /> },
    { field: 'saldo_puntos', headerName: 'Puntos', type: 'number', width: 95, valueFormatter: (v) => numero(v) },
    {
      field: 'puntos_faltantes', headerName: 'Para subir', type: 'number', width: 140,
      valueFormatter: (v, row) => (row.siguiente_plan ? `${numero(v)} → ${row.siguiente_plan}` : 'Plan máximo'),
    },
    { field: 'ultimo_acceso', headerName: 'Último acceso', width: 150, valueFormatter: (v) => fechaHora(v) },
  ];

  return (
    <>
      <TituloPagina titulo="Miembros" subtitulo="Ranking de miembros por puntos" />
      {error && <MensajeError mensaje={error} onReintentar={recargar} />}
      <Tabla filas={datos} columnas={columnas} idFila="id_miembro" cargando={cargando} porPagina={25} />
    </>
  );
}
