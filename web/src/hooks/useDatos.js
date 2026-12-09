// Hook para cargar datos de la API con estado de carga y de error.
// Uso: const { datos, cargando, error, recargar } = useDatos('/miembro/perfil');
// "recargar" vuelve a pedir los datos sin recargar la página (después de una acción).
import { useCallback, useEffect, useState } from 'react';
import cliente, { mensajeError } from '../api/cliente';

export function useDatos(url) {
  const [datos, setDatos] = useState(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState(null);

  const recargar = useCallback(async () => {
    try {
      const respuesta = await cliente.get(url);
      setDatos(respuesta.data);
      setError(null);
    } catch (err) {
      setError(mensajeError(err));
    } finally {
      setCargando(false);
    }
  }, [url]);

  // Carga inicial y cada vez que cambia la URL (por ejemplo, al cambiar un filtro)
  useEffect(() => {
    setCargando(true);
    recargar();
  }, [recargar]);

  return { datos, cargando, error, recargar };
}
