// Ventana de confirmación antes de eliminar o cancelar algo.
import { useState } from 'react';
import { Button, CircularProgress, Dialog, DialogActions, DialogContent, DialogContentText, DialogTitle } from '@mui/material';

/**
 * abierto: si se muestra · titulo, mensaje: textos
 * onConfirmar: función (puede ser async) que se ejecuta al aceptar
 * onCerrar: cierra la ventana
 */
export default function DialogoConfirmar({
  abierto, titulo, mensaje, textoConfirmar = 'Confirmar', color = 'error', onConfirmar, onCerrar,
}) {
  const [procesando, setProcesando] = useState(false);

  async function confirmar() {
    setProcesando(true);
    try {
      await onConfirmar();
    } finally {
      setProcesando(false);
    }
  }

  return (
    <Dialog open={abierto} onClose={procesando ? undefined : onCerrar} maxWidth="xs" fullWidth>
      <DialogTitle>{titulo}</DialogTitle>
      <DialogContent>
        <DialogContentText>{mensaje}</DialogContentText>
      </DialogContent>
      <DialogActions>
        <Button onClick={onCerrar} disabled={procesando}>Volver</Button>
        <Button
          variant="contained" color={color} onClick={confirmar} disabled={procesando}
          startIcon={procesando ? <CircularProgress size={16} color="inherit" /> : null}
        >
          {textoConfirmar}
        </Button>
      </DialogActions>
    </Dialog>
  );
}
