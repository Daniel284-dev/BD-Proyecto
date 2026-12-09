// Rutas de la aplicación. Cada grupo de rutas está protegido por rol con RutaProtegida.
import { Navigate, Route, Routes } from 'react-router-dom';
import { useAuth, inicioSegunRol } from './context/AuthContext';
import RutaProtegida from './components/RutaProtegida';
import Layout from './components/Layout';
import Login from './pages/Login';
import Registro from './pages/Registro';
import NoEncontrada from './pages/NoEncontrada';
import Perfil from './pages/miembro/Perfil';
import Eventos from './pages/miembro/Eventos';
import Retos from './pages/miembro/Retos';
import Tienda from './pages/miembro/Tienda';
import MisPedidos from './pages/miembro/MisPedidos';
import Panel from './pages/marketing/Panel';
import EventosAdmin from './pages/marketing/EventosAdmin';
import RetosAdmin from './pages/marketing/RetosAdmin';
import ProductosAdmin from './pages/marketing/ProductosAdmin';
import PedidosAdmin from './pages/marketing/PedidosAdmin';
import Miembros from './pages/marketing/Miembros';
import Reportes from './pages/marketing/Reportes';

export default function App() {
  const { usuario } = useAuth();

  // Si ya hay sesión, el login y el registro llevan a la página de inicio del rol
  const inicio = usuario ? <Navigate to={inicioSegunRol(usuario.rol)} replace /> : null;

  return (
    <Routes>
      {/* Públicas */}
      <Route path="/login" element={inicio ?? <Login />} />
      <Route path="/registro" element={inicio ?? <Registro />} />
      <Route path="/" element={inicio ?? <Navigate to="/login" replace />} />

      {/* Miembro */}
      <Route element={<RutaProtegida roles={['MIEMBRO']}><Layout /></RutaProtegida>}>
        <Route path="/perfil" element={<Perfil />} />
        <Route path="/eventos" element={<Eventos />} />
        <Route path="/retos" element={<Retos />} />
        <Route path="/tienda" element={<Tienda />} />
        <Route path="/pedidos" element={<MisPedidos />} />
      </Route>

      {/* Marketing */}
      <Route element={<RutaProtegida roles={['MARKETING']}><Layout /></RutaProtegida>}>
        <Route path="/admin" element={<Panel />} />
        <Route path="/admin/eventos" element={<EventosAdmin />} />
        <Route path="/admin/retos" element={<RetosAdmin />} />
        <Route path="/admin/productos" element={<ProductosAdmin />} />
        <Route path="/admin/pedidos" element={<PedidosAdmin />} />
        <Route path="/admin/miembros" element={<Miembros />} />
        <Route path="/admin/reportes" element={<Reportes />} />
      </Route>

      <Route path="*" element={<NoEncontrada />} />
    </Routes>
  );
}
