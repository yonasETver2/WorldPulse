import { Router } from 'express';
import { z } from 'zod';
import { pool } from '../db.js';
const router=Router();
const schema=z.object({
 q:z.string().trim().max(200).optional(),category:z.string().trim().max(60).optional(),
 country:z.string().trim().length(2).optional(),from:z.string().datetime().optional(),
 to:z.string().datetime().optional(),online:z.enum(['true','false']).optional(),
 lat:z.coerce.number().min(-90).max(90).optional(),lng:z.coerce.number().min(-180).max(180).optional(),
 radiusKm:z.coerce.number().min(1).max(500).default(50),
 limit:z.coerce.number().int().min(1).max(50).default(20),offset:z.coerce.number().int().min(0).max(10000).default(0)
});
router.get('/',async(req,res,next)=>{
 const p=schema.safeParse(req.query);
 if(!p.success)return res.status(400).json({error:{code:'INVALID_FILTERS',message:'Invalid event filters.'}});
 const f=p.data,v=[],w=[`e.status='published'`,`e.starts_at >= now()`];
 const add=(sql,val)=>{v.push(val);w.push(sql.replace('?',`$${v.length}`));};
 if(f.q){v.push(f.q);w.push(`(e.title ILIKE '%'||$${v.length}||'%' OR coalesce(e.description,'') ILIKE '%'||$${v.length}||'%')`);}
 if(f.category)add('e.category = ?',f.category);
 if(f.country)add('e.country_code = ?',f.country.toUpperCase());
 if(f.from)add('e.starts_at >= ?',f.from);
 if(f.to)add('e.starts_at <= ?',f.to);
 if(f.online)add('e.is_online = ?',f.online==='true');
 if(f.lat!==undefined&&f.lng!==undefined){
   v.push(f.lng,f.lat,f.radiusKm*1000);
   w.push(`(e.location IS NOT NULL AND ST_DWithin(e.location,ST_SetSRID(ST_MakePoint($${v.length-2},$${v.length-1}),4326)::geography,$${v.length}))`);
 }
 v.push(f.limit,f.offset);
 try{
  const r=await pool.query(`SELECT e.id,e.title,e.description,e.category,e.organizer,e.image_url,e.event_url,
   e.starts_at,e.ends_at,e.timezone,e.is_online,e.venue_name,e.address,e.country_code,e.city,e.language_code
   FROM events e WHERE ${w.join(' AND ')} ORDER BY e.starts_at ASC LIMIT $${v.length-1} OFFSET $${v.length}`,v);
  res.json({data:r.rows,meta:{limit:f.limit,offset:f.offset,hasMore:r.rows.length===f.limit}});
 }catch(err){next(err);}
});
router.get('/:id',async(req,res,next)=>{
 try{const r=await pool.query('SELECT * FROM events WHERE id=$1 AND status=$2',[req.params.id,'published']);
 if(!r.rowCount)return res.status(404).json({error:{code:'NOT_FOUND',message:'Event not found.'}});
 res.json({data:r.rows[0]});}catch(e){next(e);}
});
export default router;
