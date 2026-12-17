import test from 'node:test';
import assert from 'node:assert/strict';
import { setup, call } from './helpers/db.mjs';

const customer = { customer_name: 'Mrs Asha Kulkarni', phone: '98220 12345', location: 'Baner', visit_date: '2026-12-15' };
const bath = (items, extra = {}) => ({ ...customer, type: 'bath_tub', details: { items, ...extra } });

// A bath tub team login and a field staff login
async function logins(ctx) {
  const tub = await ctx.rpc('admin', 'create_staff', { p_email: 'bath@cac.test', p_name: 'Bath Team', p_role: 'bathtub', p_password: 'long-enough-password' });
  const field = await ctx.rpc('admin', 'create_staff', { p_email: 'visits@cac.test', p_name: 'Site Visits', p_role: 'field', p_password: 'long-enough-password' });
  const as = id => (name, args) => call(ctx.db, name, args, { user: id });
  return { tub: as(tub.user_id), field: as(field.user_id), tubId: tub.user_id };
}

test('bath tubs: priced from the December 2026 list, with quantities, payment 50/45/5', async t => {
  const ctx = await setup(t);
  const { tub } = await logins(ctx);
  const { requirement, quote } = await tub('submit_frp_requirement', { p_values: bath([
    { code: 'GBC-J04', qty: 1 }, { code: 'GBC-02', qty: 2 }, { code: 'FP-GBC020304', qty: 2 }, { code: 'CPL-POPUP', qty: 2 }, { code: 'SG01-6', qty: 1 },
  ], { colour: 'Ivory', notes: 'Second floor, lift available' }) });
  assert.equal(requirement.type, 'bath_tub');
  assert.equal(requirement.status, 'approved');
  assert.match(quote.reference, /^BT\/BT\/\d{2}\/[A-Z][a-z]{2}\/01-V1$/);
  assert.equal(quote.status, 'approved');
  assert.deepEqual(quote.lines.map(l => Number(l.amount)), [130000, 40000, 24000, 6000, 60000]);
  assert.equal(Number(quote.total), 260000);
  assert.deepEqual(quote.payments.map(p => [p.percent, Number(p.amount)]), [[50, 130000], [45, 117000], [5, 13000]]);
  assert.equal(quote.proposal.product, 'bath_tub');
  assert.equal(quote.proposal.bath.colour, 'Ivory');
  assert.equal(quote.proposal.bath.items.length, 5);
  assert.match(quote.name, /3 bath tubs/);
});

test('bath tubs: the list is checked, items are not repeated and a tub, steam generator or pump is needed', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([]) }), /at least one/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'NOPE', qty: 1 }]) }), /price list/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'GBC-01', qty: 0 }]) }), /1 to 50/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'GBC-01', qty: 1 }, { code: 'GBC-01', qty: 1 }]) }), /appears once/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'PIL-IN', qty: 1 }]) }), /Accessories are quoted with them/);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'PP-1.5-60', qty: 1 }]) });
  assert.equal(Number(quote.total), 58000);
  assert.match(quote.reference, /^BT\/SU\//);
});

test('bath tub login: quotes bath tubs only and sees only its own work and the bath tub list', async t => {
  const ctx = await setup(t);
  const { tub, field } = await logins(ctx);
  await assert.rejects(tub('submit_frp_requirement', { p_values: { ...customer, type: 'equipment', details: { items: [{ code: 'x', qty: 1 }] } } }), /bath tubs only/);
  const mine = await tub('submit_frp_requirement', { p_values: bath([{ code: 'GBC-J01', qty: 1 }]) });
  await ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'GBC-J02', qty: 1 }]) });
  const state = await tub('workspace_state');
  assert.equal(state.user.role, 'bathtub');
  assert.equal(state.records.frp_requirement.length, 1);
  assert.equal(state.records.frp_quote.length, 1);
  assert.equal(state.records.frp_quote[0].proposal.bath.items[0].rate, 90000);
  assert.equal(state.frp.prices.length, 0);
  assert.equal(state.bath.length, 35);
  assert.equal(state.users.length, 1);
  // Another person's requirement cannot be changed
  const others = (await ctx.rpc('sales', 'workspace_state')).records.frp_requirement.find(r => r.id !== mine.requirement.id);
  await assert.rejects(tub('submit_frp_requirement', { p_values: bath([{ code: 'GBC-J02', qty: 2 }]), p_id: others.id }), /own requirements/);
  // A change to its own requirement is a new version
  const v2 = await tub('submit_frp_requirement', { p_values: bath([{ code: 'GBC-J01', qty: 2 }]), p_id: mine.requirement.id });
  assert.match(v2.quote.reference, /-V2$/);
  assert.equal(Number(v2.quote.total), 180000);
  // Field staff can quote bath tubs too and still see the FRP list without rates
  const fieldState = await field('workspace_state');
  assert.ok(fieldState.frp.prices.length > 0 && fieldState.frp.prices.every(p => !('rate' in p)));
  assert.equal(fieldState.bath.length, 35);
  // The bath tub login is not staff for direct table reads
  assert.equal((await ctx.one(`select count(*)::int as n from cac.staff where role = 'bathtub'`)).n, 1);
});

test('bath tubs: commercial can take a flat discount off the total', async t => {
  const ctx = await setup(t);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: bath([{ code: 'GBC-J05', qty: 1 }]) });
  await assert.rejects(ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: quote.id, p_mode: 'percent', p_value: 10, p_reason: 'Festival offer' }), /FRP pool quotations only/);
  const next = await ctx.rpc('commercial', 'set_frp_discount', { p_quote: quote.id, p_amount: 10000, p_reason: 'Festival offer' });
  assert.equal(Number(next.total), 140000);
  assert.equal(Number(next.proposal.discount), 10000);
  assert.match(next.reference, /-V2$/);
});
