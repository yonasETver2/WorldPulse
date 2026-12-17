import jwt from 'jsonwebtoken';
export function optionalAuth(req, _res, next) {
  const header = req.headers.authorization || '';
  if (header.startsWith('Bearer ')) {
    try { req.user = jwt.verify(header.slice(7), process.env.JWT_ACCESS_SECRET, { issuer: 'worldpulse-api', audience: 'worldpulse-mobile' }); }
    catch { /* allow guest browsing; protected routes still reject */ }
  }
  next();
}
export function requireAuth(req, res, next) {
  if (!req.user?.sub) return res.status(401).json({ error: { code: 'AUTH_REQUIRED', message: 'Please sign in to continue.' } });
  next();
}
