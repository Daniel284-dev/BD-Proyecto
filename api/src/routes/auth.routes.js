// Rutas de autenticación: /api/auth/...
import { Router } from 'express';
import { registro, login, yo } from '../controllers/auth.controller.js';
import { verificarToken } from '../middlewares/auth.js';

const router = Router();

router.post('/registro', registro);      // público
router.post('/login', login);            // público
router.get('/yo', verificarToken, yo);   // requiere sesión

export default router;
