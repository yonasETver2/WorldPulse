export async function fetchEventbrite(){
 const token=process.env.EVENTBRITE_PRIVATE_TOKEN;
 if(!token)return [];
 const url=new URL('https://www.eventbriteapi.com/v3/events/search/');
 url.searchParams.set('expand','venue,organizer');
 url.searchParams.set('page_size','50');
 const response=await fetch(url,{headers:{Authorization:`Bearer ${token}`},signal:AbortSignal.timeout(20000)});
 if(!response.ok)throw new Error(`Eventbrite returned HTTP ${response.status}`);
 const body=await response.json();
 return (body.events||[]).map(e=>({
  providerItemId:e.id,title:e.name?.text||'',description:e.description?.text||'',
  category:e.category_id||'Community',organizer:e.organizer?.name||null,
  imageUrl:e.logo?.url||null,eventUrl:e.url||null,startsAt:e.start?.utc,
  endsAt:e.end?.utc,timezone:e.start?.timezone||null,
  isOnline:e.online_event===true,venueName:e.venue?.name||null,
  address:e.venue?.address?.localized_address_display||null,
  city:e.venue?.address?.city||null,countryCode:e.venue?.address?.country?.toUpperCase()||null
 })).filter(e=>e.title&&e.startsAt);
}
