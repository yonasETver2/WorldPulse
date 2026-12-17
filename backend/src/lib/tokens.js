import crypto from 'node:crypto';
import jwt from 'jsonwebtoken';

export function createAccessToken(user) {
  return jwt.sign(
    { email: user.email, name: user.display_name },
    process.env.JWT_ACCESS_SECRET,
    { subject: user.id, expiresIn: `${Number(process.env.ACCESS_TOKEN_MINUTES || 15)}m`, issuer: 'worldpulse-api', audience: 'worldpulse-mobile' }
  );
}
export function createRefreshToken() {
  return crypto.randomBytes(48).toString('base64url');
}
export function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}
