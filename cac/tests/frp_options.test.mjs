import test from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './helpers/db.mjs';

const base = { length_ft: 30, width_ft: 12, depth_ft: 4.5, upgrades: [] };
const frp = (details) => ({ type: 'frp_pool', customer_name: 'Mr Nilesh Shukla', phone: '98220 12345', location: 'Mahabaleshwar', visit_date: '2026-12-06', details: { ...base, ...details } });

test('FRP: the jacuzzi price is added to the quotation (2, 4, 6 or 8 seats)', async t => {
  const ctx = await setup(t);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  const j4 = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ jacuzzi_seats: '4' }) });
  assert.ok(j4.quote.lines.some(l => l.code === 'jacuzzi_4' && l.amount === 100000));
  assert.equal(j4.quote.total, none.quote.total + 100000);
  const j2 = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ jacuzzi_seats: '2' }) });
  assert.equal(j2.quote.total, none.quote.total + 50000);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ jacuzzi_seats: '10' }) }), /2, 4, 6 or 8 seats/);
});

test('FRP: sit out is North, South, East or West, with length × width × height', async t => {
  const ctx = await setup(t);
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_out: { enabled: true, side: 'North', length_in: 24, width_in: 18, height_in: 16 } }) });
  assert.deepEqual(r.requirement.details.sit_out, { side: 'North', length_in: 24, width_in: 18, height_in: 16 });
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_out: { enabled: true, side: 'Left' } }) }), /North, South, East or West/);
});

test('FRP: up to 4 sit outs, any sides, each taking its area and volume out of the pool', async t => {
  const ctx = await setup(t);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  const sit_outs = [
    { side: 'North', length_in: 24, width_in: 18, height_in: 16 },
    { side: 'North', length_in: 36, width_in: 24, height_in: 18 },
    { side: 'East', length_in: 18, width_in: 18, height_in: 18 },
  ];
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs }) });
  assert.deepEqual(r.requirement.details.sit_outs, sit_outs);
  assert.deepEqual(r.requirement.details.sit_out, sit_outs[0]);   // first one, for older readers
  // 2×1.5 + 3×2 + 1.5×1.5 = 11.25 sq ft out of the pool
  const sitFt2 = 3 + 6 + 2.25;
  const a = none.quote.proposal.pool, b = r.quote.proposal.pool;
  assert.equal(Math.round((a.area_sqft - b.area_sqft) * 100) / 100, sitFt2);
  assert.ok(b.volume_l < a.volume_l);
  assert.equal(r.quote.proposal.equipment.sit_outs.length, 3);
  // Defaults: 18 in each way when a size is left out
  const d = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs: [{ side: 'South' }] }) });
  assert.deepEqual(d.requirement.details.sit_outs, [{ side: 'South', length_in: 18, width_in: 18, height_in: 18 }]);
  // Limits
  const five = Array.from({ length: 5 }, () => ({ side: 'West', length_in: 12, width_in: 12, height_in: 12 }));
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs: five }) }), /at most 4 sit outs/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs: [{ side: 'Up' }] }) }), /North, South, East or West/);
  // The 12 ft wide pool: three 60 in sit outs on the West side are 15 ft, too long for that side
  const tooLong = Array.from({ length: 3 }, () => ({ side: 'West', length_in: 60, width_in: 12, height_in: 12 }));
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs: tooLong }) }), /West side are 15 ft long in total/);
  // No sit outs
  const empty = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_outs: [] }) });
  assert.deepEqual(empty.requirement.details.sit_outs, []);
  assert.equal(empty.requirement.details.sit_out, null);
  assert.equal(empty.quote.total, none.quote.total);
});

test('FRP: a requirement with the older single sit out still works', async t => {
  const ctx = await setup(t);
  const one = { side: 'North', length_in: 24, width_in: 18, height_in: 16 };
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_out: { enabled: true, ...one } }) });
  assert.deepEqual(r.requirement.details.sit_outs, [one]);
  const off = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ sit_out: { enabled: false, side: 'North' } }) });
  assert.deepEqual(off.requirement.details.sit_outs, []);
});

test('FRP: kids pool width is the main pool width, and its height cannot be more than the main depth', async t => {
  const ctx = await setup(t);
  const kids = { enabled: true, type: 'separate', length_ft: 10, width_ft: 6, height_ft: 3, colour: 'Light blue' };
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ kids }) });
  assert.equal(r.requirement.details.kids.width_ft, 12);   // the main pool's width, whatever was typed
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ kids: { ...kids, height_ft: 5 } }) }), /cannot be more than the main pool depth/);
});

test('FRP: water descents need a height of 1 to 5 ft and one extra pump', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ water_descents: 1 }) }), /height, 1 to 5 ft/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ water_descents: 1, water_descent_ft: 6 }) }), /between 1 and 5/);
  // Without a water descent rate in the price list, the quotation stops instead of going out under-priced
  // No rate yet: price on request, as before; only the extra pump is priced
  const asked = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ water_descents: 1, water_descent_ft: 4 }) });
  assert.ok(!asked.quote.lines.some(l => l.code === 'water_descent') && asked.quote.lines.some(l => l.code === 'pump_1_5'));
  assert.deepEqual(asked.quote.proposal.upgrades[0], { code: 'water_descent', title: 'Water descent, 4 ft high', text: 'A curtain of falling water with its own pump (the pump is in the package price).', unit: 'ft', rate: null, list_rate: null, edited: false, price: null });
  assert.equal(asked.quote.issues.filter(i => i.level === 'block').length, 0);
  await ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'water_descent', rate: '12000' }] });
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ water_descents: 1, water_descent_ft: 4 }) });
  assert.equal(r.quote.proposal.equipment.extra_pumps, 1);
  assert.equal(r.quote.proposal.equipment.water_descent_ft, 4);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  assert.equal(none.quote.proposal.equipment.extra_pumps, 0);
  // 4 ft × ₹12,000, plus the extra 1.5 hp pump at ₹24,500
  assert.equal(r.quote.subtotal - none.quote.subtotal, 48000 + 24500);
  assert.deepEqual(r.quote.lines.filter(l => ['water_descent', 'pump_1_5'].includes(l.code)).map(l => [l.code, l.qty, l.amount]),
    [['water_descent', 4, 48000], ['pump_1_5', 1, 24500]]);
});

test('FRP: extra lights from the drop-down add the light rate each; the standard lights stay in the package', async t => {
  const ctx = await setup(t);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ extra_lights: 2 }) });
  const std = none.quote.proposal.equipment.lights;                         // 30 ft ÷ 8 → 4
  assert.equal(std, 4);
  assert.deepEqual([r.quote.proposal.equipment.lights, r.quote.proposal.equipment.lights_standard, r.quote.proposal.equipment.extra_lights], [6, 4, 2]);
  assert.equal(r.quote.subtotal - none.quote.subtotal, 2 * 4500);
  assert.ok(!none.quote.lines.some(l => l.code === 'light'));
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ extra_lights: 11 }) }), /between 0 and 10/);
});

test('FRP: steps are Yes/No; the number is the depth in whole feet (1 ft × 1 ft each)', async t => {
  const ctx = await setup(t);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ steps_enabled: false }) });
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ steps_enabled: true }) });   // 4.5 ft deep
  assert.equal(r.requirement.details.steps, 4);
  assert.equal(none.requirement.details.steps, 0);
  // Each step takes 1 sq ft off the shell: 4 × ₹1,000
  const shell = q => q.lines.find(l => l.code === 'shell').amount;
  assert.equal(shell(none.quote) - shell(r.quote), 4000);
  const deep = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ steps_enabled: true, depth_ft: 6 }) });
  assert.equal(deep.requirement.details.steps, 6);
  // An older form that sent the number of steps still works
  const old = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ steps: 3 }) });
  assert.equal(old.requirement.details.steps, 3);
});

test('FRP: a fountain or robotic cleaner chosen in the form is added to the total', async t => {
  const ctx = await setup(t);
  const none = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  const robot = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ robot_cleaner: true }) });
  assert.equal(robot.quote.subtotal - none.quote.subtotal, 90000);
  // No rate yet: the dolphin fountain is an optional upgrade on request and the total does not change
  const onRequest = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ fountain: 'dolphin' }) });
  assert.equal(onRequest.quote.subtotal, none.quote.subtotal);
  assert.ok(onRequest.quote.proposal.upgrades.some(u => u.code === 'dolphin' && u.price == null));
  await ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'dolphin', rate: '28000' }] });
  const dolphin = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({ fountain: 'dolphin' }) });
  assert.equal(dolphin.quote.subtotal - none.quote.subtotal, 28000);
});

test('FRP discount: a percentage of the shell rate, or rupees off each sq ft', async t => {
  const ctx = await setup(t);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: frp({}) });
  const shell = quote.lines.find(l => l.code === 'shell');                  // rate ₹1,000 per sq ft
  assert.equal(shell.rate, 1000);
  // 10% off the shell rate: ₹1,000 → ₹900 per sq ft
  const pct = await ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: quote.id, p_mode: 'percent', p_value: 10, p_reason: 'Repeat customer' });
  assert.equal(pct.proposal.discount, shell.qty * 100);
  assert.equal(pct.proposal.shell_rate_after_discount, 900);
  assert.equal(pct.total, Math.round((quote.subtotal - shell.qty * 100) / 10) * 10);
  // ₹20 off each sq ft: ₹1,000 → ₹980 per sq ft
  const amt = await ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: pct.id, p_mode: 'per_sqft', p_value: 20, p_reason: 'Architect referral' });
  assert.equal(amt.proposal.discount, shell.qty * 20);
  assert.equal(amt.proposal.shell_rate_after_discount, 980);
  // The discount follows the shell area when the requirement changes (re-run)
  // Checks: office only, a reason, sensible limits
  await assert.rejects(ctx.rpc('sales', 'set_frp_shell_discount', { p_quote: amt.id, p_mode: 'percent', p_value: 5, p_reason: 'x' }), /role/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: amt.id, p_mode: 'percent', p_value: 120, p_reason: 'Too much' }), /between 0% and 100%/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: amt.id, p_mode: 'per_sqft', p_value: 1500, p_reason: 'Too much' }), /shell rate/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: amt.id, p_mode: 'percent', p_value: 5, p_reason: '' }), /reason/);
  // Back to no discount
  const off = await ctx.rpc('commercial', 'set_frp_shell_discount', { p_quote: amt.id, p_mode: 'percent', p_value: 0, p_reason: '' });
  assert.equal(off.proposal.discount, 0);
  assert.equal(off.total, quote.total);
});

test('tiling: the 10% extra is on the tile supply only; application is on the plain area', async t => {
  const ctx = await setup(t);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: {
    type: 'styling', customer_name: 'Mr Kiran Desai', phone: '98220 77777', location: 'Pune', visit_date: '2026-12-06',
    details: { work: 'application', length_ft: 10, breadth_ft: 8, height_ft: 9, series: 'elantra', finish: 'plain', colour: 'Black' } } });
  assert.deepEqual(quote.lines.map(l => [l.code, l.qty, l.amount]), [['styling_elantra', 444.4, 31108], ['styling_application', 404, 48480]]);
  assert.equal(quote.total, 79590);
});
