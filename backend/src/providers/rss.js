import Parser from 'rss-parser';
const parser=new Parser({timeout:15000,headers:{'User-Agent':'WorldPulseNewsAggregator/1.0 (+contact the operator)'}});
export async function fetchRssFeed(feed){
 const parsed=await parser.parseURL(feed.url);
 return (parsed.items||[]).map(item=>({
  providerItemId:item.guid||item.id||item.link||null,
  title:(item.title||'').trim(),
  summary:(item.contentSnippet||item.summary||item.content||'').replace(/<[^>]*>/g,' ').slice(0,1200),
  url:item.link,
  imageUrl:item.enclosure?.url||item['media:content']?.$?.url||null,
  author:item.creator||item.author||null,
  languageCode:feed.languageCode||'und',
  category:feed.category||'World',
  countryCode:feed.countryCode||null,
  publishedAt:item.isoDate||item.pubDate||null
 })).filter(x=>x.title&&x.url);
}
