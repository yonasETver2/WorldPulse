import { Router } from 'express';
import { z } from 'zod';
import { pool } from '../db.js';
const router = Router();
const schema = z.object({
 q:z.string().trim().max(200).optional(), category:z.string().trim().max(60).optional(),
 country:z.string().trim().length(2).optional(), language:z.string().trim().max(12).optional(),
 sourceId:z.string().uuid().optional(), from:z.string().datetime().optional(), to:z.string().datetime().optional(),
 sort:z.enum(['latest','oldest','popular']).default('latest'),
 limit:z.coerce.number().int().min(1).max(50).default(20),
 offset:z.coerce.number().int().min(0).max(10000).default(0),
});
router.get('/', async(req,res,next)=>{
 const p=schema.safeParse(req.query);
 if(!p.success) return res.status(400).json({error:{code:'INVALID_FILTERS',message:'One or more filters are invalid.'}});
 const f=p.data, values=[], where=[`a.status='published'`];
 const add=(sql,val)=>{values.push(val);where.push(sql.replace('?',`$${values.length}`));};
 if(f.q){values.push(f.q);where.push(`(a.title ILIKE '%' || $${values.length} || '%' OR coalesce(a.summary,'') ILIKE '%' || $${values.length} || '%')`);}
 if(f.category)add('a.category = ?',f.category);
 if(f.country)add('a.country_code = ?',f.country.toUpperCase());
 if(f.language)add('a.language_code = ?',f.language);
 if(f.sourceId)add('a.source_id = ?',f.sourceId);
 if(f.from)add('a.published_at >= ?',f.from);
 if(f.to)add('a.published_at <= ?',f.to);
 values.push(f.limit,f.offset);
 const order=f.sort==='oldest'?'ASC':'DESC';
 try{
  const result=await pool.query(
   `SELECT a.id,a.title,a.summary,a.canonical_url,a.image_url,a.author,a.language_code,
    a.category,a.country_code,a.city,a.published_at,s.name AS source_name,s.website_url AS source_url
    FROM articles a LEFT JOIN sources s ON s.id=a.source_id
    WHERE ${where.join(' AND ')} ORDER BY a.published_at ${order} NULLS LAST
    LIMIT $${values.length-1} OFFSET $${values.length}`,values);
  res.json({data:result.rows,meta:{limit:f.limit,offset:f.offset,hasMore:result.rows.length===f.limit}});
 }catch(err){next(err);}
});
router.get('/:id',async(req,res,next)=>{
 try{
  const r=await pool.query(
   `SELECT a.*,s.name AS source_name,s.website_url AS source_url
    FROM articles a LEFT JOIN sources s ON s.id=a.source_id WHERE a.id=$1 AND a.status='published'`,
   [req.params.id]);
  if(!r.rowCount)return res.status(404).json({error:{code:'NOT_FOUND',message:'Story not found.'}});
  res.json({data:r.rows[0]});
 }catch(err){next(err);}
});
export default router;
