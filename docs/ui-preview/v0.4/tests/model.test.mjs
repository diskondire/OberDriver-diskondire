import test from 'node:test';
import assert from 'node:assert/strict';
import {
  SERVICES, PROFILE_ORDER, initialState, currentProfile,
  membership, transition, totals, formatMoney,
} from '../dist/model.mjs';

const NOW = Date.parse('2026-12-21T13:42:00Z');
const act = (state, type, details = {}, now = NOW) => transition(state, { type, ...details }, now);

function ready(id = 'main') {
  let state = act(initialState(NOW), 'SELECT_PROFILE', { id });
  return act(state, 'TOGGLE_ONLINE');
}

function atStage(stage = 'offer') {
  let state = act(ready(), 'SEND_OFFER');
  if (stage === 'offer') return state;
  state = act(state, 'ACCEPT_OFFER', {}, NOW + 1000);
  if (stage === 'pickup') return state;
  state = act(state, 'ARRIVE');
  if (stage === 'boarding') return state;
  state = act(state, 'BOARD');
  if (stage === 'ride') return state;
  return act(state, 'DESTINATION');
}

function deepFreeze(value) {
  if (!value || typeof value !== 'object' || Object.isFrozen(value)) return value;
  Object.freeze(value);
  for (const item of Object.values(value)) deepFreeze(item);
  return value;
}

test('initial profiles have distinct earnings, history and membership with correct sample sums', () => {
  const state = initialState(NOW);
  assert.equal(currentProfile(state), null);
  assert.deepEqual(PROFILE_ORDER, ['main', 'second', 'developer']);
  assert.equal(membership(state.profiles.main.completed).name, 'Gold');
  assert.equal(totals(state.profiles.main).earnings, 163);
  assert.equal(totals(state.profiles.main).rides, 3);
  assert.equal(state.profiles.main.lifetimeEarnings, 2368);
  assert.equal(state.profiles.main.bestStreak, 5);
  assert.equal(membership(state.profiles.second.completed).name, 'Bronze');
  assert.equal(totals(state.profiles.second).earnings, 0);
  assert.equal(state.profiles.second.reviews, 0);
  assert.equal(state.profiles.second.bestStreak, 0);
  assert.notEqual(state.profiles.main.rules, state.profiles.second.rules);
});

test('membership uses completed-trip thresholds and bounded fractional progress', () => {
  for (const [count, name] of [[0, 'Bronze'], [10, 'Silver'], [30, 'Gold'], [75, 'Platinum'], [150, 'Diamond']]) {
    assert.equal(membership(count).name, name);
  }
  assert.equal(membership(42).progress, 12 / 45);
  assert.equal(membership(-1).progress, 0);
  assert.equal(membership(200).progress, 1);
  assert.equal(membership(200).nextAt, null);
});

test('one trip stays consistent through passenger exit and produces one paid receipt', () => {
  let state = atStage('offer');
  const offer = state.trip;
  assert.equal(offer.estimate, 43);
  assert.equal(offer.baseFare, 43);
  assert.equal(offer.passengers, 2);
  state = act(state, 'ACCEPT_OFFER', {}, NOW + 1000);
  state = act(state, 'ARRIVE');
  state = act(state, 'BOARD');
  const premature = act(state, 'COMPLETE');
  assert.equal(premature.trip.status, 'ride');
  assert.equal(currentProfile(premature).completed, 42);
  state = act(state, 'DESTINATION');
  assert.equal(state.trip.status, 'leaving');
  assert.equal(currentProfile(state).lifetimeEarnings, 2368);
  state = act(state, 'COMPLETE', {}, NOW + 900_000);
  assert.equal(state.online, true);
  assert.equal(state.trip, null);
  const driver = currentProfile(state);
  const receipt = driver.trips.find(record => record.id === state.receiptId);
  for (const key of ['id', 'pickup', 'destination', 'serviceId', 'passengers', 'distanceKm', 'baseFare']) {
    assert.equal(receipt[key], offer[key], key);
  }
  assert.equal(receipt.paid, 49);
  assert.equal(receipt.paid, receipt.baseFare + receipt.tip - receipt.latePenalty - receipt.damagePenalty);
  assert.equal(driver.lifetimeEarnings, 2417);
  assert.equal(driver.completed, 43);
  assert.equal(driver.streak, 6);
  assert.equal(driver.bestStreak, 6);
  assert.equal(totals(driver).earnings, 212);
  const duplicate = act(state, 'COMPLETE');
  assert.equal(currentProfile(duplicate).trips.length, 4);
  assert.equal(currentProfile(duplicate).lifetimeEarnings, 2417);
});

test('expired offers cannot be accepted and create no history or rating penalty', () => {
  const state = atStage('offer');
  const expired = act(state, 'TICK', {}, NOW + 30_000);
  assert.equal(expired.trip, null);
  assert.equal(expired.online, true);
  assert.equal(currentProfile(expired).trips.length, 3);
  const race = act(state, 'ACCEPT_OFFER', {}, NOW + 30_000);
  assert.equal(race.trip, null);
  assert.equal(currentProfile(race).rating, 4.92);
  const accepted = act(state, 'ACCEPT_OFFER', {}, NOW + 29_999);
  assert.equal(act(accepted, 'TICK', {}, NOW + 60_000).trip.status, 'pickup');
});

test('declining is penalty-free while cancellation records the correct review and no payout', () => {
  const declined = act(atStage('offer'), 'DECLINE_OFFER');
  assert.equal(declined.trip, null);
  assert.equal(currentProfile(declined).reviews, 42);
  assert.equal(currentProfile(declined).streak, 5);
  for (const [stage, stars] of [['pickup', 2], ['ride', 1]]) {
    let beforeCancellation = atStage(stage);
    if (stage === 'ride') beforeCancellation = act(beforeCancellation, 'STOP_VEHICLE');
    const state = act(beforeCancellation, 'CANCEL');
    const driver = currentProfile(state);
    assert.equal(state.trip, null);
    assert.equal(state.online, true);
    assert.equal(driver.trips[0].status, 'cancelled');
    assert.equal(driver.trips[0].paid, 0);
    assert.equal(driver.trips[0].stars, stars);
    assert.equal(driver.streak, 0);
    assert.equal(driver.bestStreak, 5);
    assert.equal(driver.reviews, 43);
    assert.equal(driver.completed, 42);
    assert.equal(driver.lifetimeEarnings, 2368);
    assert.equal(totals(driver).earnings, 163);
    assert.equal(totals(driver).cancelled, 1);
    assert.equal(act(state, 'CANCEL').profiles.main.trips.length, 4);
  }
});

test('cancellation waits for boarding and safe stopping, and cannot undo a finished trip', () => {
  for (const stage of ['boarding', 'ride', 'leaving']) {
    const before = atStage(stage);
    const after = act(before, 'CANCEL');
    assert.equal(after.trip.status, stage);
    assert.deepEqual(currentProfile(after), currentProfile(before));
    assert.equal(after.receiptId, null);
  }
  assert.match(act(atStage('boarding'), 'CANCEL').lastMessage, /boarding/);
  assert.match(act(atStage('ride'), 'CANCEL').lastMessage, /Stop safely/);
  assert.match(act(atStage('leaving'), 'CANCEL').lastMessage, /already ended/);
  assert.equal(atStage('offer').trip.vehicleStopped, false);
  assert.equal(atStage('boarding').trip.vehicleStopped, true);
  assert.equal(atStage('ride').trip.vehicleStopped, false);
  const stopped = act(atStage('ride'), 'STOP_VEHICLE');
  assert.equal(stopped.trip.vehicleStopped, true);
  assert.equal(act(stopped, 'CANCEL').trip, null);
  for (const stage of ['offer', 'pickup', 'boarding', 'leaving']) {
    const before = atStage(stage);
    assert.deepEqual(act(before, 'STOP_VEHICLE').trip, before.trip);
  }
});

test('profile switching is blocked online, during every booking stage, and during a detour', () => {
  assert.equal(act(ready(), 'SELECT_PROFILE', { id: 'second' }).selectedProfileId, 'main');
  for (const stage of ['offer', 'pickup', 'boarding', 'ride', 'leaving']) {
    assert.equal(act(atStage(stage), 'SELECT_PROFILE', { id: 'second' }).selectedProfileId, 'main');
  }
  let state = act(initialState(NOW), 'SELECT_PROFILE', { id: 'main' });
  state = act(state, 'SET_DETOUR', { kind: 'fuel', name: 'Nearby fuel station', distanceKm: 0.8 });
  assert.equal(act(state, 'SELECT_PROFILE', { id: 'second' }).selectedProfileId, 'main');
  state = act(state, 'CLEAR_DETOUR');
  state = act(state, 'SELECT_PROFILE', { id: 'second' });
  assert.equal(state.selectedProfileId, 'second');
  assert.equal(totals(currentProfile(state)).earnings, 0);
  assert.equal(state.profiles.main.lifetimeEarnings, 2368);
});

test('developer profile requires its global setting', () => {
  let state = initialState(NOW);
  assert.equal(act(state, 'SELECT_PROFILE', { id: 'developer' }).selectedProfileId, null);
  state = act(state, 'SET_SETTING', { key: 'developerMode', value: true });
  assert.equal(act(state, 'SELECT_PROFILE', { id: 'developer' }).selectedProfileId, 'developer');
});

test('unavailable services cannot be enabled and the last online service cannot be disabled', () => {
  let state = ready();
  assert.deepEqual(act(state, 'TOGGLE_SERVICE', { id: 'premium' }).profiles.main.enabledServices, ['economy']);
  assert.match(act(state, 'TOGGLE_SERVICE', { id: 'premium' }).lastMessage, /RydePlus vehicle/);
  state = act(state, 'TOGGLE_SERVICE', { id: 'economy' });
  assert.deepEqual(state.profiles.main.enabledServices, ['economy']);
  state = act(state, 'TOGGLE_ONLINE');
  state = act(state, 'TOGGLE_SERVICE', { id: 'economy' });
  assert.deepEqual(state.profiles.main.enabledServices, []);
  assert.equal(act(state, 'TOGGLE_ONLINE').online, false);
  state = act(state, 'TOGGLE_SERVICE', { id: 'saver' });
  state = act(state, 'TOGGLE_ONLINE');
  state = act(state, 'SEND_OFFER');
  assert.equal(state.trip.serviceId, 'saver');
  assert.equal(state.trip.estimate, 33);
  assert.equal(SERVICES.filter(service => service.eligible).length, 2);
});

test('pending offers lock service choices without changing the quoted booking', () => {
  const before = atStage('offer');
  for (const id of ['saver', 'economy']) {
    const after = act(before, 'TOGGLE_SERVICE', { id });
    assert.deepEqual(after.profiles.main.enabledServices, ['economy']);
    assert.deepEqual(after.trip, before.trip);
    assert.match(after.lastMessage, /pending request/);
  }
  const accepted = act(before, 'ACCEPT_OFFER');
  const changed = act(accepted, 'TOGGLE_SERVICE', { id: 'saver' });
  assert.ok(changed.profiles.main.enabledServices.includes('saver'));
  assert.deepEqual(changed.trip, accepted.trip);
});

test('driving rules lock after acceptance while display settings stay live', () => {
  for (const stage of ['pickup', 'boarding', 'ride', 'leaving']) {
    const state = atStage(stage);
    assert.equal(act(state, 'SET_RULE', { key: 'speeding', value: false }).profiles.main.rules.speeding, true);
    assert.equal(act(state, 'SET_SETTING', { key: 'largeText', value: true }).settings.largeText, true);
  }
  const state = atStage('offer');
  assert.equal(act(state, 'SET_RULE', { key: 'speeding', value: false }).profiles.main.rules.speeding, false);
  assert.equal(act(state, 'SET_RULE', { key: 'sensitivity', value: 'Strict' }).profiles.main.rules.sensitivity, 'Strict');
  assert.equal(act(state, 'SET_RULE', { key: 'sensitivity', value: 'unsupported' }).profiles.main.rules.sensitivity, 'Relaxed');
});

test('reducers never mutate input, including deeply frozen trip state', () => {
  const state = deepFreeze(atStage('leaving'));
  const original = JSON.stringify(state);
  const completed = act(state, 'COMPLETE');
  assert.equal(JSON.stringify(state), original);
  assert.equal(state.trip.status, 'leaving');
  assert.equal(state.profiles.main.trips.length, 3);
  assert.equal(completed.profiles.main.trips.length, 4);
  const profileState = deepFreeze(act(initialState(NOW), 'SELECT_PROFILE', { id: 'main' }));
  assert.doesNotThrow(() => act(profileState, 'SET_RULE', { key: 'speeding', value: false }));
  assert.doesNotThrow(() => act(profileState, 'TOGGLE_SERVICE', { id: 'saver' }));
  assert.doesNotThrow(() => act(profileState, 'SET_SETTING', { key: 'reducedMotion', value: true }));
});

test('a pre-existing detour survives an offer and acceptance and can be cleared during the trip', () => {
  let state = act(ready(), 'SET_DETOUR', { kind: 'repair', name: 'Nearby repair shop', distanceKm: 1.1 });
  const selectedStop = { ...state.detour };
  state = act(state, 'SEND_OFFER');
  assert.deepEqual(state.detour, selectedStop);
  state = act(state, 'ACCEPT_OFFER');
  assert.deepEqual(state.detour, selectedStop);
  const cleared = act(state, 'CLEAR_DETOUR');
  assert.equal(cleared.detour, null);
  assert.deepEqual(cleared.trip, state.trip);
});

test('new fuel and repair stops are blocked for pending and active bookings', () => {
  for (const stage of ['offer', 'pickup', 'boarding', 'ride', 'leaving']) {
    const before = atStage(stage);
    const after = act(before, 'SET_DETOUR', { kind: 'fuel', name: 'New fuel stop', distanceKm: 0.8 });
    assert.equal(after.detour, null);
    assert.deepEqual(after.trip, before.trip);
    assert.match(after.lastMessage, /Finish the current booking/);
  }
});

test('best streak remains earned after cancellation and is not lowered by a new short streak', () => {
  let state = act(atStage('pickup'), 'CANCEL');
  assert.equal(currentProfile(state).streak, 0);
  assert.equal(currentProfile(state).bestStreak, 5);
  state = act(state, 'SEND_OFFER');
  state = act(state, 'ACCEPT_OFFER');
  state = act(state, 'ARRIVE');
  state = act(state, 'BOARD');
  state = act(state, 'DESTINATION');
  state = act(state, 'COMPLETE');
  assert.equal(currentProfile(state).streak, 1);
  assert.equal(currentProfile(state).bestStreak, 5);
});

test('reset creates fresh state and money formatting retains cents when needed', () => {
  const state = act(atStage('leaving'), 'COMPLETE');
  const reset = act(state, 'RESET');
  assert.equal(reset.selectedProfileId, null);
  assert.equal(reset.profiles.main.completed, 42);
  assert.equal(reset.profiles.main.trips.length, 3);
  assert.equal(formatMoney(43), '$43');
  assert.equal(formatMoney(43.5), '$43.50');
});
