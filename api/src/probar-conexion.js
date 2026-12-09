// Prueba rápida de conexión: node src/probar-conexion.js
// Con los datos de prueba debe decir 60 miembros.
import pool from './config/db.js';

try {
  const [filas] = await pool.query('SELECT COUNT(*) AS miembros FROM miembro');
  console.log(`Conexión correcta: ${filas[0].miembros} miembros en la base ${process.env.DB_NAME}`);
} catch (err) {
  console.error('No se pudo conectar a MySQL:', err.message);
  process.exitCode = 1;
} finally {
  await pool.end(); // cierra el pool para que el programa termine
}
