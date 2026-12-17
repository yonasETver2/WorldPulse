import { Router } from 'express';
import { pool } from '../db.js';
const router=Router();
router.get('/',async(_req,res,next)=>{
 try{
  const r=await pool.query(`SELECT si.id,si.author_label,si.text_excerpt,si.permalink,si.media_url,
   si.language_code,si.country_code,si.topic,si.published_at,si.metrics,s.name AS source_name
   FROM social_items si LEFT JOIN sources s ON s.id=si.source_id
   WHERE si.visibility_status='public' ORDER BY si.published_at DESC NULLS LAST LIMIT 40`);
  res.json({data:r.rows});
 }catch(e){next(e);}
});
export default router;
