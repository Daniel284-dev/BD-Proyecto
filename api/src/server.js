// Punto de entrada de la API: crea el servidor Express y registra las rutas.
import express from 'express';
import cors from 'cors';
import pool from './config/db.js';
import authRoutes from './routes/auth.routes.js';
import miembroRoutes from './routes/miembro.routes.js';
import adminRoutes from './routes/admin.routes.js';
import reportesRoutes from './routes/reportes.routes.js';
import { manejarErrores, rutaNoEncontrada } from './middlewares/errores.js';

const app = express();
const PUERTO = process.env.PORT || 3000;

// Solo la web de KAO (FRONT_URL) puede llamar a la API desde el navegador
app.use(cors({ origin: process.env.FRONT_URL || 'http://localhost:5173' }));

// Convierte el body JSON de cada petición en req.body
app.use(express.json());

// Ruta de prueba: confirma que la API llega a MySQL
app.get('/api/salud', async (req, res) => {
  const [filas] = await pool.query('SELECT COUNT(*) AS miembros FROM miembro');
  res.json({ estado: 'ok', miembros: filas[0].miembros });
});

// Rutas de la aplicación
app.use('/api/auth', authRoutes);        // registro, login, yo
app.use('/api/admin', adminRoutes);      // marketing
app.use('/api/reportes', reportesRoutes); // marketing: reportes JSON y PDF
app.use('/api', miembroRoutes);          // miembro: perfil, eventos, retos, tienda, pedidos

// Al final: ruta no encontrada y manejador central de errores
app.use(rutaNoEncontrada);
app.use(manejarErrores);

app.listen(PUERTO, () => {
  console.log(`API de KAO escuchando en http://localhost:${PUERTO}`);
});
