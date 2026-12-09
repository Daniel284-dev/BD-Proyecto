// Tienda: productos con el descuento del plan, filtros y carrito en un panel lateral.
// La compra la valida la base (sp_crear_pedido): si falta stock, se deshace todo (ROLLBACK)
// y aquí se muestra el mensaje del servidor.
import { useMemo, useState } from 'react';
import {
  Alert, Badge, Box, Button, Card, CardActions, CardContent, Chip, CircularProgress, Divider, Drawer, Grid,
  IconButton, InputAdornment, MenuItem, TextField, Typography,
} from '@mui/material';
import ShoppingCartIcon from '@mui/icons-material/ShoppingCart';
import SearchIcon from '@mui/icons-material/Search';
import AddIcon from '@mui/icons-material/Add';
import RemoveIcon from '@mui/icons-material/Remove';
import DeleteIcon from '@mui/icons-material/DeleteOutlined';
import CloseIcon from '@mui/icons-material/Close';
import CheckroomIcon from '@mui/icons-material/Checkroom';
import DirectionsRunIcon from '@mui/icons-material/DirectionsRun';
import WatchIcon from '@mui/icons-material/Watch';
import FitnessCenterIcon from '@mui/icons-material/FitnessCenter';
import SportsGymnasticsIcon from '@mui/icons-material/SportsGymnastics';
import cliente, { mensajeError } from '../../api/cliente';
import { useDatos } from '../../hooks/useDatos';
import { useAvisar } from '../../context/NotificacionContext';
import { Cargando, MensajeError, TituloPagina, Vacio } from '../../components/Estados';
import InsigniaPlan from '../../components/InsigniaPlan';
import { conDescuento, moneda } from '../../utils/formato';

// Ícono y color de fondo según la categoría (no hay fotos de productos en la base)
const ESTILO_CATEGORIA = {
  Ropa: { icono: CheckroomIcon, color: '#FFE0D6' },
  Calzado: { icono: DirectionsRunIcon, color: '#DCEBFA' },
  Accesorios: { icono: WatchIcon, color: '#E6F4EA' },
  'Máquinas': { icono: FitnessCenterIcon, color: '#EDE7F6' },
  Equipamiento: { icono: SportsGymnasticsIcon, color: '#FFF4D6' },
};

export default function Tienda() {
  const avisar = useAvisar();
  const [categoria, setCategoria] = useState(''); // '' = todas
  const [busqueda, setBusqueda] = useState('');
  const [carrito, setCarrito] = useState([]); // [{ producto, cantidad }]
  const [carritoAbierto, setCarritoAbierto] = useState(false);
  const [comprando, setComprando] = useState(false);
  const [errorCompra, setErrorCompra] = useState('');

  // El filtro de categoría lo aplica la API (?categoria=); la búsqueda se hace aquí
  const productos = useDatos(categoria ? `/productos?categoria=${categoria}` : '/productos');
  const categorias = useDatos('/categorias');
  const perfil = useDatos('/miembro/perfil'); // para conocer el descuento del plan

  const descuento = perfil.datos?.miembro.porcentaje_descuento ?? 0;

  const visibles = useMemo(() => {
    const texto = busqueda.trim().toLowerCase();
    return (productos.datos ?? []).filter((p) =>
      !texto || p.nombre_producto.toLowerCase().includes(texto) || (p.descripcion_producto ?? '').toLowerCase().includes(texto));
  }, [productos.datos, busqueda]);

  // Totales del carrito (se recalculan en cada cambio de cantidad)
  const subtotal = carrito.reduce((s, it) => s + it.producto.precio_producto * it.cantidad, 0);
  const montoDescuento = Math.round(subtotal * descuento) / 100;
  const total = subtotal - montoDescuento;
  const unidades = carrito.reduce((s, it) => s + it.cantidad, 0);

  function agregar(producto) {
    setErrorCompra('');
    setCarrito((actual) => {
      const existe = actual.find((it) => it.producto.id_producto === producto.id_producto);
      if (existe) return actual.map((it) => (it === existe ? { ...it, cantidad: it.cantidad + 1 } : it));
      return [...actual, { producto, cantidad: 1 }];
    });
    avisar(`${producto.nombre_producto} agregado al carrito`, 'info');
  }

  function cambiarCantidad(id, cambio) {
    setErrorCompra('');
    setCarrito((actual) => actual
      .map((it) => (it.producto.id_producto === id ? { ...it, cantidad: it.cantidad + cambio } : it))
      .filter((it) => it.cantidad > 0));
  }

  async function comprar() {
    setComprando(true);
    setErrorCompra('');
    try {
      const items = carrito.map((it) => ({ id_producto: it.producto.id_producto, cantidad: it.cantidad }));
      const r = await cliente.post('/pedidos', { items });
      avisar(`¡Compra realizada! Pedido #${r.data.id_pedido} por ${moneda(r.data.total)}`);
      setCarrito([]);
      setCarritoAbierto(false);
      productos.recargar(); // el stock cambió
    } catch (err) {
      // Por ejemplo: "Stock insuficiente de Caminador VIP 698 2HP: disponible 2, solicitado 3"
      setErrorCompra(mensajeError(err));
      avisar('La compra no se realizó. No se cobró nada.', 'error');
    } finally {
      setComprando(false);
    }
  }

  return (
    <>
      <TituloPagina titulo="Tienda KAO" subtitulo="Precios con el descuento de tu plan">
        {perfil.datos && <InsigniaPlan plan={perfil.datos.miembro.nombre_plan} color={perfil.datos.miembro.color} size="medium" />}
        <Button variant="contained" color="secondary" onClick={() => setCarritoAbierto(true)}
          startIcon={<Badge badgeContent={unidades} color="primary"><ShoppingCartIcon /></Badge>}>
          Carrito
        </Button>
      </TituloPagina>

      {/* Filtros */}
      <Box sx={{ display: 'flex', gap: 2, mb: 3, flexDirection: { xs: 'column', sm: 'row' } }}>
        <TextField
          placeholder="Buscar productos…" value={busqueda} onChange={(e) => setBusqueda(e.target.value)}
          slotProps={{ input: { startAdornment: <InputAdornment position="start"><SearchIcon /></InputAdornment> } }}
        />
        <TextField select label="Categoría" value={categoria} onChange={(e) => setCategoria(e.target.value)} sx={{ minWidth: { sm: 220 } }}>
          <MenuItem value="">Todas</MenuItem>
          {(categorias.datos ?? []).map((c) => (
            <MenuItem key={c.id_categoria_producto} value={c.id_categoria_producto}>{c.nombre_cp}</MenuItem>
          ))}
        </TextField>
      </Box>

      {productos.cargando && <Cargando texto="Cargando productos…" />}
      {productos.error && <MensajeError mensaje={productos.error} onReintentar={productos.recargar} />}
      {!productos.cargando && visibles.length === 0 && <Vacio texto="No encontramos productos con esos filtros" />}

      <Grid container spacing={2}>
        {!productos.cargando && visibles.map((p) => (
          <Grid key={p.id_producto} size={{ xs: 12, sm: 6, md: 4, lg: 3 }}>
            <TarjetaProducto producto={p} descuento={descuento} onAgregar={() => agregar(p)} />
          </Grid>
        ))}
      </Grid>

      {/* Carrito en panel lateral */}
      <Drawer anchor="right" open={carritoAbierto} onClose={() => setCarritoAbierto(false)}>
        <Box sx={{ width: { xs: '100vw', sm: 400 }, p: 2, display: 'flex', flexDirection: 'column', height: '100%' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', mb: 1 }}>
            <Typography variant="h6" sx={{ flexGrow: 1 }}>Tu carrito</Typography>
            <IconButton onClick={() => setCarritoAbierto(false)} aria-label="Cerrar carrito"><CloseIcon /></IconButton>
          </Box>
          <Divider />

          <Box sx={{ flexGrow: 1, overflowY: 'auto', py: 1 }}>
            {carrito.length === 0 && <Vacio texto="Tu carrito está vacío" icono={<ShoppingCartIcon sx={{ fontSize: 48 }} />} />}
            {carrito.map(({ producto: p, cantidad }) => (
              <Box key={p.id_producto} sx={{ py: 1.5, borderBottom: '1px solid #EEF1F4' }}>
                <Box sx={{ display: 'flex', justifyContent: 'space-between', gap: 1 }}>
                  <Typography sx={{ fontWeight: 600 }}>{p.nombre_producto}</Typography>
                  <Typography sx={{ fontWeight: 700 }}>{moneda(p.precio_producto * cantidad)}</Typography>
                </Box>
                <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mt: 0.5 }}>
                  <IconButton size="small" onClick={() => cambiarCantidad(p.id_producto, -1)} aria-label="Quitar uno"><RemoveIcon fontSize="small" /></IconButton>
                  <Typography sx={{ minWidth: 24, textAlign: 'center' }}>{cantidad}</Typography>
                  <IconButton size="small" onClick={() => cambiarCantidad(p.id_producto, 1)} aria-label="Agregar uno"><AddIcon fontSize="small" /></IconButton>
                  <Typography variant="caption" color="text.secondary">× {moneda(p.precio_producto)}</Typography>
                  <Box sx={{ flexGrow: 1 }} />
                  <IconButton size="small" color="error" onClick={() => cambiarCantidad(p.id_producto, -cantidad)} aria-label="Eliminar del carrito">
                    <DeleteIcon fontSize="small" />
                  </IconButton>
                </Box>
                {/* Aviso: la base de datos tiene la última palabra sobre el stock */}
                {cantidad > p.stock_producto && (
                  <Typography variant="caption" color="warning.main">Solo hay {p.stock_producto} disponibles</Typography>
                )}
              </Box>
            ))}
          </Box>

          {errorCompra && <Alert severity="error" sx={{ mb: 2 }}>{errorCompra}</Alert>}

          <Box sx={{ borderTop: '2px solid #EEF1F4', pt: 2 }}>
            <FilaTotal etiqueta="Subtotal" valor={moneda(subtotal)} />
            <FilaTotal etiqueta={`Descuento plan (${descuento} %)`} valor={`− ${moneda(montoDescuento)}`} color="success.main" />
            <FilaTotal etiqueta="Total" valor={moneda(total)} grande />
            <Button
              fullWidth variant="contained" color="secondary" size="large" sx={{ mt: 2 }}
              disabled={carrito.length === 0 || comprando} onClick={comprar}
              startIcon={comprando ? <CircularProgress size={18} color="inherit" /> : null}
            >
              {comprando ? 'Procesando…' : 'Comprar'}
            </Button>
          </Box>
        </Box>
      </Drawer>
    </>
  );
}

function TarjetaProducto({ producto: p, descuento, onAgregar }) {
  const estilo = ESTILO_CATEGORIA[p.categoria] ?? { icono: ShoppingCartIcon, color: '#EEF1F4' };
  const Icono = estilo.icono;
  const agotado = p.stock_producto === 0;
  return (
    <Card sx={{ height: '100%', display: 'flex', flexDirection: 'column' }}>
      <Box sx={{ height: 120, bgcolor: estilo.color, display: 'grid', placeItems: 'center', position: 'relative' }}>
        <Icono sx={{ fontSize: 56, color: 'rgba(13,27,42,0.55)' }} />
        {agotado && <Chip label="Agotado" color="error" size="small" sx={{ position: 'absolute', top: 8, right: 8 }} />}
        {!agotado && p.stock_producto <= 5 && (
          <Chip label={`Quedan ${p.stock_producto}`} color="warning" size="small" sx={{ position: 'absolute', top: 8, right: 8 }} />
        )}
      </Box>
      <CardContent sx={{ flexGrow: 1 }}>
        <Typography variant="caption" color="text.secondary">{p.categoria}</Typography>
        <Typography sx={{ fontWeight: 700, lineHeight: 1.3 }}>{p.nombre_producto}</Typography>
        <Typography
          variant="body2" color="text.secondary"
          sx={{ mt: 0.5, display: '-webkit-box', WebkitLineClamp: 2, WebkitBoxOrient: 'vertical', overflow: 'hidden' }}
        >
          {p.descripcion_producto}
        </Typography>
        <Box sx={{ mt: 1.5 }}>
          {descuento > 0 && (
            <Typography variant="body2" color="text.secondary" sx={{ textDecoration: 'line-through' }}>
              {moneda(p.precio_producto)}
            </Typography>
          )}
          <Typography variant="h6" color={descuento > 0 ? 'secondary.main' : 'text.primary'}>
            {moneda(conDescuento(p.precio_producto, descuento))}
          </Typography>
        </Box>
      </CardContent>
      <CardActions sx={{ px: 2, pb: 2 }}>
        <Button fullWidth variant="outlined" color="secondary" disabled={agotado} onClick={onAgregar} startIcon={<AddIcon />}>
          {agotado ? 'Agotado' : 'Agregar'}
        </Button>
      </CardActions>
    </Card>
  );
}

function FilaTotal({ etiqueta, valor, grande = false, color }) {
  return (
    <Box sx={{ display: 'flex', justifyContent: 'space-between', py: 0.25 }}>
      <Typography sx={{ fontWeight: grande ? 800 : 400 }} variant={grande ? 'h6' : 'body1'}>{etiqueta}</Typography>
      <Typography sx={{ fontWeight: grande ? 800 : 600 }} variant={grande ? 'h6' : 'body1'} color={color}>{valor}</Typography>
    </Box>
  );
}
