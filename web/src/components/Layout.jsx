// Estructura de las pantallas con sesión: barra superior + menú lateral según el rol.
// En laptop el menú está siempre visible; en celular se abre con el botón ☰.
import { useState } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import {
  AppBar, Avatar, Box, Chip, Divider, Drawer, IconButton, List, ListItemButton, ListItemIcon,
  ListItemText, Toolbar, Tooltip, Typography, useMediaQuery,
} from '@mui/material';
import { useTheme } from '@mui/material/styles';
import MenuIcon from '@mui/icons-material/Menu';
import LogoutIcon from '@mui/icons-material/Logout';
import PersonIcon from '@mui/icons-material/Person';
import EventIcon from '@mui/icons-material/Event';
import EmojiEventsIcon from '@mui/icons-material/EmojiEvents';
import StorefrontIcon from '@mui/icons-material/Storefront';
import ReceiptLongIcon from '@mui/icons-material/ReceiptLong';
import DashboardIcon from '@mui/icons-material/Dashboard';
import FlagIcon from '@mui/icons-material/Flag';
import InventoryIcon from '@mui/icons-material/Inventory2';
import ShoppingCartIcon from '@mui/icons-material/ShoppingCart';
import GroupIcon from '@mui/icons-material/Group';
import AssessmentIcon from '@mui/icons-material/Assessment';
import { useAuth } from '../context/AuthContext';
import Logo from './Logo';

const ANCHO_MENU = 240;

// Opciones de menú de cada rol
const MENUS = {
  MIEMBRO: [
    { texto: 'Mi perfil', ruta: '/perfil', icono: <PersonIcon /> },
    { texto: 'Eventos', ruta: '/eventos', icono: <EventIcon /> },
    { texto: 'Retos', ruta: '/retos', icono: <EmojiEventsIcon /> },
    { texto: 'Tienda', ruta: '/tienda', icono: <StorefrontIcon /> },
    { texto: 'Mis pedidos', ruta: '/pedidos', icono: <ReceiptLongIcon /> },
  ],
  MARKETING: [
    { texto: 'Panel', ruta: '/admin', icono: <DashboardIcon /> },
    { texto: 'Eventos', ruta: '/admin/eventos', icono: <EventIcon /> },
    { texto: 'Retos', ruta: '/admin/retos', icono: <FlagIcon /> },
    { texto: 'Productos', ruta: '/admin/productos', icono: <InventoryIcon /> },
    { texto: 'Pedidos', ruta: '/admin/pedidos', icono: <ShoppingCartIcon /> },
    { texto: 'Miembros', ruta: '/admin/miembros', icono: <GroupIcon /> },
    { texto: 'Reportes', ruta: '/admin/reportes', icono: <AssessmentIcon /> },
  ],
};

export default function Layout() {
  const { usuario, cerrarSesion } = useAuth();
  const theme = useTheme();
  const esEscritorio = useMediaQuery(theme.breakpoints.up('md'));
  const [menuAbierto, setMenuAbierto] = useState(false);

  const opciones = MENUS[usuario.rol] ?? [];
  const iniciales = usuario.nombre.split(' ').map((p) => p[0]).slice(0, 2).join('').toUpperCase();

  const menu = (
    <Box sx={{ width: ANCHO_MENU }}>
      <Toolbar />
      <List sx={{ px: 1 }}>
        {opciones.map((op) => (
          <ListItemButton
            key={op.ruta}
            component={NavLink}
            to={op.ruta}
            end // "Panel" (/admin) solo se marca en /admin exacto
            onClick={() => setMenuAbierto(false)}
            sx={{
              borderRadius: 2, mb: 0.5,
              '&.active': { bgcolor: 'secondary.main', color: 'white', '& .MuiListItemIcon-root': { color: 'white' } },
            }}
          >
            <ListItemIcon sx={{ minWidth: 40 }}>{op.icono}</ListItemIcon>
            <ListItemText primary={op.texto} />
          </ListItemButton>
        ))}
      </List>
      <Divider sx={{ mx: 2 }} />
      <Box sx={{ p: 2 }}>
        <Typography variant="caption" color="text.secondary">
          {usuario.rol === 'MARKETING' ? 'Personal de marketing' : 'Miembro KAO'}
        </Typography>
      </Box>
    </Box>
  );

  return (
    <Box sx={{ display: 'flex', minHeight: '100vh' }}>
      <AppBar position="fixed" sx={{ zIndex: (t) => t.zIndex.drawer + 1 }}>
        <Toolbar>
          {!esEscritorio && (
            <IconButton color="inherit" edge="start" onClick={() => setMenuAbierto(true)} sx={{ mr: 1 }} aria-label="Abrir menú">
              <MenuIcon />
            </IconButton>
          )}
          <Logo />
          <Box sx={{ flexGrow: 1 }} />
          {esEscritorio && (
            <Chip
              label={usuario.rol === 'MARKETING' ? 'Marketing' : 'Miembro'}
              size="small"
              sx={{ mr: 2, bgcolor: 'rgba(255,255,255,0.15)', color: 'white' }}
            />
          )}
          <Avatar sx={{ width: 34, height: 34, bgcolor: 'secondary.main', fontSize: 14, mr: 1 }}>{iniciales}</Avatar>
          {esEscritorio && <Typography sx={{ mr: 1, fontWeight: 600 }}>{usuario.nombre}</Typography>}
          <Tooltip title="Cerrar sesión">
            <IconButton color="inherit" onClick={cerrarSesion} aria-label="Cerrar sesión">
              <LogoutIcon />
            </IconButton>
          </Tooltip>
        </Toolbar>
      </AppBar>

      {/* Menú lateral: permanente en laptop, temporal en celular */}
      <Drawer
        variant={esEscritorio ? 'permanent' : 'temporary'}
        open={esEscritorio || menuAbierto}
        onClose={() => setMenuAbierto(false)}
        sx={{ width: esEscritorio ? ANCHO_MENU : 0, flexShrink: 0 }}
      >
        {menu}
      </Drawer>

      {/* Contenido de la página actual */}
      <Box component="main" sx={{ flexGrow: 1, minWidth: 0, p: { xs: 2, md: 3 } }}>
        <Toolbar />
        <Outlet />
      </Box>
    </Box>
  );
}
