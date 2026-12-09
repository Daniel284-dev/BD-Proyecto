// Registro, inicio de sesión y datos del usuario actual.
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import pool, { llamarConSalida } from '../config/db.js';
import { crearError } from '../middlewares/errores.js';

// Consulta base: usuario + rol + (si es miembro) sus datos. LEFT JOIN porque marketing no tiene miembro.
const SQL_USUARIO = `
  SELECT u.id_usuario, u.email_usr, u.password_usr, r.nombre_rol,
         m.id_miembro, m.nombre_miembro, m.apellido_miembro
  FROM usuario u
  JOIN rol r ON r.id_rol = u.rol_id_rol
  LEFT JOIN miembro m ON m.usuario_id_usuario = u.id_usuario`;

// Arma los datos públicos del usuario (nunca incluye el hash de la contraseña)
function datosPublicos(fila) {
  const nombre = fila.id_miembro
    ? `${fila.nombre_miembro} ${fila.apellido_miembro}`
    : fila.email_usr.split('@')[0]; // marketing no tiene nombre: usamos la parte del correo
  return {
    id_usuario: fila.id_usuario,
    id_miembro: fila.id_miembro ?? null,
    rol: fila.nombre_rol,
    nombre,
    email: fila.email_usr,
  };
}

// POST /api/auth/registro
export async function registro(req, res) {
  const { email, password, cedula, nombre, apellido, telefono, fecha_nacimiento, talla } = req.body ?? {};

  // Validaciones básicas (la base también valida dentro de sp_registrar_miembro)
  if (!email || !/^\S+@\S+\.\S+$/.test(email)) throw crearError(400, 'El correo no es válido');
  if (!password || password.length < 8) {
    throw crearError(400, 'La contraseña debe tener al menos 8 caracteres');
  }
  if (!cedula || !/^\d{10}$/.test(cedula)) throw crearError(400, 'La cédula debe tener 10 dígitos');
  if (!nombre?.trim() || !apellido?.trim()) {
    throw crearError(400, 'El nombre y el apellido son obligatorios');
  }
  if (fecha_nacimiento && !/^\d{4}-\d{2}-\d{2}$/.test(fecha_nacimiento)) {
    throw crearError(400, 'La fecha de nacimiento debe tener el formato aaaa-mm-dd');
  }

  // La contraseña se guarda solo como hash bcrypt (10 rondas de sal)
  const hash = await bcrypt.hash(password, 10);

  try {
    // CALL y SELECT @id en la MISMA conexión (ver llamarConSalida en config/db.js)
    const salida = await llamarConSalida(
      'CALL sp_registrar_miembro(?, ?, ?, ?, ?, ?, ?, ?, @id_miembro)',
      [email, hash, cedula, nombre, apellido, telefono || null, fecha_nacimiento || null, talla || null],
      'SELECT @id_miembro AS id_miembro',
    );
    res.status(201).json({ mensaje: 'Registro exitoso', id_miembro: salida.id_miembro });
  } catch (err) {
    // Correo o cédula repetidos: damos un mensaje más claro que el genérico
    if (err.code === 'ER_DUP_ENTRY') {
      throw crearError(409, 'Ya existe una cuenta con ese correo o esa cédula');
    }
    throw err; // el resto lo resuelve el manejador central
  }
}

// POST /api/auth/login
export async function login(req, res) {
  const { email, password } = req.body ?? {};
  if (!email || !password) throw crearError(400, 'Ingresa tu correo y tu contraseña');

  // Consulta parametrizada (?): el texto del usuario nunca se mezcla con el SQL
  const [filas] = await pool.query(`${SQL_USUARIO} WHERE u.email_usr = ? AND u.activo = 1`, [
    email.trim().toLowerCase(),
  ]);
  const usuario = filas[0];

  // Mismo mensaje si no existe el correo o si la contraseña no coincide (no damos pistas)
  const coincide = usuario && (await bcrypt.compare(password, usuario.password_usr));
  if (!coincide) throw crearError(401, 'Correo o contraseña incorrectos');

  await pool.query('UPDATE usuario SET ultimo_acceso = NOW() WHERE id_usuario = ?', [usuario.id_usuario]);

  const datos = datosPublicos(usuario);
  // El token lleva quién es y su rol; vence en 8 horas
  const token = jwt.sign(
    { id_usuario: datos.id_usuario, id_miembro: datos.id_miembro, rol: datos.rol },
    process.env.JWT_SECRET,
    { expiresIn: '8h' },
  );

  res.json({ token, usuario: datos });
}

// GET /api/auth/yo  (requiere verificarToken)
export async function yo(req, res) {
  const [filas] = await pool.query(`${SQL_USUARIO} WHERE u.id_usuario = ? AND u.activo = 1`, [
    req.usuario.id_usuario,
  ]);
  if (!filas[0]) throw crearError(404, 'Usuario no encontrado');
  res.json({ usuario: datosPublicos(filas[0]) });
}
