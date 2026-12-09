// Manejador central de errores (regla 5 de CLAUDE.md).
// Express 5 envía aquí cualquier error lanzado en una ruta, incluso en funciones async.

// Ayuda para crear errores con un código HTTP: throw crearError(404, 'No encontrado')
export function crearError(status, mensaje) {
  const err = new Error(mensaje);
  err.status = status;
  return err;
}

// Respuesta para rutas que no existen
export function rutaNoEncontrada(req, res) {
  res.status(404).json({ error: 'Ruta no encontrada' });
}

// eslint-disable-next-line no-unused-vars
export function manejarErrores(err, req, res, next) {
  // SIGNAL de un stored procedure o trigger: el mensaje ya está en español
  if (err.sqlState === '45000') {
    return res.status(400).json({ error: err.sqlMessage });
  }

  // Valor repetido en una columna UNIQUE (correo, cédula, etc.)
  if (err.code === 'ER_DUP_ENTRY') {
    return res.status(409).json({ error: 'Ya existe un registro con esos datos' });
  }

  // Clave foránea que apunta a algo que no existe (por ejemplo, una categoría inexistente)
  if (err.code === 'ER_NO_REFERENCED_ROW_2') {
    return res.status(400).json({ error: 'El registro relacionado no existe' });
  }

  // Un CHECK de la tabla rechazó el valor (por ejemplo, precio <= 0)
  if (err.code === 'ER_CHECK_CONSTRAINT_VIOLATED') {
    return res.status(400).json({ error: 'Los datos no cumplen las reglas de la base de datos' });
  }

  // JSON mal formado en el body de la petición
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'El cuerpo de la petición no es un JSON válido' });
  }

  // Errores que creamos nosotros con crearError (400, 401, 403, 404...)
  if (err.status && err.status < 500) {
    return res.status(err.status).json({ error: err.message });
  }

  // Cualquier otro error: se registra en consola, pero al cliente no se le dan detalles
  console.error(err);
  res.status(500).json({ error: 'Error interno del servidor' });
}
