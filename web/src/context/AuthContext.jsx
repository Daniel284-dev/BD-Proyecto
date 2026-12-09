// Contexto de sesión: guarda el usuario actual y ofrece iniciar y cerrar sesión.
import { createContext, useCallback, useContext, useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import cliente, { configurarExpiracion, guardarToken, leerToken } from '../api/cliente';

const CLAVE_USUARIO = 'kao_usuario';
const AuthContext = createContext(null);

// Usuario guardado (para no perder la sesión al recargar la página)
function leerUsuarioGuardado() {
  try {
    const texto = localStorage.getItem(CLAVE_USUARIO);
    return texto && leerToken() ? JSON.parse(texto) : null;
  } catch {
    return null;
  }
}
function guardarUsuario(usuario) {
  try {
    if (usuario) localStorage.setItem(CLAVE_USUARIO, JSON.stringify(usuario));
    else localStorage.removeItem(CLAVE_USUARIO);
  } catch {
    // sin almacenamiento: la sesión vive solo en memoria
  }
}

// Página de inicio según el rol
export function inicioSegunRol(rol) {
  return rol === 'MARKETING' ? '/admin' : '/perfil';
}

export function AuthProvider({ children }) {
  const [usuario, setUsuario] = useState(leerUsuarioGuardado);
  const navigate = useNavigate();

  // Cerrar sesión: se borran el token y los datos; la API no guarda sesiones
  const cerrarSesion = useCallback(() => {
    guardarToken(null);
    guardarUsuario(null);
    setUsuario(null);
    navigate('/login', { replace: true }); // replace: "Atrás" no vuelve a la pantalla protegida
  }, [navigate]);

  // Si la API responde 401 en cualquier pantalla, se cierra la sesión
  useEffect(() => {
    configurarExpiracion(cerrarSesion);
  }, [cerrarSesion]);

  // Si el navegador restaura una página vieja desde su caché (botón Atrás después de cerrar sesión)
  // o se cierra la sesión en otra pestaña, se vuelve a leer el almacenamiento: sin token → al login.
  useEffect(() => {
    const sincronizar = () => setUsuario(leerUsuarioGuardado());
    const alMostrar = (evento) => { if (evento.persisted) sincronizar(); };
    window.addEventListener('pageshow', alMostrar);
    window.addEventListener('storage', sincronizar);
    return () => {
      window.removeEventListener('pageshow', alMostrar);
      window.removeEventListener('storage', sincronizar);
    };
  }, []);

  // Al abrir la app con una sesión guardada, se confirma con la API que el token sigue vigente
  useEffect(() => {
    if (leerToken()) {
      cliente.get('/auth/yo')
        .then((r) => { setUsuario(r.data.usuario); guardarUsuario(r.data.usuario); })
        .catch(() => {}); // si es 401, el interceptor ya cerró la sesión
    }
  }, []);

  // Iniciar sesión: pide el token a la API y lo guarda
  async function iniciarSesion(email, password) {
    const r = await cliente.post('/auth/login', { email, password });
    guardarToken(r.data.token);
    guardarUsuario(r.data.usuario);
    setUsuario(r.data.usuario);
    return r.data.usuario;
  }

  return (
    <AuthContext.Provider value={{ usuario, iniciarSesion, cerrarSesion }}>
      {children}
    </AuthContext.Provider>
  );
}

// Hook para usar la sesión desde cualquier componente: const { usuario } = useAuth();
export function useAuth() {
  return useContext(AuthContext);
}
