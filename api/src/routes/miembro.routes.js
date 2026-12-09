// Rutas del miembro. Todas exigen sesión y rol MIEMBRO.
// El id_miembro de cada operación sale SIEMPRE del token (req.usuario), nunca del body.
import { Router } from 'express';
import { verificarToken, soloRol } from '../middlewares/auth.js';
import * as miembros from '../controllers/miembros.controller.js';
import * as eventos from '../controllers/eventos.controller.js';
import * as retos from '../controllers/retos.controller.js';
import * as productos from '../controllers/productos.controller.js';
import * as pedidos from '../controllers/pedidos.controller.js';

const router = Router();

// Middlewares que se ponen delante de cada ruta del miembro
const soloMiembro = [verificarToken, soloRol('MIEMBRO')];

// Categorías: las puede ver cualquier usuario con sesión (miembro o marketing)
router.get('/categorias', verificarToken, productos.listarCategorias);

// Perfil y puntos
router.get('/miembro/perfil', soloMiembro, miembros.perfil);
router.get('/miembro/puntos', soloMiembro, miembros.historialPuntos);

// Eventos
router.get('/eventos', soloMiembro, eventos.listarParaMiembro);
router.post('/eventos/:id/inscripcion', soloMiembro, eventos.inscribirse);
router.delete('/eventos/:id/inscripcion', soloMiembro, eventos.retirarse);

// Retos
router.get('/retos', soloMiembro, retos.listarParaMiembro);
router.post('/retos/:id/participacion', soloMiembro, retos.unirse);

// Tienda y pedidos
router.get('/productos', soloMiembro, productos.listarActivos);
router.post('/pedidos', soloMiembro, pedidos.crear);
router.get('/pedidos/mios', soloMiembro, pedidos.mios);
router.post('/pedidos/:id/cancelar', soloMiembro, pedidos.cancelarPropio);

export default router;
