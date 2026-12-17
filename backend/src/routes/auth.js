import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { z } from 'zod';
import { pool } from '../db.js';
import { createAccessToken, createRefreshToken, hashToken } from '../lib/tokens.js';
import { optionalAuth, requireAuth } from '../middleware/auth.js';

const router = Router();
const registerSchema = z.object({
  email: z.string().email().max(254).transform(v => v.toLowerCase()),
  password: z.string().min(10).max(128),
  displayName: z.string().trim().min(2).max(80),
  language: z.string().max(12).default('en'),
});
const loginSchema = z.object({ email: z.string().email().transform(v => v.toLowerCase()), password: z.string().min(1).max(128) });

async function issueSession(res, user) {
  const accessToken = createAccessToken(user);
  const refreshToken = createRefreshToken();
  const days = Number(process.env.REFRESH_TOKEN_DAYS || 30);
  await pool.query(
    `INSERT INTO refresh_tokens(user_id, token_hash, expires_at) VALUES($1,$2,now() + ($3 || ' days')::interval)`,
    [user.id, hashToken(refreshToken), String(days)]
  );
  res.json({ data: { accessToken, refreshToken, user: { id: user.id, email: user.email, displayName: user.display_name, language: user.preferred_language } } });
}

router.post('/register', async (req, res, next) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Check your name, email and password. Password must be at least 10 characters.' } });
  try {
    const { email, password, displayName, language } = parsed.data;
    const passwordHash = await bcrypt.hash(password, 12);
    const result = await pool.query(
      `INSERT INTO users(email,password_hash,display_name,preferred_language)
       VALUES($1,$2,$3,$4) RETURNING id,email,display_name,preferred_language`,
      [email,passwordHash,displayName,language]
    );
    await issueSession(res, result.rows[0]);
  } catch (err) {
    if (err.code === '23505') return res.status(409).json({ error: { code: 'EMAIL_EXISTS', message: 'An account with this email already exists.' } });
    next(err);
  }
});
router.post('/login', async (req, res, next) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'Enter a valid email and password.' } });
  try {
    const result = await pool.query('SELECT id,email,password_hash,display_name,preferred_language FROM users WHERE email=$1', [parsed.data.email]);
    const user = result.rows[0];
    if (!user || !(await bcrypt.compare(parsed.data.password, user.password_hash))) {
      return res.status(401).json({ error: { code: 'INVALID_CREDENTIALS', message: 'Email or password is incorrect.' } });
    }
    await issueSession(res, user);
  } catch (err) { next(err); }
});
router.post('/refresh', async (req, res, next) => {
  const token = z.string().min(20).safeParse(req.body?.refreshToken);
  if (!token.success) return res.status(400).json({ error: { code: 'INVALID_TOKEN', message: 'Refresh token is required.' } });
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const found = await client.query(
      `SELECT rt.id AS token_id,u.id,u.email,u.display_name,u.preferred_language
       FROM refresh_tokens rt JOIN users u ON u.id=rt.user_id
       WHERE rt.token_hash=$1 AND rt.revoked_at IS NULL AND rt.expires_at>now() FOR UPDATE`,
      [hashToken(token.data)]
    );
    if (!found.rowCount) { await client.query('ROLLBACK'); return res.status(401).json({ error: { code: 'SESSION_EXPIRED', message: 'Please sign in again.' } }); }
    await client.query('UPDATE refresh_tokens SET revoked_at=now() WHERE id=$1', [found.rows[0].token_id]);
    const user = found.rows[0], refreshToken = createRefreshToken();
    await client.query(
      `INSERT INTO refresh_tokens(user_id,token_hash,expires_at) VALUES($1,$2,now()+($3 || ' days')::interval)`,
      [user.id,hashToken(refreshToken),String(Number(process.env.REFRESH_TOKEN_DAYS || 30))]
    );
    await client.query('COMMIT');
    res.json({ data: { accessToken: createAccessToken(user), refreshToken, user: { id:user.id,email:user.email,displayName:user.display_name,language:user.preferred_language } } });
  } catch (err) { await client.query('ROLLBACK'); next(err); }
  finally { client.release(); }
});
router.post('/logout', async (req, res, next) => {
  const token = z.string().min(20).safeParse(req.body?.refreshToken);
  if (!token.success) return res.json({ data: { loggedOut: true } });
  try {
    await pool.query('UPDATE refresh_tokens SET revoked_at=now() WHERE token_hash=$1 AND revoked_at IS NULL', [hashToken(token.data)]);
    res.json({ data: { loggedOut: true } });
  } catch (err) { next(err); }
});
router.get('/me', optionalAuth, requireAuth, async (req,res,next) => {
  try {
    const r = await pool.query('SELECT id,email,display_name,preferred_language,theme_mode,country_code FROM users WHERE id=$1',[req.user.sub]);
    if (!r.rowCount) return res.status(404).json({ error:{code:'USER_NOT_FOUND',message:'Account not found.'} });
    res.json({ data: r.rows[0] });
  } catch(err) { next(err); }
});
export default router;
