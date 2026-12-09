// Pedidos (marketing): filtro por estado, detalle y cancelación (sp_cancelar_pedido con NULL).
import { useState } from 'react';
import {
  Box, Button, Dialog, DialogActions, DialogContent, DialogTitle, IconButton, Table, TableBody, TableCell, TableRow,
  ToggleButton, ToggleButtonGroup, Tooltip, Typography,
} from '@mui/material';
import VisibilityIcon from '@mui/icons-material/Visibility';
import CancelIcon from '@mui/icons-material/Cancel';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import DialogoConfirmar from '../../components/DialogoConfirmar';
import ChipEstadoPedido from '../../components/ChipEstadoPedido';
import { fechaHora, moneda } from '../../utils/formato';

const ESTADOS = ['PENDIENTE', 'PAGADO', 'ENVIADO', 'ENTREGADO', 'CANCELADO'];

export default function PedidosAdmin() {
  const [estado, setEstado] = useState(''); // '' = todos (el filtro lo aplica la API)
  const { datos, cargando, error, recargar } = useDatos(estado ? `/admin/pedidos?estado=${estado}` : '/admin/pedidos');
  const avisar = useAvisar();
  const [cancelar, setCancelar] = useState(null);
  const [detalle, setDetalle] = useState(null);

  async function verDetalle(id) {
    try {
      const r = await cliente.get(`/admin/pedidos/${id}`);
      setDetalle(r.data);
    } catch (err) {
      avisar(mensajeError(err), 'error');
    }
  }

  async function confirmarCancelacion() {
    try {
      await cliente.post(`/admin/pedidos/${cancelar.id_pedido}/cancelar`);
      avisar(`Pedido #${cancelar.id_pedido} cancelado; el stock fue devuelto`);
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error');
    } finally {
      setCancelar(null);
    }
  }

  const columnas = [
    { field: 'id_pedido', headerName: 'Pedido', width: 85 },
    { field: 'fecha_pedido', headerName: 'Fecha', width: 150, valueFormatter: (v) => fechaHora(v) },
    { field: 'miembro', headerName: 'Miembro', flex: 1, minWidth: 170 },
    { field: 'estado', headerName: 'Estado', width: 125, renderCell: ({ value }) => <ChipEstadoPedido estado={value} /> },
    { field: 'unidades', headerName: 'Unid.', type: 'number', width: 75 },
    { field: 'subtotal', headerName: 'Subtotal', type: 'number', width: 110, valueFormatter: (v) => moneda(v) },
    { field: 'descuento', headerName: 'Descuento', type: 'number', width: 110, valueFormatter: (v) => moneda(v) },
    { field: 'total', headerName: 'Total', type: 'number', width: 110, valueFormatter: (v) => moneda(v) },
    {
      field: 'acciones', headerName: 'Acciones', width: 100, sortable: false, filterable: false,
      renderCell: ({ row }) => (
        <Box>
          <Tooltip title="Ver detalle"><IconButton size="small" onClick={() => verDetalle(row.id_pedido)}><VisibilityIcon fontSize="small" /></IconButton></Tooltip>
          {['PAGADO', 'PENDIENTE'].includes(row.estado) && (
            <Tooltip title="Cancelar pedido"><IconButton size="small" color="error" onClick={() => setCancelar(row)}><CancelIcon fontSize="small" /></IconButton></Tooltip>
          )}
        </Box>
      ),
    },
  ];

  return (
    <>
      <TituloPagina titulo="Pedidos" subtitulo="Compras de los miembros en la tienda" />
      <Box sx={{ overflowX: 'auto', mb: 2 }}>
        <ToggleButtonGroup exclusive size="small" value={estado} onChange={(e, v) => v !== null && setEstado(v)}>
          <ToggleButton value="">Todos</ToggleButton>
          {ESTADOS.map((e) => <ToggleButton key={e} value={e}>{e}</ToggleButton>)}
        </ToggleButtonGroup>
      </Box>
      {error && <MensajeError mensaje={error} onReintentar={recargar} />}
      <Tabla
        filas={datos} columnas={columnas} idFila="id_pedido" cargando={cargando}
        initialState={{ pagination: { paginationModel: { pageSize: 10 } }, sorting: { sortModel: [{ field: 'fecha_pedido', sort: 'desc' }] } }}
      />

      {/* Detalle del pedido */}
      <Dialog open={Boolean(detalle)} onClose={() => setDetalle(null)} maxWidth="sm" fullWidth>
        <DialogTitle>
          Pedido #{detalle?.id_pedido}
          <Typography variant="body2" color="text.secondary">{detalle?.miembro} · {fechaHora(detalle?.fecha_pedido)}</Typography>
        </DialogTitle>
        <DialogContent>
          <Table size="small">
            <TableBody>
              {detalle?.detalle.map((d) => (
                <TableRow key={d.producto_id_producto}>
                  <TableCell>{d.nombre_producto}</TableCell>
                  <TableCell align="right">{d.cantidad_pedido} × {moneda(d.precio_unitario)}</TableCell>
                  <TableCell align="right">{moneda(d.subtotal_linea)}</TableCell>
                </TableRow>
              ))}
              <TableRow><TableCell colSpan={2}>Subtotal</TableCell><TableCell align="right">{moneda(detalle?.subtotal)}</TableCell></TableRow>
              <TableRow><TableCell colSpan={2}>Descuento ({detalle?.porcentaje_descuento} %)</TableCell><TableCell align="right">− {moneda(detalle?.descuento)}</TableCell></TableRow>
              <TableRow sx={{ '& td': { fontWeight: 800 } }}><TableCell colSpan={2}>Total</TableCell><TableCell align="right">{moneda(detalle?.total)}</TableCell></TableRow>
            </TableBody>
          </Table>
        </DialogContent>
        <DialogActions><Button onClick={() => setDetalle(null)}>Cerrar</Button></DialogActions>
      </Dialog>

      <DialogoConfirmar
        abierto={Boolean(cancelar)}
        titulo="Cancelar pedido"
        mensaje={`¿Cancelar el pedido #${cancelar?.id_pedido} de ${cancelar?.miembro} por ${moneda(cancelar?.total)}? El stock se devolverá.`}
        textoConfirmar="Cancelar pedido"
        onConfirmar={confirmarCancelacion}
        onCerrar={() => setCancelar(null)}
      />
    </>
  );
}
