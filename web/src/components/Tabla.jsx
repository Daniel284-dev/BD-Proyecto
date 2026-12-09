// Tabla con DataGrid y la configuración común: búsqueda, orden, paginación y textos en español.
import { Paper } from '@mui/material';
import { DataGrid } from '@mui/x-data-grid';

export default function Tabla({ filas, columnas, idFila, cargando = false, porPagina = 10, ...resto }) {
  return (
    <Paper variant="outlined" sx={{ width: '100%', overflow: 'hidden' }}>
      <DataGrid
        rows={filas ?? []}
        columns={columnas}
        getRowId={(fila) => fila[idFila]}
        loading={cargando}
        autoHeight
        showToolbar // barra con búsqueda rápida, columnas y filtros
        // Sin "Exportar" (CSV e imprimir): los reportes se descargan solo en PDF, desde la API
        slotProps={{
          toolbar: {
            csvOptions: { disableToolbarButton: true },
            printOptions: { disableToolbarButton: true },
          },
        }}
        disableRowSelectionOnClick
        pageSizeOptions={[5, 10, 25, 50]}
        initialState={{ pagination: { paginationModel: { pageSize: porPagina } } }}
        sx={{ border: 0, '& .MuiDataGrid-columnHeaderTitle': { fontWeight: 700 } }}
        {...resto}
      />
    </Paper>
  );
}
