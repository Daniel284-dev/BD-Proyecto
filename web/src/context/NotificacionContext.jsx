// Notificaciones globales (Snackbar + Alert). Uso: const avisar = useAvisar(); avisar('Guardado');
import { createContext, useCallback, useContext, useState } from 'react';
import { Alert, Snackbar } from '@mui/material';

const NotificacionContext = createContext(() => {});

export function NotificacionProvider({ children }) {
  const [aviso, setAviso] = useState(null); // { mensaje, tipo, clave }

  // tipo: 'success' | 'error' | 'info' | 'warning'
  const avisar = useCallback((mensaje, tipo = 'success') => {
    setAviso({ mensaje, tipo, clave: Date.now() });
  }, []);

  const cerrar = (evento, motivo) => {
    if (motivo === 'clickaway') return; // no cerrar al hacer clic en otra parte
    setAviso(null);
  };

  return (
    <NotificacionContext.Provider value={avisar}>
      {children}
      <Snackbar
        key={aviso?.clave}
        open={Boolean(aviso)}
        autoHideDuration={aviso?.tipo === 'error' ? 7000 : 4000}
        onClose={cerrar}
        anchorOrigin={{ vertical: 'bottom', horizontal: 'center' }}
      >
        {aviso ? (
          <Alert onClose={cerrar} severity={aviso.tipo} variant="filled" sx={{ width: '100%' }}>
            {aviso.mensaje}
          </Alert>
        ) : undefined}
      </Snackbar>
    </NotificacionContext.Provider>
  );
}

export function useAvisar() {
  return useContext(NotificacionContext);
}
