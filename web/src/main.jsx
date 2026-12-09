// Punto de entrada de React: envuelve la app con el tema, el enrutador, la sesión y las notificaciones.
import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import { CssBaseline, ThemeProvider } from '@mui/material';
import { LocalizationProvider } from '@mui/x-date-pickers/LocalizationProvider';
import { AdapterDayjs } from '@mui/x-date-pickers/AdapterDayjs';
import 'dayjs/locale/es';
import theme from './theme';
import { AuthProvider } from './context/AuthContext';
import { NotificacionProvider } from './context/NotificacionContext';
import App from './App';

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <ThemeProvider theme={theme}>
      <CssBaseline />
      {/* Selectores de fecha en español (dd/mm/aaaa) */}
      <LocalizationProvider dateAdapter={AdapterDayjs} adapterLocale="es">
        <BrowserRouter>
          <NotificacionProvider>
            <AuthProvider>
              <App />
            </AuthProvider>
          </NotificacionProvider>
        </BrowserRouter>
      </LocalizationProvider>
    </ThemeProvider>
  </StrictMode>,
);
