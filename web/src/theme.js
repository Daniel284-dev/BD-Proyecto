// Tema visual de KAO: colores deportivos, tipografía y estilos comunes de MUI.
import { createTheme } from '@mui/material/styles';
import { esES as coreEsES } from '@mui/material/locale';
import { esES as gridEsES } from '@mui/x-data-grid/locales';
import { esES as pickersEsES } from '@mui/x-date-pickers/locales';

// Colores de los planes (los mismos que guarda la tabla `plan` en la base)
export const COLORES_PLAN = { Normal: '#78909C', Pro: '#1E88E5', Extreme: '#E53935' };

const theme = createTheme(
  {
    palette: {
      primary: { main: '#0D1B2A', contrastText: '#FFFFFF' },   // azul noche
      secondary: { main: '#FF5722', contrastText: '#FFFFFF' }, // naranja deportivo
      background: { default: '#F4F6F9', paper: '#FFFFFF' },
      success: { main: '#2E7D32' },
    },
    shape: { borderRadius: 10 },
    typography: {
      fontFamily: '"Montserrat", "Roboto", "Helvetica", "Arial", sans-serif',
      h4: { fontWeight: 800 },
      h5: { fontWeight: 700 },
      h6: { fontWeight: 700 },
      button: { textTransform: 'none', fontWeight: 700 },
    },
    components: {
      MuiButton: { defaultProps: { disableElevation: true } },
      MuiCard: { defaultProps: { elevation: 0 }, styleOverrides: { root: { border: '1px solid #E3E8EE' } } },
      MuiPaper: { styleOverrides: { rounded: { borderRadius: 12 } } },
      MuiTextField: { defaultProps: { fullWidth: true, size: 'small' } },
      MuiChip: { styleOverrides: { root: { fontWeight: 600 } } },
    },
  },
  // Textos en español para los componentes de MUI, la tabla y los selectores de fecha
  coreEsES,
  gridEsES,
  pickersEsES,
);

export default theme;
