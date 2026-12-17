import { Router } from 'express';
import { z } from 'zod';
import { pool } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
const router=Router();router.use(requireAuth);
router.get('/',async(req,res,next)=>{
 try{
  const r=await pool.query('SELECT preferred_language,theme_mode,country_code FROM users WHERE id=$1',[req.user.sub]);
  res.json({data:r.rows[0]||{}});
 }catch(e){next(e);}
});
router.patch('/',async(req,res,next)=>{
 const p=z.object({language:z.string().max(12).optional(),theme:z.enum(['system','light','dark']).optional(),countryCode:z.string().length(2).nullable().optional()}).safeParse(req.body);
 if(!p.success)return res.status(400).json({error:{code:'INVALID_INPUT',message:'Invalid preferences.'}});
 const {language,theme,countryCode}=p.data;
 try{
  const r=await pool.query(`UPDATE users SET
   preferred_language=COALESCE($2,preferred_language),
   theme_mode=COALESCE($3,theme_mode),
   country_code=CASE WHEN $4::boolean THEN $5 ELSE country_code END,
   updated_at=now() WHERE id=$1
   RETURNING preferred_language,theme_mode,country_code`,
   [req.user.sub,language,theme,countryCode!==undefined,countryCode??null]);
  res.json({data:r.rows[0]});
 }catch(e){next(e);}
});
export default router;
