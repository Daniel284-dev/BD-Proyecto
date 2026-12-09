// Cliente HTTP (axios) que usan todas las pantallas para hablar con la API.
import axios from 'axios';

const CLAVE_TOKEN = 'kao_token';

// Lectura y escritura del token en localStorage, protegidas con try/catch
// (en modo privado o con el almacenamiento bloqueado, localStorage puede fallar)
export function leerToken() {
  try {
    return localStorage.getItem(CLAVE_TOKEN);
  } catch {
    return null;
  }
}
export function guardarToken(token) {
  try {
    if (token) localStorage.setItem(CLAVE_TOKEN, token);
    else localStorage.removeItem(CLAVE_TOKEN);
  } catch {
    // si no se puede guardar, la sesión dura solo mientras la pestaña esté abierta
  }
}

const cliente = axios.create({
  baseURL: import.meta.env.VITE_API_URL || 'http://localhost:3000/api',
});

// Antes de cada petición: agrega "Authorization: Bearer <token>" si hay sesión
cliente.interceptors.request.use((config) => {
  const token = leerToken();
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

// AuthContext registra aquí qué hacer cuando la sesión deja de ser válida
let alExpirarSesion = () => {};
export function configurarExpiracion(funcion) {
  alExpirarSesion = funcion;
}

// Después de cada respuesta: si la API responde 401 (token vencido o inválido),
// se cierra la sesión y se vuelve al login. El 401 del propio login no cuenta.
cliente.interceptors.response.use(
  (respuesta) => respuesta,
  (error) => {
    const esLogin = error.config?.url?.includes('/auth/login');
    if (error.response?.status === 401 && !esLogin) alExpirarSesion();
    return Promise.reject(error);
  },
);

// Texto de error para mostrar al usuario: el mensaje de la API tal cual
export function mensajeError(error) {
  if (error.response?.data?.error) return error.response.data.error;
  if (error.request && !error.response) return 'No se pudo conectar con el servidor. ¿Está encendida la API?';
  return 'Ocurrió un error inesperado';
}

export default cliente;
