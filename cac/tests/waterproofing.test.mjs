import test from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './helpers/db.mjs';

const customer = { type: 'waterproofing', customer_name: 'Mr Rahul Joshi', phone: '98220 88888', location: 'Nashik', visit_date: '2026-12-05' };
const wp = (details) => ({ ...customer, details });

test('100 sq ft is charged as 105 sq ft: surface prep ₹30, chemical coat ₹120, plaster ₹100', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: 10, breadth_ft: 10 }) });
  assert.equal(requirement.type, 'waterproofing');
  assert.equal(requirement.status, 'approved');
  assert.match(quote.reference, /^WP\/[A-Z]+\/\d{2}\/[A-Z][a-z]{2}\/\d{2,3}-V1$/);
  assert.equal(quote.proposal.product, 'waterproofing');
  assert.equal(quote.proposal.waterproofing.areaSqft, 100);
  assert.equal(quote.proposal.waterproofing.billableSqft, 105);
  assert.equal(quote.proposal.waterproofing.brickBat, false);
  assert.deepEqual(quote.lines.map(l => [l.code, l.rate, l.qty, l.amount]), [
    ['waterproof_prep', 30, 105, 3150],
    ['waterproof_chemical', 120, 105, 12600],
    ['waterproof_plaster', 100, 105, 10500],
  ]);
  assert.equal(quote.total, 26250);   // 105 sq ft × ₹250
  assert.deepEqual(quote.payments.map(s => s.amount), [13125, 10500, 2625]);
  assert.equal(quote.status, 'approved');
});

test('brick bat for the floor is optional: adds ₹250 per sq ft on the charged area', async t => {
  const ctx = await setup(t);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: 10, breadth_ft: 10, brick_bat: true }) });
  assert.equal(quote.lines.length, 4);
  assert.deepEqual(quote.lines.find(l => l.code === 'waterproof_brick_bat') && [quote.lines.find(l => l.code === 'waterproof_brick_bat').rate, quote.lines.find(l => l.code === 'waterproof_brick_bat').amount], [250, 26250]);
  assert.equal(quote.total, 52500);
  assert.equal(quote.proposal.waterproofing.brickBat, true);
  assert.deepEqual(quote.proposal.waterproofing.included, ['Surface preparation', 'Chemical coat', 'Plaster', 'Brick bat for the floor']);
});

test('the area is checked; the charged area is always area plus 5%', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: '', breadth_ft: 10 }) }), /length and breadth/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: 500, breadth_ft: 10 }) }), /between 1 and 300/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: { ...customer, details: null } }), /length and breadth/);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: 8, breadth_ft: 12.5 }) });
  assert.equal(quote.proposal.waterproofing.areaSqft, 100);
  assert.equal(quote.proposal.waterproofing.extraPercent, 5);
  assert.equal(quote.total, 26250);
});

test('a re-run keeps the reference series and a price change makes a new approved version', async t => {
  const ctx = await setup(t);
  const { requirement, quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: wp({ length_ft: 10, breadth_ft: 10 }) });
  const edited = await ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: quote.id, p_rates: { waterproof_plaster: 90 } });
  assert.equal(edited.version, 2);
  assert.equal(edited.reference, `${quote.reference.split('-')[0]}-V2`);
  assert.equal(edited.total, 26250 - 105 * 10);
  const rerun = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id });
  assert.equal(rerun.version, 3);
  assert.equal(rerun.total, 25200);   // the office plaster rate of ₹90 carries into the re-run
});
