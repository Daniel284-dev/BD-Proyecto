// Protege rutas por rol. Es solo comodidad visual: la seguridad real está en la API (middlewares).
import { Navigate } from 'react-router-dom';
import { useAuth, inicioSegunRol } from '../context/AuthContext';

export default function RutaProtegida({ roles, children }) {
  const { usuario } = useAuth();

  // Sin sesión → al login (replace: el botón Atrás no regresa aquí)
  if (!usuario) return <Navigate to="/login" replace />;

  // Con sesión pero otro rol (por ejemplo, un miembro que escribe /admin) → a su inicio
  if (!roles.includes(usuario.rol)) return <Navigate to={inicioSegunRol(usuario.rol)} replace />;

  return children;
}
