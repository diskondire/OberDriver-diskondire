/**
 * RydeME Partner v0.4 menu prototype state.
 * All records and driving events in this module are illustrative preview data.
 * Runtime events can later be adapted to this state without moving trip logic
 * into individual phone pages.
 */

export const PROFILE_ORDER = Object.freeze(['main', 'second', 'developer']);

export const SERVICES = Object.freeze([
  { id: 'moto', name: 'RydeBike', multiplier: 0.6, eligible: false,
    reason: 'Requires a motorcycle.', description: 'Solo motorcycle rides' },
  { id: 'saver', name: 'RydeLite', multiplier: 0.75, eligible: true,
    reason: '', description: 'Affordable everyday rides' },
  { id: 'economy', name: 'RydeGo', multiplier: 1, eligible: true,
    reason: '', description: 'Comfortable everyday rides' },
  { id: 'economy_xl', name: 'RydeXL', multiplier: 1.4, eligible: false,
    reason: 'Requires an eligible RydeXL vehicle.', description: 'More room for your group' },
  { id: 'premium', name: 'RydePlus', multiplier: 2, eligible: false,
    reason: 'Requires an eligible RydePlus vehicle.', description: 'Extra comfort, higher fares' },
  { id: 'premium_xl', name: 'RydePlus XL', multiplier: 2.5, eligible: false,
    reason: 'Requires an eligible RydePlus XL vehicle.', description: 'Premium rides for groups' },
  { id: 'executive', name: 'RydeBlack', multiplier: 3, eligible: false,
    reason: 'Requires an eligible RydeBlack vehicle.', description: 'Executive travel' },
].map(Object.freeze));

/** Keep saved service IDs and historical fares stable across the visual rebrand. */
export function serviceLabel(record) {
  const id = record?.serviceId === 'comfort' ? 'economy' : record?.serviceId;
  return SERVICES.find(service => service.id === id)?.name || record?.serviceName || 'Ride';
}

// Native membership rules at the reviewed v0.3.4.11 R3 baseline.
export const TIERS = Object.freeze([
  { name: 'Bronze', at: 0, standardWait: 3, fewerShared: false, bookingControls: false, higherRate: false },
  { name: 'Silver', at: 10, standardWait: 2, fewerShared: true, bookingControls: false, higherRate: false },
  { name: 'Gold', at: 30, standardWait: 1, fewerShared: true, bookingControls: true, higherRate: false },
  { name: 'Platinum', at: 75, standardWait: 0, fewerShared: true, bookingControls: true, higherRate: true },
  { name: 'Diamond', at: 150, standardWait: 0, fewerShared: true, bookingControls: true, higherRate: true },
].map(Object.freeze));

const DEFAULT_RULES = Object.freeze({
  speeding: true,
  cornering: true,
  damagePenalties: true,
  comfortRecovery: true,
  impactDetails: true,
  journeyPerformance: false,
  sensitivity: 'Relaxed',
});

const DEFAULT_SETTINGS = Object.freeze({
  largeText: false,
  reducedMotion: false,
  comfortMeter: true,
  bookingCard: true,
  corporateHumour: true,
  developerMode: false,
});

const ACTIVE_STAGES = new Set(['pickup', 'boarding', 'ride', 'leaving']);
const SENSITIVITIES = new Set(['Relaxed', 'Balanced', 'Strict']);
const PREVIEW_DATE = '2026-12-21';

const roundMoney = value => Math.round((value + Number.EPSILON) * 100) / 100;
const owns = (object, key) => Object.prototype.hasOwnProperty.call(object, key);

function profile(id, name) {
  return {
    id, name, completed: 0, lifetimeEarnings: 0, rating: 0,
    reviews: 0, streak: 0, bestStreak: 0, enabledServices: ['economy'],
    rules: { ...DEFAULT_RULES }, trips: [],
  };
}

function exampleRecord(values, now) {
  const completedAt = now - values.minutesAgo * 60_000;
  return {
    id: values.id,
    status: 'completed',
    serviceId: 'economy',
    serviceName: 'RydeGo',
    passengers: values.passengers,
    pickup: values.pickup,
    destination: values.destination,
    pickupKm: 1.2,
    distanceKm: values.distanceKm,
    durationMin: values.durationMin,
    estimate: values.baseFare,
    baseFare: values.baseFare,
    tip: values.tip,
    latePenalty: 0,
    damagePenalty: 0,
    comfort: 100,
    expiresAt: null,
    createdAt: completedAt - values.durationMin * 60_000 - 240_000,
    acceptedAt: completedAt - values.durationMin * 60_000 - 210_000,
    completedAt,
    date: PREVIEW_DATE,
    time: values.time,
    paid: values.baseFare + values.tip,
    stars: 5,
  };
}

export function initialState(now = Date.now()) {
  const main = profile('main', 'Main Driver');
  Object.assign(main, {
    completed: 42,
    lifetimeEarnings: 2368,
    rating: 4.92,
    reviews: 42,
    streak: 5,
    bestStreak: 5,
    trips: [
      exampleRecord({ id: 'sample-003', pickup: 'Downtown', destination: 'Vice Beach',
        passengers: 2, distanceKm: 6.5, durationMin: 17, baseFare: 57, tip: 6,
        minutesAgo: 28, time: '20:14' }, now),
      exampleRecord({ id: 'sample-002', pickup: 'Little Haiti', destination: 'Downtown',
        passengers: 1, distanceKm: 5.9, durationMin: 15, baseFare: 52, tip: 6,
        minutesAgo: 74, time: '19:28' }, now),
      exampleRecord({ id: 'sample-001', pickup: 'Vice Beach Hotel', destination: 'Little Haiti',
        passengers: 1, distanceKm: 4.1, durationMin: 11, baseFare: 38, tip: 4,
        minutesAgo: 128, time: '18:34' }, now),
    ],
  });
  return {
    version: 1,
    selectedProfileId: null,
    profiles: {
      main,
      second: profile('second', 'Profile 2'),
      developer: profile('developer', 'Developer'),
    },
    online: false,
    trip: null,
    receiptId: null,
    detour: null,
    settings: { ...DEFAULT_SETTINGS },
    lastMessage: null,
  };
}

export function currentProfile(state) {
  return state?.selectedProfileId && owns(state.profiles, state.selectedProfileId)
    ? state.profiles[state.selectedProfileId]
    : null;
}

/** Progress is a fraction from 0 to 1, and is 1 at the final membership tier. */
export function membership(completed) {
  const count = Number.isFinite(completed) ? Math.max(0, completed) : 0;
  let index = 0;
  for (let i = 1; i < TIERS.length; i += 1) {
    if (count >= TIERS[i].at) index = i;
  }
  const current = TIERS[index];
  const next = TIERS[index + 1];
  return {
    name: current.name,
    nextName: next?.name ?? null,
    nextAt: next?.at ?? null,
    currentAt: current.at,
    progress: next ? Math.min(1, (count - current.at) / (next.at - current.at)) : 1,
  };
}

/** Totals cover the records shown in Activity, not a driver's lifetime ledger. */
export function totals(driver) {
  const result = {
    earnings: 0, rides: 0, tips: 0, baseFare: 0, deductions: 0,
    cancelled: 0, minutes: 0, distanceKm: 0, average: 0,
  };
  for (const record of driver?.trips ?? []) {
    if (record.status === 'cancelled') {
      result.cancelled += 1;
      continue;
    }
    if (record.status !== 'completed') continue;
    result.rides += 1;
    result.earnings += record.paid ?? 0;
    result.tips += record.tip ?? 0;
    result.baseFare += record.baseFare ?? 0;
    result.deductions += (record.latePenalty ?? 0) + (record.damagePenalty ?? 0);
    result.minutes += record.durationMin ?? 0;
    result.distanceKm += record.distanceKm ?? 0;
  }
  for (const key of ['earnings', 'tips', 'baseFare', 'deductions', 'distanceKm']) {
    result[key] = roundMoney(result[key]);
  }
  result.average = result.rides ? roundMoney(result.earnings / result.rides) : 0;
  return result;
}

export function formatMoney(value) {
  const amount = Number.isFinite(Number(value)) ? roundMoney(Number(value)) : 0;
  return new Intl.NumberFormat('en-US', {
    style: 'currency', currency: 'USD',
    minimumFractionDigits: Number.isInteger(amount) ? 0 : 2,
    maximumFractionDigits: 2,
  }).format(amount);
}

function message(state, text) {
  return { ...state, lastMessage: text };
}

function withProfile(state, driver, changes = {}) {
  return {
    ...state,
    profiles: { ...state.profiles, [driver.id]: driver },
    lastMessage: null,
    ...changes,
  };
}

function eligibleEnabled(driver) {
  return SERVICES.filter(service => service.eligible && driver.enabledServices.includes(service.id));
}

function review(driver, stars) {
  const reviews = driver.reviews + 1;
  return {
    reviews,
    rating: (driver.rating * driver.reviews + stars) / reviews,
  };
}

function endedRecord(trip, status, now) {
  const stars = status === 'completed' ? 5 : (trip.status === 'ride' || trip.status === 'leaving' ? 1 : 2);
  return {
    ...trip,
    status,
    expiresAt: null,
    completedAt: now,
    date: PREVIEW_DATE,
    time: '21:42',
    paid: status === 'completed'
      ? roundMoney(Math.max(0, trip.baseFare + trip.tip - trip.latePenalty - trip.damagePenalty))
      : 0,
    stars,
  };
}

/**
 * Pure reducer: never mutates state, records, profiles or settings supplied by
 * the caller. TICK only affects pending offers; timers are driven by the host.
 */
export function transition(state, event, now = Date.now()) {
  if (!event || typeof event.type !== 'string') return message(state, 'That action is unavailable.');
  if (event.type === 'RESET') return initialState(now);

  const driver = currentProfile(state);
  const trip = state.trip;

  switch (event.type) {
    case 'SELECT_PROFILE': {
      if (!PROFILE_ORDER.includes(event.id)) return message(state, 'Choose an available driver profile.');
      if (state.online || trip || state.detour) {
        return message(state, 'Finish the current trip or detour and go offline before switching drivers.');
      }
      if (event.id === 'developer' && !state.settings.developerMode) {
        return message(state, 'Enable Developer Mode in Settings to use this profile.');
      }
      return {
        ...state, selectedProfileId: event.id, receiptId: null,
        lastMessage: `${state.profiles[event.id].name} selected.`,
      };
    }
    case 'SET_SETTING': {
      if (!owns(DEFAULT_SETTINGS, event.key) || typeof event.value !== 'boolean') {
        return message(state, 'Choose a valid display or app setting.');
      }
      return { ...state, settings: { ...state.settings, [event.key]: event.value }, lastMessage: null };
    }
    case 'SET_RULE': {
      if (!driver) return message(state, 'Select a driver before changing driving preferences.');
      if (trip && ACTIVE_STAGES.has(trip.status)) {
        return message(state, 'Driving rules are locked until this trip ends. Display settings remain available.');
      }
      const valid = owns(DEFAULT_RULES, event.key)
        && (event.key === 'sensitivity' ? SENSITIVITIES.has(event.value) : typeof event.value === 'boolean');
      if (!valid) return message(state, 'Choose a valid driving preference.');
      return withProfile(state, { ...driver, rules: { ...driver.rules, [event.key]: event.value } });
    }
    case 'TOGGLE_ONLINE': {
      if (!driver) return message(state, 'Choose a driver to go online.');
      if (trip) return message(state, 'Respond to or finish the current booking before going offline.');
      if (!state.online && eligibleEnabled(driver).length === 0) {
        return message(state, 'Enable at least one ride type available for your vehicle before going online.');
      }
      return { ...state, online: !state.online, lastMessage: state.online ? 'You are offline.' : 'You are online and ready for requests.' };
    }
    case 'TOGGLE_SERVICE': {
      if (!driver) return message(state, 'Select a driver before choosing ride types.');
      if (trip?.status === 'offer') return message(state, 'Respond to the pending request before changing ride types.');
      const service = SERVICES.find(item => item.id === event.id);
      if (!service) return message(state, 'That ride type is unavailable.');
      if (!service.eligible) return message(state, service.reason);
      const enabled = driver.enabledServices.includes(service.id);
      if (enabled && state.online && eligibleEnabled(driver).length <= 1) {
        return message(state, 'Keep at least one available ride type enabled while online. Go offline to disable all ride types.');
      }
      const enabledServices = enabled
        ? driver.enabledServices.filter(id => id !== service.id)
        : [...driver.enabledServices, service.id];
      return withProfile(state, { ...driver, enabledServices }, {
        lastMessage: trip ? 'Ride type choices apply to your next booking.' : null,
      });
    }
    case 'SEND_OFFER': {
      if (!driver || !state.online) return message(state, 'Go online before sending a preview request.');
      if (trip) return message(state, 'Finish or respond to the current booking first.');
      const service = eligibleEnabled(driver)[0];
      if (!service) return message(state, 'Enable an available ride type to receive a request.');
      const distanceKm = 4.8;
      const baseFare = Math.max(8, Math.round((5 + distanceKm * 8) * service.multiplier));
      return {
        ...state,
        receiptId: null,
        trip: {
          id: `preview-${driver.id}-${now}-${driver.trips.length}`,
          status: 'offer', serviceId: service.id, serviceName: service.name,
          passengers: 2, pickup: 'Vice Beach Hotel', destination: 'Little Haiti',
          pickupKm: 1.2, distanceKm, durationMin: 12,
          estimate: baseFare, baseFare, tip: 6, latePenalty: 0, damagePenalty: 0,
          comfort: 100, vehicleStopped: false,
          expiresAt: now + 30_000, acceptedAt: null, createdAt: now,
        },
        lastMessage: 'New ride request.',
      };
    }
    case 'TICK': {
      if (trip?.status === 'offer' && now >= trip.expiresAt) {
        return { ...state, trip: null, lastMessage: 'Offer expired. You are still online for new requests.' };
      }
      return { ...state };
    }
    case 'ACCEPT_OFFER': {
      if (trip?.status !== 'offer') return message(state, 'There is no pending offer to accept.');
      if (now >= trip.expiresAt) {
        return { ...state, trip: null, lastMessage: 'That offer has expired. You are still online.' };
      }
      return { ...state, trip: { ...trip, status: 'pickup', acceptedAt: now }, lastMessage: 'Booking accepted. Head to pickup.' };
    }
    case 'DECLINE_OFFER': {
      if (trip?.status !== 'offer') return message(state, 'There is no pending offer to decline.');
      return { ...state, trip: null, lastMessage: 'Request declined. Waiting for the next request.' };
    }
    case 'ARRIVE': {
      if (trip?.status !== 'pickup') return message(state, 'Arrive is available while heading to pickup.');
      return { ...state, trip: { ...trip, status: 'boarding', vehicleStopped: true }, lastMessage: 'At pickup. Waiting for passengers to board.' };
    }
    case 'BOARD': {
      if (trip?.status !== 'boarding') return message(state, 'Passengers can board after you arrive at pickup.');
      return { ...state, trip: { ...trip, status: 'ride', vehicleStopped: false }, lastMessage: 'Passengers onboard. Head to the destination.' };
    }
    case 'STOP_VEHICLE': {
      if (trip?.status !== 'ride') return message(state, 'Stopping the vehicle is available during an active ride.');
      return { ...state, trip: { ...trip, vehicleStopped: true }, lastMessage: 'Vehicle stopped safely. You can now cancel this ride.' };
    }
    case 'DESTINATION': {
      if (trip?.status !== 'ride') return message(state, 'Reach the destination during an active ride.');
      return { ...state, trip: { ...trip, status: 'leaving' }, detour: null,
        lastMessage: 'At destination. Waiting for passengers to exit before payout.' };
    }
    case 'COMPLETE': {
      if (!driver || trip?.status !== 'leaving') {
        return message(state, 'Payment is confirmed after reaching the destination and passengers exit.');
      }
      if (driver.trips.some(record => record.id === trip.id)) return message(state, 'This trip has already been recorded.');
      const record = endedRecord(trip, 'completed', now);
      return withProfile(state, {
        ...driver,
        completed: driver.completed + 1,
        lifetimeEarnings: roundMoney(driver.lifetimeEarnings + record.paid),
        streak: driver.streak + 1,
        bestStreak: Math.max(driver.bestStreak ?? driver.streak, driver.streak + 1),
        ...review(driver, record.stars),
        trips: [record, ...driver.trips],
      }, {
        trip: null, detour: null, receiptId: record.id,
        lastMessage: `Ride complete. ${formatMoney(record.paid)} earned.`,
      });
    }
    case 'CANCEL': {
      if (!driver || !trip || !ACTIVE_STAGES.has(trip.status)) {
        return message(state, trip?.status === 'offer' ? 'Decline an offer to dismiss it without a cancellation.' : 'There is no active ride to cancel.');
      }
      if (trip.status === 'boarding') return message(state, 'Wait for boarding to finish before cancelling.');
      if (trip.status === 'leaving') return message(state, 'The trip has already ended. Wait for passenger exit and payment.');
      if (trip.status === 'ride' && trip.vehicleStopped !== true) return message(state, 'Stop safely before cancelling this ride.');
      if (driver.trips.some(record => record.id === trip.id)) return message(state, 'This trip has already been recorded.');
      const record = endedRecord(trip, 'cancelled', now);
      return withProfile(state, {
        ...driver, streak: 0, ...review(driver, record.stars), trips: [record, ...driver.trips],
      }, {
        trip: null, detour: null, receiptId: null,
        lastMessage: `Ride cancelled. No payout; ${record.stars}-star review; streak ended.`,
      });
    }
    case 'SET_DETOUR': {
      if (!driver) return message(state, 'Select a driver before setting a destination.');
      if (trip) return message(state, 'Finish the current booking before selecting a new fuel or repair stop.');
      if (!['fuel', 'repair'].includes(event.kind) || typeof event.name !== 'string'
        || !event.name.trim() || !Number.isFinite(event.distanceKm) || event.distanceKm < 0) {
        return message(state, 'Choose an available fuel or repair destination.');
      }
      return {
        ...state, detour: { kind: event.kind, name: event.name.trim(), distanceKm: event.distanceKm },
        lastMessage: `Navigation set to ${event.name.trim()}.`,
      };
    }
    case 'CLEAR_DETOUR': {
      return { ...state, detour: null, lastMessage: trip ? 'Trip navigation restored.' : 'Detour ended.' };
    }
    case 'CLEAR_RECEIPT': return { ...state, receiptId: null, lastMessage: null };
    default: return message(state, 'That action is unavailable.');
  }
}
