import 'dotenv/config';
import { pool } from '../db.js';
import { fetchRssFeed } from '../providers/rss.js';
import { fetchGNews } from '../providers/gnews.js';
import { fetchEventbrite } from '../providers/eventbrite.js';

function rssConfig(){
 try{return JSON.parse(process.env.RSS_FEEDS_JSON||'[]');}
 catch{console.error('RSS_FEEDS_JSON is invalid JSON');return [];}
}
async function sourceId(name,type,meta={}){
 const r=await pool.query(`INSERT INTO sources(name,source_type,website_url,country_code,language_code,terms_url)
 VALUES($1,$2,$3,$4,$5,$6) ON CONFLICT(name,source_type) DO UPDATE SET enabled=true
 RETURNING id`,[name,type,meta.websiteUrl||null,meta.countryCode||null,meta.languageCode||null,meta.termsUrl||null]);
 return r.rows[0].id;
}
async function saveArticles(source,items){
 let saved=0;
 for(const a of items){
  if(!a.title||!a.url)continue;
  const r=await pool.query(`INSERT INTO articles(source_id,provider_item_id,title,summary,canonical_url,image_url,author,
    language_code,category,country_code,published_at,raw_metadata)
   VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12)
   ON CONFLICT DO NOTHING`,
   [source,a.providerItemId,a.title,a.summary,a.url,a.imageUrl,a.author,a.languageCode,a.category,a.countryCode,a.publishedAt?new Date(a.publishedAt):null,JSON.stringify({ingestedBy:'worldpulse'})]);
  saved+=r.rowCount;
 }
 return saved;
}
async function saveEvents(source,items){
 let saved=0;
 for(const e of items){
  const r=await pool.query(`INSERT INTO events(source_id,provider_item_id,title,description,category,organizer,image_url,event_url,
   starts_at,ends_at,timezone,is_online,venue_name,address,country_code,city)
   VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16)
   ON CONFLICT(source_id,provider_item_id) DO NOTHING`,
   [source,e.providerItemId,e.title,e.description,e.category,e.organizer,e.imageUrl,e.eventUrl,e.startsAt,e.endsAt,e.timezone,e.isOnline,e.venueName,e.address,e.countryCode,e.city]);
  saved+=r.rowCount;
 }
 return saved;
}
async function runProvider(name,type,fn,meta={}){
 const sid=await sourceId(name,type,meta);
 const run=await pool.query('INSERT INTO ingestion_runs(source_id) VALUES($1) RETURNING id',[sid]);
 try{
  const items=await fn();
  const saved=type==='events'?await saveEvents(sid,items):await saveArticles(sid,items);
  await pool.query(`UPDATE ingestion_runs SET finished_at=now(),status='success',items_seen=$2,items_saved=$3 WHERE id=$1`,[run.rows[0].id,items.length,saved]);
  await pool.query('UPDATE sources SET last_success_at=now(),last_error=NULL WHERE id=$1',[sid]);
  console.log(`${name}: saw ${items.length}, saved ${saved}`);
 }catch(err){
  await pool.query(`UPDATE ingestion_runs SET finished_at=now(),status='failed',error_message=$2 WHERE id=$1`,[run.rows[0].id,String(err.message).slice(0,1000)]);
  await pool.query('UPDATE sources SET last_error=$2 WHERE id=$1',[sid,String(err.message).slice(0,1000)]);
  console.error(`${name} ingestion failed:`,err.message);
 }
}
export async function runIngestion(){
 for(const feed of rssConfig()){
  if(!feed.name||!feed.url)continue;
  await runProvider(feed.name,'rss',()=>fetchRssFeed(feed),feed);
 }
 if(process.env.GNEWS_API_KEY)await runProvider('GNews','publisher',fetchGNews,{websiteUrl:'https://gnews.io'});
 if(process.env.EVENTBRITE_PRIVATE_TOKEN)await runProvider('Eventbrite','events',fetchEventbrite,{websiteUrl:'https://www.eventbrite.com'});
}
if(import.meta.url===`file://${process.argv[1]}`){
 await runIngestion();await pool.end();
}
