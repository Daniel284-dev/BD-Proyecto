// Middlewares de seguridad: se ponen delante de las rutas protegidas.
import jwt from 'jsonwebtoken';

// Revisa que la petición traiga un token válido: "Authorization: Bearer <token>"
export function verificarToken(req, res, next) {
  const cabecera = req.headers.authorization || '';
  const [tipo, token] = cabecera.split(' ');

  if (tipo !== 'Bearer' || !token) {
    return res.status(401).json({ error: 'Debes iniciar sesión' });
  }

  try {
    // Si el token es válido, guardamos sus datos { id_usuario, id_miembro, rol } en req.usuario
    req.usuario = jwt.verify(token, process.env.JWT_SECRET);
    next();
  } catch {
    // Token vencido, alterado o firmado con otra clave
    return res.status(401).json({ error: 'La sesión expiró o no es válida' });
  }
}

// Permite pasar solo a los roles indicados. Uso: soloRol('MARKETING')
// Debe ir después de verificarToken.
export function soloRol(...roles) {
  return (req, res, next) => {
    if (!req.usuario || !roles.includes(req.usuario.rol)) {
      return res.status(403).json({ error: 'No tienes permiso para esta acción' });
    }
    next();
  };
}
