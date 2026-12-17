import { Router } from 'express';
import { z } from 'zod';
import { pool } from '../db.js';
import { requireAuth } from '../middleware/auth.js';
const router=Router();
router.use(requireAuth);
router.get('/',async(req,res,next)=>{
 try{
  const r=await pool.query(`SELECT b.item_type,b.item_id,b.created_at,
   CASE WHEN b.item_type='article' THEN a.title WHEN b.item_type='event' THEN e.title ELSE si.topic END AS title,
   CASE WHEN b.item_type='article' THEN a.image_url WHEN b.item_type='event' THEN e.image_url ELSE si.media_url END AS image_url
   FROM bookmarks b LEFT JOIN articles a ON b.item_type='article' AND a.id=b.item_id
   LEFT JOIN events e ON b.item_type='event' AND e.id=b.item_id
   LEFT JOIN social_items si ON b.item_type='social' AND si.id=b.item_id
   WHERE b.user_id=$1 ORDER BY b.created_at DESC`,[req.user.sub]);
  res.json({data:r.rows});
 }catch(e){next(e);}
});
router.post('/',async(req,res,next)=>{
 const p=z.object({itemType:z.enum(['article','event','social']),itemId:z.string().uuid()}).safeParse(req.body);
 if(!p.success)return res.status(400).json({error:{code:'INVALID_INPUT',message:'Invalid bookmark.'}});
 const {itemType,itemId}=p.data;
 const table=itemType==='article'?'articles':itemType==='event'?'events':'social_items';
 try{
  const exists=await pool.query(`SELECT id FROM ${table} WHERE id=$1`,[itemId]);
  if(!exists.rowCount)return res.status(404).json({error:{code:'NOT_FOUND',message:'Content not found.'}});
  await pool.query('INSERT INTO bookmarks(user_id,item_type,item_id) VALUES($1,$2,$3) ON CONFLICT DO NOTHING',[req.user.sub,itemType,itemId]);
  res.status(201).json({data:{saved:true}});
 }catch(e){next(e);}
});
router.delete('/:type/:id',async(req,res,next)=>{
 const p=z.object({type:z.enum(['article','event','social']),id:z.string().uuid()}).safeParse({type:req.params.type,id:req.params.id});
 if(!p.success)return res.status(400).json({error:{code:'INVALID_INPUT',message:'Invalid bookmark.'}});
 try{
  await pool.query('DELETE FROM bookmarks WHERE user_id=$1 AND item_type=$2 AND item_id=$3',[req.user.sub,p.data.type,p.data.id]);
  res.json({data:{saved:false}});
 }catch(e){next(e);}
});
export default router;
