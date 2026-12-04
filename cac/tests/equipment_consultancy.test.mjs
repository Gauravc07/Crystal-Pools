import test from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './helpers/db.mjs';

const customer = { customer_name: 'Mr Harshal Patil', phone: '98088 08808', location: 'Shirwal', visit_date: '2026-12-05' };
const equipment = (items, notes) => ({ ...customer, type: 'equipment', details: { items, notes } });
const consult = (details) => ({ ...customer, customer_name: 'Ar. Akalpita Joshi', type: 'consultancy', details });

test('equipment: each Minder price is multiplied by 2; the invoice total is the sum', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([
    { code: 'PL-FL-450MM-TM', qty: 2 },
    { code: 'ACC-Robot-W', qty: 1 },
  ]) });
  assert.equal(requirement.type, 'equipment');
  assert.equal(requirement.status, 'approved');
  assert.match(quote.reference, /^EQ\/[A-Z]+\/\d{2}\/[A-Z][a-z]{2}\/\d{2,3}-V1$/);
  assert.equal(quote.proposal.product, 'equipment');
  assert.deepEqual(quote.lines.map(l => [l.code, l.qty, l.minderRate, l.rate, l.amount]), [
    ['PL-FL-450MM-TM', 2, 11500, 23000, 46000],
    ['ACC-Robot-W', 1, 45000, 90000, 90000],
  ]);
  assert.equal(quote.total, 136000);
  assert.deepEqual(quote.payments.map(p => [p.percent, p.amount]), [[100, 136000]]);
});

test('equipment: the items must come from the Minder list, with a quantity of 1 to 500', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([]) }), /at least one item/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([{ code: 'NOT-IN-LIST', qty: 1 }]) }), /Minder list/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([{ code: 'ACC-Robot-W', qty: 0 }]) }), /quantity/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([{ code: 'ACC-Robot-W', qty: 501 }]) }), /quantity/);
});

test('equipment: a re-run keeps the EQ reference series', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: equipment([{ code: 'ACC-Robot-W', qty: 1 }]) });
  const rerun = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id });
  assert.equal(rerun.reference, `${quote.reference.split('-')[0]}-V2`);
  assert.equal(rerun.total, 90000);
});

test('consultancy: the price is the one entered, for the end-user or architect format', async t => {
  const ctx = await setup(t);
  const end = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'end_user', project: '50 m × 12 m swimming pool, Shirwal', price: 50000 }) });
  assert.equal(end.requirement.type, 'consultancy');
  assert.match(end.quote.reference, /^CON\/[A-Z]+\/\d{2}\/[A-Z][a-z]{2}\/\d{2,3}-V1$/);
  assert.equal(end.quote.proposal.consultancy.audience, 'end_user');
  assert.equal(end.quote.proposal.consultancy.audienceName, 'End user');
  assert.equal(end.quote.total, 50000);
  assert.deepEqual(end.quote.lines.map(l => [l.qty, l.rate, l.amount]), [[1, 50000, 50000]]);
  assert.deepEqual(end.quote.payments.map(p => p.percent), [100]);

  const arch = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'architect', project: 'Infinity swimming pool, 32 villa project', price: 35000.5 }) });
  assert.equal(arch.quote.proposal.consultancy.audienceName, 'Architects');
  assert.equal(arch.quote.total, 35000.5);   // the price is kept as entered
});

test('consultancy: format, project and price are checked', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'client', project: 'Pool', price: 1000 }) }), /end user or architect/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'end_user', project: 'x', price: 1000 }) }), /project/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'end_user', project: 'Pool', price: 0 }) }), /greater than zero/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: consult({ audience: 'end_user', project: 'Pool', price: '' }) }), /price in rupees/);
});
