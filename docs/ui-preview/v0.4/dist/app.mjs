import {SERVICES, TIERS, PROFILE_ORDER, initialState, currentProfile, membership, transition, totals, formatMoney, serviceLabel} from './model.mjs';
import {icon} from './icons.mjs';

const STORAGE_KEY = 'rydeme-menu-v04-iteration-01';
const app = document.querySelector('#app-root');
const overlay = document.querySelector('#overlay-root');
const demoPanel = document.querySelector('#test-panel');
const money = formatMoney;
// The personal-vehicle summary uses runtime information, never an image lookup.
// These values are sample data until the native game adapter is connected.
const previewVehicle = {name:'Albany Primo', health:100};
const esc = value => String(value ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
let persistenceAvailable = true;
let state = initialState();
try {
  const saved = JSON.parse(localStorage.getItem(STORAGE_KEY) || 'null');
  if (saved?.version === 1 && saved.profiles?.main && saved.profiles?.second && saved.settings && (!saved.selectedProfileId || saved.profiles[saved.selectedProfileId])) {
    state = saved;
  }
} catch { persistenceAvailable = false; }
state = transition(state, {type:'TICK'}, Date.now());
let route = state.selectedProfileId ? (state.trip ? 'trip' : 'home') : 'splash';
let selectedProfile = state.selectedProfileId || 'main';
let activityTab = 'rides';
let recordId = state.receiptId;
let settingsOrigin = 'home';
let receiptOrigin = 'activity';
let screenHistory = [];
let dialog = null;
let dialogReturnFocus = null;
let toastTimer;
let hiddenAt = null;
let demoOpen = false;
let closedRoute = 'home';
let firstRender = true;
let graphicsReady = false;
let graphicsLoaded = 0;
const graphicAssets = ['city-sunset.png', 'drivers.png', 'rydeme-partner-logo.webp'];

function save() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state)); }
  catch { if (persistenceAvailable) toast('This browser cannot save changes. You can still try the menus.'); persistenceAvailable = false; }
}
function toast(message) {
  if (!message) return;
  const el = document.querySelector('#toast');
  el.textContent = message;
  el.classList.add('visible');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove('visible'), 4200);
}
function dispatch(event, {silent = false} = {}) {
  const before = state;
  state = transition(state, event, Date.now());
  save();
  if (!silent && state.lastMessage && (state.lastMessage !== before.lastMessage || event.type !== 'TICK')) toast(state.lastMessage);
  return before !== state;
}
function go(next, {replace = false, focus = true} = {}) {
  if (next !== route && !replace) screenHistory.push(route);
  route = next;
  render();
  document.querySelector('.screen-content')?.scrollTo({top:0});
  if (focus) requestAnimationFrame(() => document.querySelector('.page-title h2, .greeting h1, .splash-screen h1, .screen-content h2')?.focus({preventScroll:true}));
}
function back() {
  if (dialog) return closeDialog();
  if (demoOpen && matchMedia('(max-width: 760px)').matches) return setDemoOpen(false);
  if (route === 'splash') return go('profiles', {replace:true});
  if (route === 'closed') return go(state.trip ? 'trip' : closedRoute === 'trip' ? 'home' : closedRoute, {replace:true});
  if (route === 'home') {closedRoute = state.trip ? 'trip' : 'home'; return go('closed', {replace:true});}
  if (route === 'profiles') return state.selectedProfileId ? go('home',{replace:true}) : go('splash',{replace:true});
  if (route === 'settings') return go(settingsOrigin,{replace:true});
  if (route === 'membership' || route === 'achievements') return go('career',{replace:true});
  if (route === 'performance') return go('receipt',{replace:true});
  if (route === 'receipt') return go(receiptOrigin,{replace:true});
  if (route === 'trip') return go('home',{replace:true});
  if (route === 'nearby') return go(state.trip ? 'trip' : 'home',{replace:true});
  if (route === 'help') return go(screenHistory.pop() || 'home',{replace:true});
  return go('home',{replace:true});
}
const badge = (name='Bronze') => `<span class="tier-badge ${esc(name.toLowerCase())}">${icon('crown')}${esc(name)}</span>`;
const button = (label, action, cls='primary', extra='') => `<button class="button ${cls}" data-action="${action}" ${extra}>${label}</button>`;
const getProfile = () => currentProfile(state) || state.profiles.main;
const tierOf = p => membership(p.completed);
const isBusy = () => !!state.trip && state.trip.status !== 'offer';
const isSwitchBlocked = () => state.online || !!state.trip || !!state.detour;
const visibleProfileSelection = () => state.selectedProfileId === 'developer' && !state.settings.developerMode ? 'main' : state.selectedProfileId || 'main';
function cancellationBlock() {
  if (state.trip?.status === 'boarding') return 'Wait for passengers to finish boarding.';
  if (state.trip?.status === 'leaving') return 'This trip has ended. Wait for passenger exit and payment.';
  if (state.trip?.status === 'ride' && !state.trip.vehicleStopped) return 'Stop safely before cancelling an onboard ride.';
  return '';
}
function dispatchPriority(p) {
  const rating=Number(Number(p.rating).toFixed(2));
  return p.reviews<3?'New driver':rating>=4.8?'High Priority':rating>=4.2?'Standard Priority':'Low Priority';
}
const hasPickupProtection = p => p.reviews > 0 && Number(Number(p.rating).toFixed(2)) >= 4.5;
const tierRules = p => TIERS.find(tier => tier.name === tierOf(p).name);
const dispatchWait = p => dispatchPriority(p) === 'Standard Priority' ? tierRules(p).standardWait : dispatchPriority(p) === 'Low Priority' ? 7 : 0;
const membershipCopy = {
  Bronze: {headline:'Your starting membership', points:['Turn group bookings on or off.', 'Shared bookings included; any trip length.']},
  Silver: {headline:'Fewer shared bookings', points:['Shared-offer weighting is halved.', 'Group-booking control stays available.']},
  Gold: {headline:'More choice over your bookings', points:['Turn shared bookings on or off.', 'Prefer Any, Short or Long trips.']},
  Platinum: {headline:'Preference for higher-rate ride types', points:['Favours higher-rate ride types you can offer.', 'Keeps Gold’s booking controls.']},
  Diamond: {headline:'The highest career milestone', points:['All Platinum benefits retained.', 'Top membership reached at 150 rides.']}
};
const secondsLeft = () => Math.max(0, Math.ceil(((state.trip?.expiresAt || 0) - Date.now()) / 1000));
const timeText = s => `${Math.floor(s/60)}:${String(s%60).padStart(2,'0')}`;
function driverPortrait(id) {
  return id === 'developer' ? `<span class="driver-portrait developer-avatar" aria-hidden="true">&lt;/&gt;</span>` : `<span class="driver-portrait portrait-${id}" aria-hidden="true"></span>`;
}
const vehicleArtwork = {
  moto:['carbonrs','Nagasaki Carbon RS'], saver:['issi2','Weeny Issi'],
  economy:['primo','Albany Primo'], economy_xl:['granger','Declasse Granger'],
  premium:['cognoscenti','Enus Cognoscenti'],
  premium_xl:['granger2','Declasse Granger 3600LX'], executive:['superd','Enus Super Diamond']
};
function vehicleArt(id='economy', extraClass='') {
  const [model,name]=vehicleArtwork[id]||vehicleArtwork.economy;
  return `<img class="vehicle-art ${extraClass}" src="./assets/vehicles/${model}.webp" alt="" aria-hidden="true" title="${esc(name)}" decoding="async">`;
}
function pageTop(title, subtitle='', {backButton=true, action='settings'}={}) {
  return `<div class="page-top">${backButton ? `<button class="icon-button back-button" aria-label="Back" data-action="back">${icon('back')}</button>` : ''}<div class="page-title"><h2 tabindex="-1">${title}</h2>${subtitle ? `<p>${subtitle}</p>` : ''}</div>${action ? `<button class="icon-button page-action" aria-label="${action==='settings'?'Open settings':'Help'}" data-action="${action}">${icon(action==='settings'?'settings':'help')}</button>` : ''}</div>`;
}
function brandHeader() {
  return `<header class="app-header"><div class="app-brand"><img src="./assets/rydeme-partner-logo.webp" alt="" width="30" height="30"><svg class="brand-lettering" viewBox="476 520 740 230" role="img" aria-label="rydeme Partner"><defs><clipPath id="app-wordmark-clip"><path d="M476 555 H774 L784 522 H817 L807 555 H1216 V750 H476Z"/></clipPath></defs><image href="./assets/rydeme-partner-logo.webp" x="0" y="0" width="1672" height="941" clip-path="url(#app-wordmark-clip)"/></svg></div><div class="header-actions"><button class="icon-button header-notification" data-action="notifications" aria-label="Driver updates">${icon('bell')}${state.trip?.status==='offer'?'<span class="notification-dot"></span>':''}</button><button class="icon-button" data-action="settings" aria-label="Open settings">${icon('settings')}</button></div></header>`;
}
function nav(active) {
  return `<nav class="bottom-nav" aria-label="App pages">${[['home','Home','home'],['services','Ride Types','car'],['activity','Activity','activity'],['career','Career','career']].map(([id,label,i])=>`<button class="nav-item ${id===active?'active':''}" data-action="nav" data-page="${id}" ${id===active?'aria-current="page"':''}>${icon(i)}<span>${label}</span></button>`).join('')}</nav>`;
}
function activeStrip() {
  if (state.trip) {
    const t = state.trip;
    const labels = {offer:'New ride request',pickup:'Head to pickup',boarding:'Passengers boarding',ride:'Ride in progress',leaving:'Passenger exit pending'};
    return `<button class="active-trip-strip" data-action="open-trip">${icon(t.status==='offer'?'bell':'route')}<span><strong>${labels[t.status]}</strong><small>${t.status==='offer'?`${esc(serviceLabel(t))} · ${money(t.estimate)} estimated`:esc(t.status==='pickup'||t.status==='boarding'?t.pickup:t.destination)}</small></span><span class="trip-strip-label">${t.status==='offer'?`<b data-offer-countdown>${secondsLeft()}s</b>`:'View'}${icon('chevron')}</span></button>`;
  }
  if (state.detour) return `<button class="active-trip-strip" data-action="nearby">${icon(state.detour.kind==='fuel'?'fuel':'wrench')}<span><strong>${state.detour.kind==='fuel'?'Fuel stop':'Repair stop'}</strong><small>${esc(state.detour.name)}</small></span>${icon('chevron')}</button>`;
  return '';
}
function shell(content, active='home', {header=true}={}) {
  return `${header?brandHeader():''}${content}${activeStrip()}${nav(active)}`;
}

function splash() {
  return `<main class="screen-content splash-screen"><div class="splash-scene" aria-hidden="true"></div><div class="splash-topbar"><span class="eyebrow">YOUR CITY. YOUR SHIFT.</span><button class="icon-button" data-action="settings" aria-label="Open settings">${icon('settings')}</button></div><div class="splash-identity"><img class="splash-logo" src="./assets/rydeme-partner-logo.webp" width="176" height="176" alt="RydeME Partner logo"><h1 class="brand-name-accessible" tabindex="-1">rydeme Partner</h1><p class="splash-tagline">${state.settings.corporateHumour?'Going places. At your expense.':'Ready for the road ahead.'}</p></div><div class="splash-footer"><div class="launch-readiness" role="status">${graphicsReady?icon('checkCircle'):'<span class="launch-spinner" aria-hidden="true"></span>'}<span>${graphicsReady?'Ready for your next shift':`Loading your city · ${Math.round(graphicsLoaded/graphicAssets.length*100)}%`}</span></div>${button('Choose driver','start','primary wide',graphicsReady?'':'disabled')}<p class="subtle">v0.4 · Partner app preview</p></div></main>`;
}
function profiles() {
  const ids = PROFILE_ORDER.filter(id => id !== 'developer' || state.settings.developerMode);
  return `${pageTop('Select Driver','Choose a driver profile to continue.',{backButton:false,action:null})}<main class="screen-content profiles-screen"><div class="profile-list">${ids.map(id=>{
    const p=state.profiles[id]; const m=tierOf(p);const selected=id===selectedProfile;
    return `<button class="profile-card ${selected?'selected':''}" data-action="select-card" data-id="${id}" aria-pressed="${selected}"><span class="profile-portrait-wrap">${driverPortrait(id)}</span><span class="profile-info"><span class="profile-name">${esc(p.name)}${id==='developer'?'<span class="tag">Test</span>':''}</span><span class="profile-details">${id==='developer'?'Simulated earnings only':`${m.name} · ${p.completed} rides`}</span><span class="profile-earnings">${money(p.lifetimeEarnings)} <small>earned</small></span><span class="profile-rating">${icon('star')}${p.reviews?`${Number(p.rating).toFixed(2)} rating`:'New driver'}</span></span><span class="profile-tier ${m.name.toLowerCase()}">${icon(id==='developer'?'settings':'crown')}</span><span class="profile-check">${selected?icon('check'):''}</span></button>`;
  }).join('')}${!state.settings.developerMode?`<button class="profile-card profile-locked" data-action="settings" aria-label="Developer profile is disabled. Open settings to enable it."><span class="profile-portrait-wrap">${driverPortrait('developer')}</span><span class="profile-info"><span class="profile-name">Developer</span><span class="profile-details">Dev tools · Testing</span><span class="profile-rating">Enable in Settings</span></span><span class="profile-tier">${icon('lock')}</span></button>`:''}</div><div class="profile-bottom">${button('Continue','continue-profile','primary wide')}${button(`${icon('settings')} Settings`,'settings','secondary wide')}<p class="subtle">Each profile keeps its own driving record.</p></div></main>`;
}
function vehiclePanel() {
  const p=getProfile(); const active = SERVICES.filter(s=>p.enabledServices.includes(s.id));
  const name=previewVehicle.name?.trim() || 'Current vehicle';
  const health=Number.isFinite(previewVehicle.health)?Math.round(Math.max(0,Math.min(100,previewVehicle.health))):null;
  return `<section class="vehicle-card vehicle-card--text" aria-label="Current vehicle"><div class="personal-vehicle-heading"><span>Current vehicle</span><span class="personal-vehicle-health">${health===null?'Health unavailable':`${health}% health`}</span></div><strong class="personal-vehicle-name">${esc(name)}</strong><p class="personal-vehicle-meta">RydeGo eligible · ${active.length?`${active.length} active ride type${active.length===1?'':'s'}`:'No ride types enabled'}</p>${health===null?'':`<div class="condition-bar" role="meter" aria-label="Vehicle health" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${health}"><span style="width:${health}%"></span></div>`}</section>`;
}
function home() {
  const p=getProfile();const m=tierOf(p);const t=totals(p);
  let statusAction;
  if (state.trip) {
    const names = {offer:'New ride request',pickup:'Head to your pickup',boarding:'Passengers boarding',ride:'You’re on a ride',leaving:'Finishing your ride'};
    statusAction=`<button class="status-card busy" data-action="open-trip" aria-label="View current ride"><span class="status-power">${icon(state.trip.status==='offer'?'bell':'route')}</span><span class="status-copy"><strong>${names[state.trip.status]}</strong><small>${esc(['pickup','boarding'].includes(state.trip.status)?state.trip.pickup:state.trip.destination)}</small></span><span class="status-cta">View ride ${icon('chevron')}</span></button>`;
  } else {
    statusAction=`<button class="status-card ${state.online?'online':'offline'}" data-action="toggle-online" aria-label="${state.online?'Go offline':'Go online'}" aria-pressed="${state.online}"><span class="status-power">${icon('power')}</span><span class="status-copy"><strong>${state.online?'You’re Online':'You’re Offline'}</strong><small>${state.online?'Receiving ride requests':'Go online to receive rides'}</small></span><span class="status-cta">${state.online?'Tap to go offline':'Start your shift'}${icon('chevron')}</span></button>`;
  }
  return shell(`<main class="screen-content home-screen"><div class="greeting"><div><p>Good evening,</p><h1 tabindex="-1">${esc(p.name)}</h1></div>${badge(m.name)}</div><div class="home-primary">${statusAction}</div><div class="earnings-panel"><div class="spread"><span class="earnings-caption">Today’s Earnings</span><span class="earnings-period">${t.rides} completed</span></div><div class="display-value">${money(t.earnings)}</div><div class="metric-grid"><div class="metric-item">${icon('car')}<strong>${t.rides}</strong><span>Rides</span></div><div class="metric-item">${icon('star')}<strong>${p.reviews?Number(p.rating).toFixed(2):'—'}</strong><span>Rating</span></div><div class="metric-item">${icon('clock')}<strong>${t.minutes}m</strong><span>Trip time</span></div></div></div>${vehiclePanel()}<div class="demand-row">${icon('sun')}<span>Normal demand <strong>1.00×</strong></span><small>Dry · Evening</small></div><div class="quick-actions"><button class="quick-action" data-action="nearby">${icon('fuel')}<span>Fuel & repair</span></button><button class="quick-action" data-action="nav" data-page="activity">${icon('receipt')}<span>Ride activity</span></button></div>${!p.reviews?`<div class="notice">${icon('info')}<div><strong>Your first ride starts here</strong><p>Your rating appears after your first passenger review.</p></div></div>`:''}${!p.enabledServices.length?button('Choose ride types','nav','secondary wide','data-page="services"'):''}</main>`);
}
function services() {
  const p=getProfile();
  return shell(`${pageTop('Ride Types','Choose the types of rides you want to accept.',{backButton:false,action:null})}<main class="screen-content service-catalogue"><div class="service-vehicle-summary">${icon('car')}<div><strong>Albany Primo</strong><span>2 ride types available with your vehicle</span></div><span class="service-enabled-count">${p.enabledServices.length} enabled</span></div>${state.trip?.status==='offer'?'<p class="message-inline" id="service-offer-lock">Respond to your pending request before changing ride types.</p>':''}<div class="service-list">${SERVICES.map(s=>{
    const enabled=p.enabledServices.includes(s.id); const eligible=s.eligible;
    return `<div class="service-row ${eligible?'eligible':'locked'} ${enabled?'selected':''}"><span class="service-art service-${s.id}">${vehicleArt(s.id)}</span><div class="service-info"><div class="service-name">${esc(s.name)}</div><div class="service-description">${esc(s.description)}</div><div class="service-meta"><span class="service-state ${eligible?'available':'locked'}">${eligible?(enabled?'Enabled':'Available'):'Vehicle required'}</span><span class="service-rate">${Number.isInteger(s.multiplier)?s.multiplier.toFixed(1):s.multiplier}× fare</span></div></div>${eligible?`<button class="switch ${enabled?'on':''}" role="switch" aria-checked="${enabled}" aria-label="${s.name} ride type" data-action="toggle-service" data-id="${s.id}" ${state.trip?.status==='offer'?'disabled aria-describedby="service-offer-lock"':''}><span></span></button>`:`<button class="icon-button" data-action="service-reason" data-id="${s.id}" aria-label="Why ${s.name} is unavailable">${icon('lock')}</button>`}</div>`;
  }).join('')}</div><p class="helper-text">Tap a lock to see the vehicle requirement. Changes apply to future requests.</p></main>`,'services');
}
function nearby() {
  const places=[{kind:'fuel',name:'Globe Oil · Crosstown',distanceKm:1.0},{kind:'repair',name:'Pay ’n’ Spray · Waxman Island',distanceKm:0.3}];
  return shell(`${pageTop('Fuel & repair','Nearest by straight-line distance.',{action:null})}<main class="screen-content">${state.trip?'<div class="message-inline">Finish the current booking before starting a new service stop. You can still end an existing stop.</div>':''}${state.detour?`<div class="stop-banner"><span class="eyebrow">CURRENT STOP</span><strong>${esc(state.detour.name)}</strong><p>The selected stop is shown in your trip summary.</p>${button('End service navigation','clear-detour','secondary wide')}</div>`:''}<div class="nearby-list">${places.map(p=>`<div class="nearby-card"><span class="nearby-icon">${icon(p.kind==='fuel'?'fuel':'wrench')}</span><div class="nearby-info"><span class="eyebrow">${p.kind==='fuel'?'FUEL':'REPAIR'} · ${p.distanceKm.toFixed(1)} KM</span><h3>${p.name}</h3><p>${p.kind==='fuel'?'Fuel station':'Vehicle repair'}</p>${button(state.detour?.kind===p.kind?'Selected stop':'Set as stop','set-detour',state.detour?.kind===p.kind?'secondary small':'primary small',`data-kind="${p.kind}" data-name="${p.name}" data-distance="${p.distanceKm}" ${state.trip?'disabled':''}`)}</div></div>`).join('')}</div><div class="notice">${icon('route')}<div><strong>Smart service stops</strong><p>A stop can add up to 240 seconds to pickup. Long detours are skipped by Smart mode.</p></div></div><p class="helper-text">This preview shows the navigation state. Live GPS is handled by the game.</p></main>`,'home');
}
function routeList(t) {
  return `<div class="route-list"><div class="route-stop"><span class="route-marker"></span><div><span class="route-label">Pickup</span><strong>${esc(t.pickup)}</strong></div></div><div class="route-stop"><span class="route-marker destination"></span><div><span class="route-label">Destination</span><strong>${esc(t.destination)}</strong></div></div></div>`;
}
function trip() {
  const t=state.trip;
  if (!t) return shell(`${pageTop('Current ride','',{action:null})}<main class="screen-content"><div class="empty-state">${icon('car')}<h3>No active ride</h3><p>New requests appear while you’re online.</p>${button('Return home','nav','primary','data-page="home"')}</div></main>`);
  const titles={offer:'New request',pickup:'Head to pickup',boarding:'Boarding',ride:'On your way',leaving:'Finishing your ride'};
  const subtitles={offer:'Review the route before accepting.',pickup:'Your riders are waiting.',boarding:'Wait for your riders to take their seats.',ride:'Keep it smooth. You’re doing well.',leaving:'Payment follows passenger exit.'};
  let mainAction='';
  if(t.status==='offer') mainAction=`<div class="trip-actions">${button('Accept ride','accept','primary wide')}${button('Decline request','decline','secondary wide')}</div>`;
  else mainAction=`<div class="trip-actions">${button('Trip options','trip-options','secondary wide')}</div>`;
  let progress='';
  if(t.status==='offer') progress=`<div class="trip-countdown"><span>Time to respond</span><strong data-offer-countdown>${secondsLeft()}s</strong><div class="progress-track"><span data-offer-progress style="width:${secondsLeft()/30*100}%"></span></div></div>`;
  if(t.status==='pickup') progress=`<div class="trip-status-card compact">${icon('clock')}<div><strong>Pickup window · 2 min</strong><p>${t.pickupKm.toFixed(1)} km to your riders</p></div></div>`;
  if(t.status==='boarding') progress=`<div class="trip-status-card compact">${icon('users')}<div><strong>${t.passengers} passengers boarding</strong><p>Your route updates when everyone is seated.</p></div></div>`;
  if(t.status==='ride'&&state.settings.comfortMeter) progress=`<div class="comfort-panel"><div class="spread"><span>${icon('comfort')} Passenger comfort</span><strong>${t.comfort}%</strong></div><div class="progress-track"><span style="width:${t.comfort}%"></span></div><p>Excellent · Smooth and steady</p></div>`;
  if(t.status==='leaving') progress=`<div class="trip-status-card compact">${icon('clock')}<div><strong>Passengers are leaving</strong><p>We’ll show your receipt when payment is confirmed.</p></div></div>`;
  return shell(`${pageTop(titles[t.status],subtitles[t.status],{action:null})}<main class="screen-content"><div class="trip-hero">${vehicleArt(t.serviceId,'trip-vehicle')}<span class="trip-service">${icon('car')}${esc(serviceLabel(t))}<span class="tag">${t.passengers} riders</span></span><div class="trip-price"><span>Estimated fare</span><strong>${money(t.estimate)}</strong></div></div>${routeList(t)}<div class="trip-facts"><span>${icon('route')} ${t.distanceKm.toFixed(1)} km</span><span>${icon('clock')} ${t.durationMin} min</span><span>1.00×</span></div>${progress}${state.detour?`<div class="stop-banner"><span>${icon(state.detour.kind==='fuel'?'fuel':'wrench')} Service stop</span><strong>${esc(state.detour.name)}</strong><button class="text-link" data-action="clear-detour">End service navigation</button></div>`:''}${mainAction}<div class="helper-text">${t.status==='offer'?'The fare is an estimate. Your final receipt includes tips and any adjustments.':t.status==='leaving'?'Earnings have not been credited yet.':'You can browse other tabs. Your ride stays visible above the navigation.'}</div></main>`);
}
function rideCard(t) {
  return `<button class="ride-card" data-action="view-receipt" data-id="${esc(t.id)}"><span class="ride-type-icon">${icon(t.status==='cancelled'?'close':'car')}</span><span class="ride-route"><strong>${esc(t.destination)}</strong><span>${esc(serviceLabel(t))} · ${esc(t.time||'Today')}</span><small>${t.status==='cancelled'?'Cancelled':`${t.distanceKm.toFixed(1)} km · ${t.stars || 5} / 5 stars`}</small></span><span class="ride-fare ${t.status==='cancelled'?'muted':''}">${money(t.paid ?? 0)}${icon('chevron')}</span></button>`;
}
function activity() {
  const p=getProfile();const t=totals(p);const trips=[...p.trips].sort((a,b)=>(b.completedAt||0)-(a.completedAt||0));
  let content='';
  if(activityTab==='rides') content=trips.length?`<div class="section-heading"><h3>Recent rides</h3><span>Today</span></div><div class="ride-list">${trips.map(rideCard).join('')}</div>`:`<div class="empty-state"><span class="empty-icon">${icon('activity')}</span><h3>Your first ride belongs here</h3><p>Completed rides, receipts and driving feedback will appear after your first booking.</p>${button('Go to Home','nav','primary','data-page="home"')}</div>`;
  if(activityTab==='earnings') {
    const completed=trips.filter(x=>x.status==='completed').slice().reverse();const max=Math.max(...completed.map(x=>x.paid),1);
    content=`<div class="earnings-panel"><span class="earnings-caption">Today’s take-home</span><div class="display-value">${money(t.earnings)}</div><p class="helper-text">From ${t.rides} completed ride${t.rides===1?'':'s'}</p></div>${completed.length?`<div class="mini-chart" role="img" aria-label="Earnings per ride: ${completed.map((x,i)=>`ride ${i+1} ${money(x.paid)}`).join(', ')}">${completed.slice(-7).map((x,i)=>`<div class="chart-column"><strong>${money(x.paid)}</strong><div class="chart-track"><span class="chart-bar" style="height:${Math.max(8,x.paid/max*100)}%"></span></div><span class="chart-label">Ride ${i+1}</span></div>`).join('')}</div>`:`<div class="empty-state"><span class="empty-icon">${icon('money')}</span><h3>No earnings yet</h3><p>Your completed rides will build this view.</p></div>`}<div class="receipt-breakdown"><div class="receipt-row"><span>Ride fares</span><strong>${money(t.baseFare)}</strong></div><div class="receipt-row"><span>Tips</span><strong>+${money(t.tips)}</strong></div><div class="receipt-row"><span>Deductions</span><strong>−${money(t.deductions)}</strong></div><div class="receipt-row total"><span>Take-home</span><strong>${money(t.earnings)}</strong></div></div><p class="helper-text">Career earnings: ${money(p.lifetimeEarnings)} across ${p.completed} completed rides.</p>`;
  }
  if(activityTab==='insights') {
    const completed=trips.filter(x=>x.status==='completed');const comfort=completed.length?Math.round(completed.reduce((n,x)=>n+(x.comfort??100),0)/completed.length):null;
    content=`<div class="section-heading"><h3>Driving insights</h3><span>${completed.length} recent rides</span></div>${completed.length?`<div class="insight-grid"><div class="insight-card">${icon('star')}<span>Driver rating</span><strong>${p.reviews?Number(p.rating).toFixed(2):'—'} <small>/ 5</small></strong></div><div class="insight-card">${icon('comfort')}<span>Average comfort</span><strong>${comfort}%</strong></div><div class="insight-card">${icon('route')}<span>Distance driven</span><strong>${t.distanceKm.toFixed(1)} <small>km</small></strong></div><div class="insight-card">${icon('car')}<span>Completed</span><strong>${t.rides} <small>rides</small></strong></div></div><div class="notice">${icon('checkCircle')}<div><strong>Steady driving, clear results</strong><p>Open a ride for its pickup timing, comfort and fare breakdown.</p></div></div>`:`<div class="empty-state">${icon('trend')}<h3>A little more road ahead</h3><p>Insights appear when a ride has performance data.</p></div>`}<p class="helper-text">Based only on this profile’s recorded rides. No predicted demand or invented comparisons.</p>`;
  }
  return shell(`${pageTop('Activity','Your rides, earnings and progress.',{backButton:false,action:null})}<main class="screen-content"><div class="segment-control" aria-label="Activity view">${[['rides','Rides'],['earnings','Earnings'],['insights','Insights']].map(([id,label])=>`<button class="${activityTab===id?'active':''}" data-action="activity-tab" data-tab="${id}" aria-pressed="${activityTab===id}">${label}</button>`).join('')}</div>${content}</main>`,'activity');
}
function selectedRecord() {return getProfile().trips.find(t=>t.id===recordId);}
function receipt() {
  const t=selectedRecord();
  if(!t) return shell(`${pageTop('Receipt','',{action:null})}<main class="screen-content"><div class="empty-state"><h3>This ride is unavailable</h3>${button('Return to Activity','nav','primary','data-page="activity"')}</div></main>`,'activity');
  const cancelled=t.status==='cancelled';
  return shell(`${pageTop('Ride receipt','Your trip, clearly itemised.',{action:null})}<main class="screen-content"><div class="receipt-hero"><span class="success-mark ${cancelled?'cancelled':''}">${icon(cancelled?'close':'check')}</span><span class="eyebrow">${cancelled?'RIDE CANCELLED':'PAYMENT CONFIRMED'}</span><div class="receipt-total">${money(t.paid)}</div><p>${esc(serviceLabel(t))} · ${esc(t.time||'21:42')} · 21 Dec</p></div>${routeList(t)}<div class="trip-facts"><span>${icon('route')}${t.distanceKm.toFixed(1)} km</span><span>${icon('clock')}${t.durationMin} min</span><span>${icon('users')}${t.passengers||1} riders</span></div><div class="receipt-breakdown">${cancelled?`<div class="receipt-row"><span>Ride payout</span><strong>$0</strong></div><p class="helper-text">Cancellation ended the streak and recorded a ${t.stars}-star review.</p>`:`<div class="receipt-row"><span>Ride fare</span><strong>${money(t.baseFare)}</strong></div><div class="receipt-row"><span>Tip</span><strong class="positive">+${money(t.tip||0)}</strong></div><div class="receipt-row"><span>Late pickup</span><strong>−${money(t.latePenalty||0)}</strong></div><div class="receipt-row"><span>Vehicle damage</span><strong>−${money(t.damagePenalty||0)}</strong></div>`}<div class="receipt-row total"><span>Total earned</span><strong>${money(t.paid)}</strong></div></div><div class="rating-result">${icon('star')}<strong>${t.stars} / 5</strong><span>Passenger review</span></div>${!cancelled?button('View ride performance','performance','secondary wide'):''}${button('Done','receipt-done','primary wide')}</main>`,'activity');
}
function performance() {
  const t=selectedRecord();if(!t) return receipt();
  return shell(`${pageTop('Ride performance','Small details. Better next rides.',{action:null})}<main class="screen-content"><div class="panel"><span class="eyebrow">${esc(serviceLabel(t))}</span><h3>${esc(t.destination)}</h3><div class="receipt-breakdown">${[['Passenger rating',`${t.stars} / 5`],['Pickup',t.latePenalty?'Late':'On time'],['Final comfort',`${t.comfort??100}%`],['Vehicle damage',t.damagePenalty?'Recorded':'None recorded'],['Tip',money(t.tip||0)],['Take-home',money(t.paid)]].map(([label,value])=>`<div class="receipt-row"><span>${label}</span><strong>${value}</strong></div>`).join('')}</div></div><div class="notice">${icon('comfort')}<div><strong>For your next ride</strong><p>Keep a steady pace, arrive on time and protect passenger comfort.</p></div></div>${button('Back to receipt','back-receipt','secondary wide')}</main>`,'activity');
}
function careerBenefit({id, title, value, detail, artwork, glyph, available=true}) {
  return `<button class="career-benefit ${artwork?'illustrated':''}" data-action="career-benefit" data-benefit="${id}" aria-label="${esc(title)}: ${esc(value)}. View details">
    ${artwork?`<span class="benefit-art benefit-art--${artwork}" aria-hidden="true"></span>`:`<span class="benefit-symbol" aria-hidden="true">${icon(glyph)}</span>`}
    <span class="benefit-copy"><strong>${title}</strong><span class="benefit-value ${available?'available':'locked'}">${value}</span><span class="benefit-detail">${detail}</span></span>${icon('chevron')}
  </button>`;
}
function career() {
  const p=getProfile();const m=tierOf(p);const progress=m.nextAt?Math.min(100,p.completed/m.nextAt*100):100;const rules=tierRules(p);
  const protectedPickup=hasPickupProtection(p);const wait=dispatchWait(p);
  return shell(`${pageTop('Career','Build your reputation, one ride at a time.',{backButton:false,action:null})}
  <main class="screen-content career-screen">
    <div class="career-identity">${driverPortrait(p.id)}<div><strong>${esc(p.name)}</strong><span>Your driving career</span></div>${badge(m.name)}</div>
    <section class="membership-card career-membership ${m.name.toLowerCase()}" aria-label="Current membership">
      <div class="membership-heading"><span class="eyebrow">YOUR MEMBERSHIP</span>${icon('crown')}</div>
      <h3>${m.name}</h3><p>${membershipCopy[m.name].headline}</p>
      <div class="membership-progress"><div class="spread"><span>${m.nextName?`Next: ${m.nextName}`:'Highest membership reached'}</span><strong>${m.nextAt?`${p.completed} / ${m.nextAt}`:`${p.completed} rides`}</strong></div><div class="progress-track" role="progressbar" aria-label="Membership progress" aria-valuemin="0" aria-valuemax="100" aria-valuenow="${Math.round(progress)}"><span style="width:${progress}%"></span></div><small>${m.nextAt?`${Math.max(0,m.nextAt-p.completed)} more completed rides to ${m.nextName}`:'All membership milestones completed.'}</small></div>
      ${button('Compare memberships','membership','secondary wide membership-compare-button')}
    </section>
    <div class="metric-grid career-stats"><div class="metric-item">${icon('star')}<strong>${p.reviews?Number(p.rating).toFixed(2):'—'}</strong><span>Rating / 5</span></div><div class="metric-item">${icon('car')}<strong>${p.completed}</strong><span>Completed</span></div><div class="metric-item">${icon('trophy')}<strong>${p.streak}</strong><span>Ride streak</span></div></div>
    <div class="career-earnings">${icon('money')}<span>Career earnings</span><strong>${money(p.lifetimeEarnings)}</strong></div>
    <div class="section-heading benefits-heading"><h3>Driver benefits</h3><span>Tap for details</span></div>
    <div class="career-benefits">
      ${careerBenefit({id:'pickup',title:'Late Pickup Protection',value:protectedPickup?'Available · 30 seconds':'Requires a 4.50 rating',detail:'A little extra time at pickup.',artwork:'pickup',available:protectedPickup})}
      ${careerBenefit({id:'dispatch',title:'Dispatch priority',value:dispatchPriority(p),detail:wait?`+${wait} seconds of extra wait`:'No extra dispatch wait',artwork:'dispatch'})}
      ${careerBenefit({id:'bookings',title:'Booking preferences',value:rules.bookingControls?'Included with your membership':'Unlocks with Gold',detail:rules.bookingControls?'Shared bookings and trip length.':'Reach 30 completed rides.',glyph:'users',available:rules.bookingControls})}
      ${rules.higherRate?careerBenefit({id:'fares',title:'Higher-rate preference',value:'Included with your membership',detail:'Among enabled, eligible ride types.',glyph:'trend'}):''}
    </div>
    <div class="quick-actions"><button class="quick-action" data-action="achievements">${icon('trophy')}<span>Milestones</span></button><button class="quick-action" data-action="help">${icon('help')}<span>Driver guide</span></button></div>
  </main>`,'career');
}
function membershipPage() {
  const p=getProfile();const m=tierOf(p);
  return shell(`${pageTop('Memberships','Five tiers. See what each one adds.',{action:null})}
  <main class="screen-content membership-comparison">
    <div class="comparison-context"><span>${icon('crown')} Your membership <strong>${m.name}</strong></span><span>${p.completed} completed rides</span></div>
    <p class="membership-intro">Membership is earned through completed rides. Extra wait below applies only at Standard Priority.</p>
    <div class="membership-tiers">${TIERS.map(tier=>{
      const copy=membershipCopy[tier.name];const current=tier.name===m.name;const earned=p.completed>=tier.at;
      return `<article class="tier-comparison ${tier.name.toLowerCase()} ${current?'is-current':''}" aria-label="${tier.name} membership${current?', current':''}">
        <div class="tier-comparison-heading"><span class="tier-emblem" aria-hidden="true">${icon('crown')}</span><div><h3>${tier.name}</h3><p>${tier.at===0?'Your first membership':`${tier.at} completed rides`}</p></div><span class="tier-status ${current?'current':earned?'earned':'locked'}">${icon(current?'checkCircle':earned?'check':'lock')}${current?'Current':earned?'Earned':'Locked'}</span></div>
        <p class="tier-headline">${copy.headline}</p><ul class="tier-highlights">${copy.points.map(point=>`<li>${point}</li>`).join('')}</ul>
        <div class="tier-dispatch"><span>${icon('clock')} Extra dispatch wait*</span><strong>${tier.standardWait?`+${tier.standardWait} sec`:'None'}</strong></div>
        ${!earned?`<p class="tier-remaining">${tier.at-p.completed} more completed rides to unlock</p>`:''}
      </article>`;
    }).join('')}</div>
    <div class="membership-rules"><h3>How benefits work</h3>
      <p><strong>*Dispatch wait:</strong> these extra seconds apply at Standard Priority. Demand still affects the base wait. New drivers and High Priority drivers have no extra wait; Low Priority adds 7 seconds at every tier.</p>
      <p><strong>Rating benefits:</strong> Late Pickup Protection is available at every tier with at least one review and a 4.50+ rating. It adds 30 seconds at pickup.</p>
      <p><strong>Booking preferences:</strong> Silver reduces shared-offer weighting on applicable ride types. Gold adds shared-booking controls and trip-length preferences. Preferences apply to future requests.</p>
      <p><strong>Higher-rate preference:</strong> Platinum and Diamond favour higher-rate ride types that are enabled and eligible. Vehicle eligibility and the quoted fare stay the same.</p>
      <p>Diamond retains all Platinum benefits. It is the top career milestone, with no further dispatch-wait reduction.</p>
    </div>
    ${button('Back to Career','nav','secondary wide','data-page="career"')}
  </main>`,'career');
}
function achievements() {
  const p=getProfile();const entries=[['First fare','Complete your first ride.',p.completed>0,Math.min(p.completed,1),1],['Five in a row','Build a streak of five rides.',(p.bestStreak??p.streak)>=5,Math.min(p.bestStreak??p.streak,5),5],['On the road to Platinum','Complete 75 rides.',p.completed>=75,Math.min(p.completed,75),75]];
  return shell(`${pageTop('Milestones','Keep your progress in sight.',{action:null})}<main class="screen-content">${entries.map(([name,description,done,current,target])=>`<div class="panel milestone"><div class="spread"><h3>${icon('trophy')}${name}</h3>${icon(done?'checkCircle':'flag')}</div><p>${description}</p><div class="progress-track"><span style="width:${current/target*100}%"></span></div><p class="helper-text">${current} / ${target}</p></div>`).join('')}</main>`,'career');
}

function toggleRow(label, description, key, value, {rule=false,disabled=false}={}) {
  return `<div class="settings-row"><div class="settings-label"><strong>${label}</strong><span class="settings-description">${description}</span></div><button class="switch ${value?'on':''}" role="switch" aria-checked="${!!value}" aria-label="${label}" data-action="${rule?'toggle-rule':'toggle-setting'}" data-key="${key}" ${disabled?'disabled':''}><span></span></button></div>`;
}
function settings() {
  const p=getProfile();const busy=isBusy();
  const globalOnly=settingsOrigin==='profiles'||settingsOrigin==='splash';
  const body=`${pageTop('Settings',globalOnly?'Interface preferences for every driver.':'Make the app work for your shift.',{action:null})}<main class="screen-content"><div class="settings-group"><h3>Interface</h3>${toggleRow('Larger text','More comfortable reading.','largeText',state.settings.largeText)}${toggleRow('Reduced motion','Keep transitions simple.','reducedMotion',state.settings.reducedMotion)}${toggleRow('Corporate humour','A little personality in your shift.','corporateHumour',state.settings.corporateHumour)}</div><div class="settings-group"><h3>Driving display</h3>${toggleRow('Booking card','Show incoming requests in the HUD preview.','bookingCard',state.settings.bookingCard)}${toggleRow('Comfort meter','Show passenger comfort during a ride.','comfortMeter',state.settings.comfortMeter)}</div>${!globalOnly?`<div class="settings-group"><h3>Driving rules</h3>${busy?`<div class="message-inline">${icon('lock')}Driving rules are locked until this booking ends.</div>`:'<p class="helper-text">These rules are fixed when you accept a booking.</p>'}${toggleRow('Speeding','Assess excessive speed.','speeding',p.rules.speeding,{rule:true,disabled:busy})}${toggleRow('Cornering','Assess sharp turns.','cornering',p.rules.cornering,{rule:true,disabled:busy})}${toggleRow('Damage penalties','Include vehicle damage in ride results.','damagePenalties',p.rules.damagePenalties,{rule:true,disabled:busy})}${toggleRow('Comfort recovery','Allow comfort to recover with steady driving.','comfortRecovery',p.rules.comfortRecovery,{rule:true,disabled:busy})}</div>`:''}<div class="settings-group"><h3>More</h3><button class="settings-row settings-link" data-action="help"><span>${icon('help')} Driver guide</span>${icon('chevron')}</button>${!globalOnly?`<button class="settings-row settings-link" data-action="switch-profile" ${isSwitchBlocked()?'disabled':''}><span>${icon('users')} Switch driver</span>${isSwitchBlocked()?icon('lock'):icon('chevron')}</button>${isSwitchBlocked()?'<p class="helper-text">Go offline and finish any active ride or service stop before switching drivers.</p>':''}`:''}${toggleRow('Developer profile','Show a separate profile for simulated driving.','developerMode',state.settings.developerMode)}</div><div class="settings-about"><img src="./assets/rydeme-partner-logo.webp" width="36" height="36" alt=""><span>RydeME Partner <small>v0.4 · Menu design preview</small></span></div>${!persistenceAvailable?'<p class="message-inline">Changes last for this session only. Browser storage is unavailable.</p>':''}</main>`;
  return globalOnly?body:shell(body,settingsOrigin==='career'?'career':'home',{header:false});
}
function help() {
  const topics=[['Getting started','Choose a driver, review Ride Types, then go online from Home. Your enabled ride types determine which requests you can receive.'],['Understanding your earnings','Career earnings record your completed work. They are not separate profile wallets. The ride receipt shows the fare, tip, deductions and total paid.'],['Ride type eligibility','Your vehicle, usable seats, condition and rating determine eligible ride types. Tap a locked ride type to see its requirement.'],['Late Pickup Protection','Drivers rated 4.50 or above can receive 30 seconds of pickup protection. Drive safely; protection does not remove all late consequences.'],['Cancelling a ride','Before boarding, cancellation records a 2-star review. After boarding, it records a 1-star review. Stop safely before cancelling an onboard ride. Cancellation is unavailable during boarding or passenger exit. There is no payout and your streak ends.'],['Membership','Completed rides progress through Bronze, Silver, Gold, Platinum and Diamond. Membership does not make an unsuitable vehicle eligible for a ride type.'],['Navigation','Home, Ride Types, Activity and Career stay in the same places. A current ride stays above these tabs. Back returns from a detail view; Back on Home closes the app.']];
  const content=`${pageTop('Driver guide','Clear answers for your next shift.',{action:null})}<main class="screen-content"><div class="help-list">${topics.map(([title,body])=>`<details class="help-item"><summary>${title}${icon('chevron')}</summary><p>${body}</p></details>`).join('')}</div></main>`;
  return state.selectedProfileId?shell(content,'career',{header:false}):content;
}
function closed() {
  return `<main class="screen-content closed-screen"><img class="splash-logo" src="./assets/rydeme-partner-logo.webp" alt="RydeME Partner" width="90" height="90"><h2 tabindex="-1">App minimised</h2><p>${state.trip?'Your active ride is still running.':state.online?'You are still online.':'Your driver is ready when you return.'}</p>${button('Reopen RydeME','reopen','primary')}${state.trip?`<div class="notice">${icon('route')}<span>${esc(state.trip.status==='offer'?'New request waiting':state.trip.destination)}</span></div>`:''}</main>`;
}

function renderDemoPanel() {
  const t=state.trip;const p=currentProfile(state);
  const phases=['Profile','Online','Request','Pickup','Boarding','Ride','Exit','Receipt'];
  const index=!p?0:state.receiptId?7:!state.online?0:!t?1:({offer:2,pickup:3,boarding:4,ride:5,leaving:6}[t.status]??1);
  const phaseLabel=t?{offer:'Offer available',pickup:'Heading to pickup',boarding:'Passengers boarding',ride:'Passenger onboard',leaving:'Awaiting passenger exit'}[t.status]:p?(state.online?'Ready for a sample request':'Driver is offline'):'Choose a driver to begin';
  let cta;
  if(!p) cta=button('Choose driver','start','primary wide');
  else if(!state.online) cta=`<p class="helper-text">Tap <strong>Go online</strong> inside the app to begin a shift.</p>${button('Open Home','nav','secondary wide','data-page="home"')}`;
  else if(!t) cta=button(`${icon('bell')} Send sample request`,'send-offer','primary wide');
  else if(t.status==='offer') cta=`<p class="helper-text">Accept or decline the request in the app. It expires after 30 seconds.</p>${button('View request','open-trip','secondary wide')}${button('Expire request','expire-offer','ghost wide')}`;
  else if(t.status==='pickup') cta=button('Arrive at pickup','demo-arrive','primary wide');
  else if(t.status==='boarding') cta=button('Passengers take their seats','demo-board','primary wide');
  else if(t.status==='ride') cta=button('Reach destination','demo-destination','primary wide')+(t.vehicleStopped?'<p class="helper-text">Vehicle stopped safely. Onboard cancellation is available.</p>':button('Stop vehicle safely','demo-stop','secondary wide'));
  else cta=button('Passengers exit · confirm payment','demo-complete','primary wide');
  let hud=`<div class="hud-idle">${icon('car')}<p>${state.online?'Waiting for a booking':'Your ride HUD appears here'}</p></div>`;
  if(t?.status==='offer'&&state.settings.bookingCard) hud=`<div class="hud-request"><div class="spread"><strong>${esc(serviceLabel(t))}</strong><span data-offer-countdown>${secondsLeft()}s</span></div><strong class="hud-fare">${money(t.estimate)} <small>est.</small></strong><p>${esc(t.pickup)}</p><small>${t.passengers} riders · ${t.distanceKm} km</small><div class="row">${button('Decline','decline','secondary small')}${button('Accept','accept','primary small')}</div></div>`;
  else if(t?.status==='offer') hud='<p class="helper-text">Booking card is turned off. The request stays available in the app.</p>';
  else if(t?.status==='pickup'||t?.status==='boarding') hud=`<div class="hud-trip"><span class="eyebrow">${t.status==='pickup'?'HEAD TO PICKUP':'BOARDING'}</span><strong>${esc(t.pickup)}</strong><span>${t.passengers} riders · ${t.status==='pickup'?'2 min window':'Waiting for seats'}</span></div>`;
  else if(t) hud=`<div class="hud-trip"><span class="eyebrow">${t.status==='leaving'?'PASSENGER EXIT':'ON TRIP'}</span><strong>${esc(t.destination)}</strong>${state.settings.comfortMeter?`<div class="spread"><span>Comfort</span><strong>${t.comfort}%</strong></div><div class="progress-track"><span style="width:${t.comfort}%"></span></div>`:''}</div>`;
  demoPanel.innerHTML=`<div class="control-card"><div class="control-heading"><span class="eyebrow">PREVIEW CONTROLS</span><button class="icon-button mobile-demo-close" data-action="toggle-demo" aria-label="Close preview controls">${icon('close')}</button></div><h2>Try a complete ride</h2><p>These controls stand in for events that normally happen in the game.</p><div class="demo-progress" aria-label="${phases[index]} stage">${phases.map((v,i)=>`<span class="${i<=index?'done':''}" title="${v}"></span>`).join('')}</div><div class="control-status">${icon(t?'route':'power')}<span>${phaseLabel}</span></div><div class="control-buttons">${cta}</div><button class="text-link" data-action="replay-loading">Replay launch screen</button></div><div class="hud-panel"><div class="hud-label"><span class="eyebrow">HUD PREVIEW</span><span class="tag">In-game overlay</span></div><div class="hud-preview">${hud}</div></div><div class="review-tip"><strong>Try this</strong><p>${t?'Open Career or Activity during the ride. Your current trip stays one tap away.':'Choose Profile 2 to see the first-use experience without ride history.'}</p></div><p class="helper-text">Sample data · Local to this browser</p>`;
  demoPanel.classList.toggle('is-open',demoOpen);
}

function render({preserveScroll=false}={}) {
  const scroll=preserveScroll?(document.querySelector('.screen-content')?.scrollTop||0):0;
  const focused=document.activeElement;
  const focusKey=preserveScroll&&focused?.dataset?.action?{...focused.dataset}:null;
  document.documentElement.dataset.largeText=String(!!state.settings.largeText);
  document.documentElement.dataset.reducedMotion=String(!!state.settings.reducedMotion);
  const screens={splash,profiles,home,services,nearby,trip,activity,receipt,performance,career,membership:membershipPage,achievements,settings,help,closed};
  app.dataset.screen=route;
  document.querySelector('#phone').dataset.screen=route;
  app.innerHTML=(screens[route]||home)();
  renderDemoPanel();
  if(preserveScroll) {
    const sc=document.querySelector('.screen-content');if(sc)sc.scrollTop=scroll;
    if(focusKey) {
      const candidates=Array.from(app.querySelectorAll('[data-action]'));
      candidates.find(el=>Object.entries(focusKey).every(([key,value])=>el.dataset[key]===value))?.focus({preventScroll:true});
    }
  }
  if(firstRender) firstRender=false;
}
function setDemoOpen(value) {
  demoOpen=value;demoPanel.classList.toggle('is-open',value);
  document.querySelector('.mobile-demo-toggle')?.setAttribute('aria-expanded',String(value));
  if(value&&matchMedia('(max-width: 760px)').matches) demoPanel.querySelector('button')?.focus();
}
function openDialog(kind, data={}) {
  dialogReturnFocus=document.activeElement;
  dialog={kind,...data};renderDialog();
}
function closeDialog() {
  dialog=null;overlay.innerHTML='';
  document.querySelector('.studio-shell').inert=false;
  if(dialogReturnFocus?.isConnected)dialogReturnFocus.focus({preventScroll:true});
  else document.querySelector('.page-title h2,.greeting h1')?.focus({preventScroll:true});
}
function renderDialog() {
  if(!dialog) return;
  let title='',body='',actions='';
  if(dialog.kind==='cancel') {
    const t=state.trip;if(!t)return closeDialog();
    const stars=['ride','leaving'].includes(t.status)?1:2;
    title='Cancel this ride?';
    body=`<p>Your ride to <strong>${esc(t.destination)}</strong> will end.</p><div class="cancel-consequences"><span>${icon('money')} $0 payout</span><span>${icon('star')} ${stars}-star review</span><span>${icon('trophy')} Your ride streak ends</span></div>`;
    actions=button('Keep ride','close-dialog','primary wide')+button('Confirm cancellation','confirm-cancel','danger wide');
  } else if(dialog.kind==='trip-options') {
    title='Trip options';body=`<div class="stack">${button(`${icon('fuel')} Browse fuel & repair`,'dialog-nearby','secondary wide')}${state.detour?button('End service navigation','dialog-clear-detour','secondary wide'):''}${button(`${icon('close')} Cancel ride`,'cancel-dialog','danger wide',cancellationBlock()?'disabled':'')}${cancellationBlock()?`<p class="helper-text">${cancellationBlock()}</p>`:''}</div>`;actions=button('Back to ride','close-dialog','ghost wide');
  } else if(dialog.kind==='service') {
    const s=SERVICES.find(x=>x.id===dialog.id);title=`${s.name} isn’t available`;
    body=`<p class="service-lock-reason">${icon('lock')}<strong>${esc(s.reason)}</strong></p><p>Your current Albany Primo is eligible for RydeLite and RydeGo. Membership and ride type eligibility are separate.</p>`;
    actions=button('Got it','close-dialog','primary wide');
  } else if(dialog.kind==='notifications') {
    title='Driver updates';
    const p=getProfile();
    body=`<div class="notice">${icon(state.trip?'route':'bell')}<div><strong>${state.trip?'You have an active booking':state.online?'You’re ready for requests':'Your shift is waiting'}</strong><p>${state.trip?'Your booking stays available while you browse the app.':state.online?'Incoming bookings will appear here and in your ride HUD.':'Go online from Home when you’re ready to drive.'}</p></div></div><div class="notice">${icon('crown')}<div><strong>${tierOf(p).name} Partner</strong><p>${p.completed} rides completed. ${hasPickupProtection(p)?'Late Pickup Protection is available.':'Your next ride builds your career.'}</p></div></div>`;
    actions=(state.trip?button('View current ride','dialog-open-trip','primary wide'):'')+button('Got it','close-dialog',state.trip?'secondary wide':'primary wide');
  } else if(dialog.kind==='reset') {
    title='Reset the demo?';body='<p>This clears only this preview’s sample rides and settings in this browser. Main Driver and the fresh Profile 2 return to their starting state.</p>';
    actions=button('Keep my progress','close-dialog','primary wide')+button('Reset preview','confirm-reset','danger wide');
  } else if(dialog.kind==='career-benefit') {
    const p=getProfile();const rules=tierRules(p);const key=dialog.benefit;
    if(key==='pickup') {
      title='Late Pickup Protection';
      body=`<div class="benefit-dialog-art benefit-art--pickup" aria-hidden="true"></div><p class="benefit-dialog-status">${hasPickupProtection(p)?'Available for this driver':'Not yet available'}</p><p>Keep a displayed rating of <strong>4.50 or above</strong>, with at least one passenger review, to receive <strong>30 seconds of pickup grace</strong>.</p><p>This rating benefit is available at every membership. It does not extend the destination timer or remove other late consequences.</p>`;
    } else if(key==='dispatch') {
      const wait=dispatchWait(p);title='Dispatch priority';
      body=`<div class="benefit-dialog-art benefit-art--dispatch" aria-hidden="true"></div><p class="benefit-dialog-status">${dispatchPriority(p)} · ${wait?`+${wait} sec extra wait`:'No extra wait'}</p><p>Your rating sets dispatch priority. Membership reduces the additional wait at <strong>Standard Priority</strong>.</p><dl class="dispatch-rules"><div><dt>Fewer than 3 reviews</dt><dd>No extra wait</dd></div><div><dt>4.80+ · High Priority</dt><dd>No extra wait</dd></div><div><dt>4.20–4.79 · Standard</dt><dd>+${rules.standardWait} sec for ${tierOf(p).name}</dd></div><div><dt>Below 4.20 · Low Priority</dt><dd>+7 sec at every tier</dd></div></dl><p>Rating bands apply after three reviews. Demand determines the base wait; these figures are additional time.</p>`;
    } else if(key==='fares') {
      title='Higher-rate preference';
      body='<p>Platinum and Diamond compare two eligible ride types and favour the higher fare rate.</p><p>Only enabled ride types that your vehicle can offer are included. This preference does not guarantee the highest-paying trip or change an accepted fare.</p>';
    } else {
      title='Booking preferences';
      body=`<p class="benefit-dialog-status">${rules.bookingControls?'Included with '+tierOf(p).name:'Available at Gold · 30 completed rides'}</p><p><strong>Shared bookings:</strong> Gold and above can turn two-pickup shared bookings on or off.</p><p><strong>Trip length:</strong> choose Any, Short or Long as a preference for future requests. This improves the chance of the preferred distance; it does not guarantee it.</p><p>Group-booking controls are available at every membership. Silver and above also reduce shared-offer weighting.</p>`;
    }
    actions=button('Got it','close-dialog','primary wide')+button('Compare memberships','dialog-membership','ghost wide');
  } else {
    title='Try the menu in two minutes';body='<ol class="review-steps"><li>Choose Main Driver and tap <strong>Go online</strong>.</li><li>Use <strong>Preview controls</strong> to send a sample request.</li><li>Accept inside the app, then use the preview controls to arrive, board and reach the destination.</li><li>Confirm passenger exit and payment. Open the same ride in Activity.</li><li>Go offline and switch to Profile 2 to check empty states.</li></ol><p class="helper-text">On desktop, Tab or arrow keys move focus, Enter selects, and Escape goes back.</p>';actions=button('Let’s try it','close-dialog','primary wide');
  }
  overlay.innerHTML=`<div class="dialog-backdrop"><section class="dialog" role="dialog" aria-modal="true" aria-labelledby="dialog-title" aria-describedby="dialog-content"><div class="dialog-header"><h2 id="dialog-title" tabindex="-1">${title}</h2><button class="icon-button close-button" data-action="close-dialog" aria-label="Close dialog">${icon('close')}</button></div><div class="dialog-body" id="dialog-content">${body}</div><div class="dialog-actions">${actions}</div></section></div>`;
  document.querySelector('.studio-shell').inert=true;
  requestAnimationFrame(()=>{
    if(dialog?.kind==='career-benefit') overlay.querySelector('#dialog-title')?.focus({preventScroll:true});
    else (overlay.querySelector('.dialog-actions .primary')||overlay.querySelector('.dialog-body button')||overlay.querySelector('button'))?.focus();
  });
}

function handle(action, el) {
  const data=el?.dataset||{};
  switch(action) {
    case 'start': selectedProfile=visibleProfileSelection(); return go('profiles');
    case 'select-card': selectedProfile=data.id; return render({preserveScroll:true});
    case 'continue-profile': {
      const canSelect=!isSwitchBlocked() && !!state.profiles[selectedProfile] && (selectedProfile!=='developer'||state.settings.developerMode);
      dispatch({type:'SELECT_PROFILE',id:selectedProfile});
      if(canSelect&&state.selectedProfileId===selectedProfile)go('home',{replace:true});else render();return;
    }
    case 'nav': return go(data.page,{replace:true});
    case 'back': return back();
    case 'settings': settingsOrigin=route;return go('settings');
    case 'notifications': return openDialog('notifications');
    case 'dialog-open-trip': closeDialog();return go('trip');
    case 'toggle-online': dispatch({type:'TOGGLE_ONLINE'});return render({preserveScroll:true});
    case 'toggle-service': dispatch({type:'TOGGLE_SERVICE',id:data.id});return render({preserveScroll:true});
    case 'service-reason': return openDialog('service',{id:data.id});
    case 'nearby': return go('nearby');
    case 'set-detour': dispatch({type:'SET_DETOUR',kind:data.kind,name:data.name,distanceKm:Number(data.distance)});return render({preserveScroll:true});
    case 'clear-detour': dispatch({type:'CLEAR_DETOUR'});return render({preserveScroll:true});
    case 'dialog-nearby': closeDialog();return go('nearby');
    case 'dialog-clear-detour': closeDialog();dispatch({type:'CLEAR_DETOUR'});return render();
    case 'send-offer': dispatch({type:'SEND_OFFER'});if(state.trip)go('trip');else render();setDemoOpen(false);return;
    case 'open-trip': return go('trip');
    case 'accept': dispatch({type:'ACCEPT_OFFER'});return go(state.trip?'trip':'home',{replace:true});
    case 'decline': dispatch({type:'DECLINE_OFFER'});return go('home',{replace:true});
    case 'expire-offer': if(state.trip?.status==='offer'){state=transition(state,{type:'TICK'},state.trip.expiresAt+1);save();toast('Request expired. You’re available for another ride.');go('home',{replace:true});}return;
    case 'demo-arrive': dispatch({type:'ARRIVE'});render();setDemoOpen(false);return;
    case 'demo-board': dispatch({type:'BOARD'});render();setDemoOpen(false);return;
    case 'demo-stop': dispatch({type:'STOP_VEHICLE'});render();setDemoOpen(false);return;
    case 'demo-destination': dispatch({type:'DESTINATION'});render();setDemoOpen(false);return;
    case 'demo-complete': {
      const id=state.trip?.id;dispatch({type:'COMPLETE'});recordId=state.receiptId;
      if(id&&recordId===id){receiptOrigin='home';go('receipt');}else render();setDemoOpen(false);return;
    }
    case 'trip-options': return openDialog('trip-options');
    case 'cancel-dialog': if(cancellationBlock()){toast(cancellationBlock());return;}return openDialog('cancel');
    case 'confirm-cancel': closeDialog();dispatch({type:'CANCEL'});return go('home',{replace:true});
    case 'view-receipt': recordId=data.id;receiptOrigin='activity';return go('receipt');
    case 'receipt-done': dispatch({type:'CLEAR_RECEIPT'},{silent:true});return go(receiptOrigin==='home'?'home':'activity',{replace:true});
    case 'performance': return go('performance');
    case 'back-receipt': return go('receipt',{replace:true});
    case 'activity-tab': activityTab=data.tab;return render({preserveScroll:true});
    case 'membership': return go('membership');
    case 'achievements': return go('achievements');
    case 'toggle-setting': dispatch({type:'SET_SETTING',key:data.key,value:!state.settings[data.key]},{silent:true});return render({preserveScroll:true});
    case 'toggle-rule': dispatch({type:'SET_RULE',key:data.key,value:!getProfile().rules[data.key]});return render({preserveScroll:true});
    case 'switch-profile': if(isSwitchBlocked()){toast('Finish your ride or stop, then go offline before switching drivers.');return;}selectedProfile=visibleProfileSelection();return go('profiles');
    case 'help': return go('help');
    case 'career-benefit': return openDialog('career-benefit',{benefit:data.benefit});
    case 'dialog-membership': closeDialog();return go('membership');
    case 'help-review': return openDialog('review');
    case 'close-dialog': return closeDialog();
    case 'toggle-demo': return setDemoOpen(!demoOpen);
    case 'replay-loading': if(isSwitchBlocked()){toast('Go offline and finish your ride or service stop before replaying launch.');return;}return go('splash');
    case 'reopen': return go(state.trip?'trip':closedRoute==='trip'?'home':closedRoute,{replace:true});
    case 'reset-dialog': return openDialog('reset');
    case 'confirm-reset': closeDialog();state=initialState();selectedProfile='main';activityTab='rides';recordId=null;screenHistory=[];save();go('splash',{replace:true});toast('Preview reset. Your game is unchanged.');return;
  }
}
document.addEventListener('click',e=>{
  const el=e.target.closest('[data-action]');
  if(el&&!el.disabled)handle(el.dataset.action,el);
  else if(e.target.classList.contains('dialog-backdrop'))closeDialog();
});
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'){e.preventDefault();back();return;}
  const scope=dialog?overlay:demoOpen&&matchMedia('(max-width: 760px)').matches?demoPanel:app;
  const focusables=Array.from(scope.querySelectorAll('button:not(:disabled),summary,a[href],input:not(:disabled),select:not(:disabled)')).filter(el=>el.getClientRects().length&&!el.closest('[inert]'));
  if(!focusables.length)return;
  if(e.key==='Tab'&&dialog){
    const first=focusables[0],last=focusables[focusables.length-1];
    if(e.shiftKey&&(document.activeElement===first||document.activeElement===overlay.querySelector('#dialog-title'))){e.preventDefault();last.focus();}
    else if(!e.shiftKey&&document.activeElement===last){e.preventDefault();first.focus();}
  }
  if(['ArrowDown','ArrowUp','ArrowLeft','ArrowRight'].includes(e.key)&&scope.contains(document.activeElement)&&document.activeElement.tagName!=='INPUT'){
    const index=focusables.indexOf(document.activeElement);if(index<0)return;
    e.preventDefault();const direction=['ArrowUp','ArrowLeft'].includes(e.key)?-1:1;
    focusables[(index+direction+focusables.length)%focusables.length].focus();
  }
});
document.addEventListener('visibilitychange',()=>{
  if(document.hidden)hiddenAt=Date.now();
  else if(hiddenAt){
    if(state.trip?.status==='offer'){state={...state,trip:{...state.trip,expiresAt:state.trip.expiresAt+(Date.now()-hiddenAt)}};save();}
    hiddenAt=null;
  }
});
setInterval(()=>{
  if(document.hidden||state.trip?.status!=='offer')return;
  const id=state.trip.id;
  state=transition(state,{type:'TICK'},Date.now());
  if(!state.trip||state.trip.id!==id){
    save();if(dialog)closeDialog();
    if(route==='trip')route='home';
    render();toast('Request expired. You’re still available for another ride.');return;
  }
  const remaining=secondsLeft();
  document.querySelectorAll('[data-offer-countdown]').forEach(el=>el.textContent=`${remaining}s`);
  document.querySelectorAll('[data-offer-progress]').forEach(el=>el.style.width=`${remaining/30*100}%`);
},250);
window.addEventListener('pageshow',()=>{if(hiddenAt&&!document.hidden)document.dispatchEvent(new Event('visibilitychange'));});
render();

// The launch indicator reflects actual graphic loading, then becomes a ready state.
Promise.allSettled(graphicAssets.map(name => new Promise(resolve => {
  const image = new Image();
  const finish = () => {
    graphicsLoaded += 1;
    if (route === 'splash') render({preserveScroll:true});
    resolve();
  };
  image.onload = finish;
  image.onerror = finish;
  image.src = `./assets/${name}`;
}))).then(() => {
  graphicsReady = true;
  if (route === 'splash') render({preserveScroll:true});
});
