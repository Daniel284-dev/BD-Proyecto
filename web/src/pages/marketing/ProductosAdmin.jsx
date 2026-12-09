// Gestión de productos (marketing): stock resaltado, crear/editar y activar/desactivar.
// Los productos no se borran: se desactivan para conservar el historial de pedidos.
import { useState } from 'react';
import { Button, Chip, IconButton, Switch, Tooltip } from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import EditIcon from '@mui/icons-material/Edit';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { MensajeError, TituloPagina } from '../../components/Estados';
import Tabla from '../../components/Tabla';
import DialogoConfirmar from '../../components/DialogoConfirmar';
import DialogoProducto from './DialogoProducto';
import { moneda } from '../../utils/formato';

export default function ProductosAdmin() {
  const { datos, cargando, error, recargar } = useDatos('/admin/productos');
  const categorias = useDatos('/admin/categorias');
  const avisar = useAvisar();
  const [editando, setEditando] = useState(null);
  const [desactivar, setDesactivar] = useState(null);

  async function cambiarEstado(producto, activo) {
    try {
      await cliente.patch(`/admin/productos/${producto.id_producto}/estado`, { activo });
      avisar(activo ? `${producto.nombre_producto} activado` : `${producto.nombre_producto} desactivado`);
      await recargar();
    } catch (err) {
      avisar(mensajeError(err), 'error');
    }
  }

  const columnas = [
    { field: 'id_producto', headerName: 'ID', width: 70 },
    { field: 'nombre_producto', headerName: 'Producto', flex: 1, minWidth: 200 },
    { field: 'categoria', headerName: 'Categoría', width: 130 },
    { field: 'precio_producto', headerName: 'Precio', type: 'number', width: 110, valueFormatter: (v) => moneda(v) },
    {
      field: 'stock_producto', headerName: 'Stock', type: 'number', width: 110,
      // Resaltado: rojo si está agotado, naranja si quedan 5 o menos
      renderCell: ({ value }) => (value === 0
        ? <Chip label="Agotado" color="error" size="small" />
        : value <= 5 ? <Chip label={value} color="warning" size="small" /> : value),
    },
    {
      field: 'estado_producto', headerName: 'Activo', width: 100, type: 'boolean',
      valueGetter: (v) => v === 1,
      renderCell: ({ row }) => (
        <Switch
          checked={row.estado_producto === 1} color="secondary"
          onChange={(e) => (e.target.checked ? cambiarEstado(row, true) : setDesactivar(row))}
          slotProps={{ input: { 'aria-label': 'Producto activo' } }}
        />
      ),
    },
    {
      field: 'acciones', headerName: '', width: 70, sortable: false, filterable: false,
      renderCell: ({ row }) => (
        <Tooltip title="Editar"><IconButton size="small" onClick={() => setEditando(row)}><EditIcon fontSize="small" /></IconButton></Tooltip>
      ),
    },
  ];

  return (
    <>
      <TituloPagina titulo="Productos" subtitulo="Catálogo de la tienda KAO">
        <Button variant="contained" color="secondary" startIcon={<AddIcon />} onClick={() => setEditando({})}>Nuevo producto</Button>
      </TituloPagina>
      {error && <MensajeError mensaje={error} onReintentar={recargar} />}
      <Tabla
        filas={datos} columnas={columnas} idFila="id_producto" cargando={cargando}
        getRowClassName={({ row }) => (row.estado_producto === 0 ? 'inactivo' : '')}
        sx={{ border: 0, '& .inactivo': { color: 'text.disabled' } }}
      />

      {editando && (
        <DialogoProducto
          producto={editando.id_producto ? editando : null}
          categorias={categorias.datos ?? []}
          onCerrar={() => setEditando(null)}
          onGuardado={() => { setEditando(null); recargar(); }}
        />
      )}
      <DialogoConfirmar
        abierto={Boolean(desactivar)}
        titulo="Desactivar producto"
        mensaje={`"${desactivar?.nombre_producto}" dejará de mostrarse en la tienda. Podrás activarlo de nuevo cuando quieras.`}
        textoConfirmar="Desactivar"
        onConfirmar={async () => { await cambiarEstado(desactivar, false); setDesactivar(null); }}
        onCerrar={() => setDesactivar(null)}
      />
    </>
  );
}
