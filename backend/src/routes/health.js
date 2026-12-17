import { Router } from 'express';
import { pool } from '../db.js';
const router = Router();
router.get('/', async (_req, res) => {
  try { await pool.query('SELECT 1'); res.json({ data: { status: 'ok', database: 'connected' } }); }
  catch { res.status(503).json({ error: { code: 'DB_UNAVAILABLE', message: 'Database unavailable.' } }); }
});
export default router;
