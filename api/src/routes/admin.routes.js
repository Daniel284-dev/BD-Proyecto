// Rutas de marketing: /api/admin/... Todas exigen sesión y rol MARKETING.
import { Router } from 'express';
import { verificarToken, soloRol } from '../middlewares/auth.js';
import * as panel from '../controllers/panel.controller.js';
import * as miembros from '../controllers/miembros.controller.js';
import * as eventos from '../controllers/eventos.controller.js';
import * as retos from '../controllers/retos.controller.js';
import * as productos from '../controllers/productos.controller.js';
import * as pedidos from '../controllers/pedidos.controller.js';

const router = Router();

// Autorización real: sin token → 401, con token de miembro → 403
router.use(verificarToken, soloRol('MARKETING'));

// Panel de indicadores
router.get('/panel', panel.indicadores);

// Eventos
router.get('/eventos', eventos.listarTodos);
router.post('/eventos', eventos.crear);
router.put('/eventos/:id', eventos.editar);
router.patch('/eventos/:id/estado', eventos.cambiarEstado);
router.delete('/eventos/:id', eventos.eliminar);
router.get('/eventos/:id/inscritos', eventos.inscritos);
router.post('/eventos/:id/asistencia/:idMiembro', eventos.registrarAsistencia);

// Retos
router.get('/retos', retos.listarTodos);
router.post('/retos', retos.crear);
router.put('/retos/:id', retos.editar);
router.get('/retos/:id/participantes', retos.participantes);
router.post('/retos/:id/avance/:idMiembro', retos.registrarAvance);

// Productos y categorías (los productos no se borran: se desactivan)
router.get('/productos', productos.listarTodos);
router.post('/productos', productos.crear);
router.put('/productos/:id', productos.editar);
router.patch('/productos/:id/estado', productos.cambiarEstado);
router.get('/categorias', productos.listarCategorias);
router.post('/categorias', productos.crearCategoria);

// Pedidos (no se borran: se cancelan)
router.get('/pedidos', pedidos.listarTodos);
router.get('/pedidos/:id', pedidos.detalle);
router.post('/pedidos/:id/cancelar', pedidos.cancelarComoMarketing);

// Miembros
router.get('/miembros', miembros.listarMiembros);

export default router;
