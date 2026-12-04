import test from 'node:test';
import assert from 'node:assert/strict';
import { setup, call, as } from './helpers/db.mjs';

const jacuzzi = (seats, extra = {}) => ({
  type: 'jacuzzi_system', customer_name: 'Mrs Asha Rao', phone: '98220 55555', location: 'Pune', visit_date: '2026-12-04',
  details: { seats, notes: 'Terrace, near the bedroom' }, ...extra,
});

async function fieldStaff(ctx, name, email) {
  return (await ctx.db.query(`select (cac.ensure_staff($1, $2, 'field', 'cac-test-password')->>'user_id') as id`, [email, name])).rows[0].id;
}
const as_ = (ctx, user, name, args) => call(ctx.db, name, args, { user });

test('jacuzzi system: the seat price, approved at once, paid 50 / 45 / 5 with GST on top', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(4) });

  assert.equal(requirement.type, 'jacuzzi_system');
  assert.equal(requirement.status, 'approved');
  assert.equal(requirement.quote_id, quote.id);
  assert.match(requirement.number, /^REQ\/\d{2}-\d{2}\/\d{4}$/);
  assert.match(quote.reference, /^JZ\/[A-Z]+\/\d{2}\/[A-Z][a-z]{2}\/\d{2,3}-V1$/);
  assert.equal(quote.name, 'Mrs Asha Rao · Pune · 4-seater jacuzzi system');
  assert.equal(quote.status, 'approved');
  assert.deepEqual(quote.lines.map(l => [l.code, l.amount]), [['jacuzzi_4', 100000]]);
  assert.equal(quote.total, 100000);
  assert.deepEqual(quote.payments.map(p => [p.percent, p.amount]), [[50, 50000], [45, 45000], [5, 5000]]);
  assert.deepEqual(quote.issues, []);

  const p = quote.proposal;
  assert.equal(p.product, 'jacuzzi');
  assert.equal(p.system.seats, 4);
  assert.deepEqual(p.system.included, ['12 nozzles', 'toddler', 'air controller', 'jacuzzi pump', 'jacuzzi kit']);
  assert.equal(p.system.nozzles, 12);
  assert.equal(p.system.warranty, '5 years on the tub, 1 year on the motor');
  assert.equal(p.terms.company.phone, '7507899555');
  assert.deepEqual(p.customer, { name: 'Mrs Asha Rao', location: 'Pune', phone: '98220 55555', email: null, address: null });
  assert.equal(quote.quote_date, (await ctx.one(`select (now() at time zone 'Asia/Kolkata')::date::text as d`)).d);
});

test('jacuzzi prices: 2 seats ₹50,000, rising ₹50,000 per two seats; other sizes refused', async t => {
  const ctx = await setup(t);
  const expect = { 2: 50000, 4: 100000, 6: 150000, 8: 200000, 10: 250000 };
  for (const [seats, amount] of Object.entries(expect)) {
    const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(Number(seats), { customer_name: `Client ${seats}` }) });
    assert.equal(quote.total, amount, `${seats} seats`);
    assert.equal(quote.proposal.system.seats, Number(seats));
    assert.equal(quote.proposal.system.nozzles, 3 * Number(seats));
    assert.equal(quote.proposal.system.included[0], `${3 * Number(seats)} nozzles`);
  }
  for (const bad of [3, 5, 12, 0]) {
    await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(bad) }), /2, 4, 6, 8 or 10 seats/);
  }
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: { ...jacuzzi(2), details: null } }), /jacuzzi system size/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(2, { customer_name: 'A' }) }), /customer name/);
});

test('jacuzzi: office price edit and discount make new approved versions; the type cannot change', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(6) });

  await assert.rejects(ctx.rpc('sales', 'regenerate_frp_quote', { p_quote: quote.id, p_rates: { jacuzzi_6: 140000 } }), /role/);
  const edited = await ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: quote.id, p_rates: { jacuzzi_6: 140000 } });
  assert.equal(edited.version, 2);
  assert.equal(edited.reference, `${quote.reference.split('-')[0]}-V2`);
  assert.equal(edited.total, 140000);
  assert.deepEqual([edited.lines[0].list_rate, edited.lines[0].edited], [150000, true]);
  assert.equal((await ctx.one(`select status from cac.frp_quote where id = $1`, [quote.id])).status, 'superseded');

  const discounted = await ctx.rpc('commercial', 'set_frp_discount', { p_quote: edited.id, p_amount: 5000, p_reason: 'Festive offer' });
  assert.deepEqual([discounted.version, discounted.total, discounted.payments.map(p => p.amount)], [3, 135000, [67500, 60750, 6750]]);

  // A jacuzzi requirement stays a jacuzzi requirement
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: { ...jacuzzi(6), type: 'frp_pool', details: { length_ft: 20, width_ft: 10, depth_ft: 4 } }, p_id: requirement.id }), /cannot change its type/);
});

test('jacuzzi: resubmitting and re-running keep the reference series', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(8) });
  const again = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: jacuzzi(10), p_id: requirement.id });
  assert.equal(again.quote.version, 2);
  assert.equal(again.quote.total, 250000);
  assert.equal(again.quote.reference, `${quote.reference.split('-')[0]}-V2`);
  assert.equal(again.requirement.number, requirement.number);
  assert.equal((await ctx.one(`select status from cac.frp_quote where id = $1`, [quote.id])).status, 'superseded');
  const rerun = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id });
  assert.equal(rerun.reference, `${quote.reference.split('-')[0]}-V3`);
});

test('jacuzzi: field staff can enter one, engineers cannot, and the field user sees no internal lines', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const mine = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: jacuzzi(2) });
  assert.equal(mine.quote.total, 50000);
  await assert.rejects(ctx.rpc('engineer', 'submit_frp_requirement', { p_values: jacuzzi(2) }), /role/);

  const state = await as_(ctx, sagar, 'workspace_state');
  assert.deepEqual(state.records.frp_requirement.map(r => r.id), [mine.requirement.id]);
  assert.equal(state.records.frp_quote[0].id, mine.quote.id);
  assert.ok(!('lines' in state.records.frp_quote[0]));
});
