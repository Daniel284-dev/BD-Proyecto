// Mis pedidos: estado, totales y detalle desplegable. Se puede cancelar si está PAGADO o PENDIENTE.
import { Fragment, useState } from 'react';
import {
  Box, Button, Chip, Collapse, IconButton, Paper, Table, TableBody, TableCell, TableContainer, TableHead, TableRow, Typography,
} from '@mui/material';
import KeyboardArrowDownIcon from '@mui/icons-material/KeyboardArrowDown';
import KeyboardArrowUpIcon from '@mui/icons-material/KeyboardArrowUp';
import ReceiptLongIcon from '@mui/icons-material/ReceiptLong';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import DialogoConfirmar from '../../components/DialogoConfirmar';
import ChipEstadoPedido from '../../components/ChipEstadoPedido';
import { fechaHora, moneda, numero } from '../../utils/formato';

const CANCELABLES = ['PAGADO', 'PENDIENTE'];

export default function MisPedidos() {
  const { datos, cargando, error, recargar } = useDatos('/pedidos/mios');
  const avisar = useAvisar();
  const [abierto, setAbierto] = useState(null);   // id del pedido desplegado
  const [cancelar, setCancelar] = useState(null); // pedido a cancelar

  if (cargando) return <Cargando texto="Cargando tus pedidos…" />;
  if (error) return <MensajeError mensaje={error} onReintentar={recargar} />;

  async function confirmarCancelacion() {
    try {
      await cliente.post(`/pedidos/${cancelar.id_pedido}/cancelar`);
      avisar(`Pedido #${cancelar.id_pedido} cancelado. El stock fue devuelto a la tienda`);
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error');
    } finally {
      setCancelar(null);
    }
  }

  return (
    <>
      <TituloPagina titulo="Mis pedidos" subtitulo="Historial de tus compras en la tienda KAO" />
      {datos.length === 0 ? (
        <Vacio texto="Todavía no has comprado nada" icono={<ReceiptLongIcon sx={{ fontSize: 48 }} />} />
      ) : (
        <TableContainer component={Paper} variant="outlined">
          <Table size="small" sx={{ minWidth: 720 }}>
            <TableHead>
              <TableRow sx={{ '& th': { fontWeight: 700 } }}>
                <TableCell />
                <TableCell>Pedido</TableCell>
                <TableCell>Fecha</TableCell>
                <TableCell>Estado</TableCell>
                <TableCell align="right">Unidades</TableCell>
                <TableCell align="right">Subtotal</TableCell>
                <TableCell align="right">Descuento</TableCell>
                <TableCell align="right">Total</TableCell>
                <TableCell align="right">Acciones</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {datos.map((p) => (
                <Fragment key={p.id_pedido}>
                  <TableRow hover sx={{ '& > td': { borderBottom: abierto === p.id_pedido ? 0 : undefined } }}>
                    <TableCell padding="checkbox">
                      <IconButton size="small" onClick={() => setAbierto(abierto === p.id_pedido ? null : p.id_pedido)} aria-label="Ver detalle">
                        {abierto === p.id_pedido ? <KeyboardArrowUpIcon /> : <KeyboardArrowDownIcon />}
                      </IconButton>
                    </TableCell>
                    <TableCell>#{p.id_pedido}</TableCell>
                    <TableCell>{fechaHora(p.fecha_pedido)}</TableCell>
                    <TableCell><ChipEstadoPedido estado={p.estado} /></TableCell>
                    <TableCell align="right">{p.unidades}</TableCell>
                    <TableCell align="right">{moneda(p.subtotal)}</TableCell>
                    <TableCell align="right">
                      {moneda(p.descuento)} <Typography component="span" variant="caption" color="text.secondary">({numero(p.porcentaje_descuento)} %)</Typography>
                    </TableCell>
                    <TableCell align="right"><strong>{moneda(p.total)}</strong></TableCell>
                    <TableCell align="right">
                      {CANCELABLES.includes(p.estado) && (
                        <Button size="small" color="error" onClick={() => setCancelar(p)}>Cancelar</Button>
                      )}
                    </TableCell>
                  </TableRow>
                  <TableRow>
                    <TableCell colSpan={9} sx={{ py: 0, bgcolor: '#FAFBFC' }}>
                      <Collapse in={abierto === p.id_pedido} unmountOnExit>
                        <Box sx={{ py: 2, px: { xs: 0, sm: 6 } }}>
                          <Typography variant="subtitle2" gutterBottom>Productos del pedido</Typography>
                          <Table size="small">
                            <TableBody>
                              {p.detalle.map((d) => (
                                <TableRow key={d.producto_id_producto}>
                                  <TableCell>{d.nombre_producto}</TableCell>
                                  <TableCell align="right">{d.cantidad_pedido} × {moneda(d.precio_unitario)}</TableCell>
                                  <TableCell align="right">{moneda(d.subtotal_linea)}</TableCell>
                                </TableRow>
                              ))}
                            </TableBody>
                          </Table>
                        </Box>
                      </Collapse>
                    </TableCell>
                  </TableRow>
                </Fragment>
              ))}
            </TableBody>
          </Table>
        </TableContainer>
      )}

      <DialogoConfirmar
        abierto={Boolean(cancelar)}
        titulo="Cancelar pedido"
        mensaje={`¿Seguro que quieres cancelar el pedido #${cancelar?.id_pedido} por ${moneda(cancelar?.total)}? Los productos vuelven al stock.`}
        textoConfirmar="Cancelar pedido"
        onConfirmar={confirmarCancelacion}
        onCerrar={() => setCancelar(null)}
      />
    </>
  );
}
