// Rutas de reportes: /api/reportes/... Solo MARKETING.
import { Router } from 'express';
import { verificarToken, soloRol } from '../middlewares/auth.js';
import { listar, datos, pdf } from '../controllers/reportes.controller.js';

const router = Router();

router.use(verificarToken, soloRol('MARKETING'));

router.get('/', listar);             // reportes disponibles
router.get('/:nombre', datos);       // datos en JSON
router.get('/:nombre/pdf', pdf);     // descarga en PDF

export default router;
