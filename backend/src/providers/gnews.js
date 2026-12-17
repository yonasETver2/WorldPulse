export async function fetchGNews(){
 const key=process.env.GNEWS_API_KEY;
 if(!key)return [];
 const url=new URL('https://gnews.io/api/v4/top-headlines');
 url.searchParams.set('lang','en');url.searchParams.set('max','50');url.searchParams.set('apikey',key);
 const response=await fetch(url,{signal:AbortSignal.timeout(20000)});
 if(!response.ok)throw new Error(`GNews returned HTTP ${response.status}`);
 const body=await response.json();
 return (body.articles||[]).map(a=>({
  providerItemId:a.url,title:a.title||'',summary:a.description||'',url:a.url,imageUrl:a.image||null,
  author:a.source?.name||null,languageCode:'en',category:'World',countryCode:null,publishedAt:a.publishedAt||null
 })).filter(a=>a.title&&a.url);
}
