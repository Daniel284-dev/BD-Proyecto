// Conexión a MySQL: este es el ÚNICO archivo que crea la conexión.
// Usamos un "pool" (grupo de conexiones reutilizables) del driver mysql2.
import dotenv from 'dotenv';
import mysql from 'mysql2/promise';

// Lee las variables del archivo .env (quiet: no imprime mensajes extra)
dotenv.config({ quiet: true });

const pool = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'mydb',
  waitForConnections: true, // si todas están ocupadas, espera en lugar de fallar
  connectionLimit: 10,      // máximo de conexiones abiertas a la vez
  dateStrings: true,        // fechas como texto ('2026-11-28 10:00:00'), sin cambios de zona horaria
  decimalNumbers: true,     // DECIMAL y SUM() llegan como número (24.9) y no como texto ('24.90')
});

// Llama a un stored procedure que tiene parámetros OUT y devuelve sus valores.
// El CALL y el SELECT de las variables @ se hacen en la MISMA conexión,
// porque las variables @ solo existen dentro de esa sesión de MySQL.
// Ejemplo: llamarConSalida('CALL sp_x(?, @a)', [1], 'SELECT @a AS a')
export async function llamarConSalida(sqlCall, parametros, sqlSalida) {
  const conn = await pool.getConnection();
  try {
    await conn.query(sqlCall, parametros);
    const [filas] = await conn.query(sqlSalida);
    return filas[0];
  } finally {
    conn.release(); // devolver la conexión al pool aunque haya error
  }
}

export default pool;
