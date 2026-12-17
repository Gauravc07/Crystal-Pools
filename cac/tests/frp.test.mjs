import test from 'node:test';
import assert from 'node:assert/strict';
import { setup, call, as } from './helpers/db.mjs';

// The requirement behind the Mr Nilesh Shukla proposal (FRP/SK/26/Oct/02): 30 × 12 × 4.4 ft,
// dark blue 2 × 2 in tile print, equipment left to the agent, five optional upgrades.
const nilesh = () => ({
  type: 'frp_pool', customer_name: 'Mr Nilesh Shukla', phone: '98220 12345', location: 'Mahabaleshwar', visit_date: '2026-10-11',
  details: { length_ft: 30, width_ft: 12, depth_ft: 4.4, tile_colour: 'Dark blue', tile_size_in: 2, upgrades: ['jacuzzi', 'water_descent_4ft', 'heat_pump', 'lion', 'dolphin'] },
});
const withDetails = (extra, base = nilesh()) => ({ ...base, details: { ...base.details, ...extra } });

async function fieldStaff(ctx, name, email) {
  return (await ctx.db.query(`select (cac.ensure_staff($1, $2, 'field', 'cac-test-password')->>'user_id') as id`, [email, name])).rows[0].id;
}
const as_ = (ctx, user, name, args) => call(ctx.db, name, args, { user });
const today = async ctx => (await ctx.one(`select (now() at time zone 'Asia/Kolkata')::date::text as d`)).d;
const days = (a, b) => Math.round((new Date(b) - new Date(a)) / 86400000);
const confirmPrices = ctx => ctx.rpc('commercial', 'save_frp_prices', { p_prices: [] });

test('the agent reproduces the Mr Nilesh Shukla proposal from his requirement', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const { requirement, quote } = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh() });

  assert.match(requirement.number, /^REQ\/\d{2}-\d{2}\/0001$/);
  assert.equal(requirement.status, 'approved');
  assert.equal(requirement.quote_id, quote.id);
  assert.match(quote.reference, /^FRP\/SK\/\d{2}\/[A-Z][a-z]{2}\/01-V1$/);
  assert.equal(quote.name, 'Mr Nilesh Shukla · Mahabaleshwar · 30 × 12 ft');
  assert.equal(quote.status, 'approved');
  assert.equal(quote.approved_by, sagar);

  const p = quote.proposal;
  assert.deepEqual([p.pool.area_sqft, p.pool.surface_sqft, p.pool.water_depth_ft, p.pool.volume_l], [729.6, 360, 4, 41760]);
  assert.deepEqual([p.pool.tiles_long, p.pool.tiles_wide, p.pool.tile_colour, p.pool.tile_size_in], [180, 72, 'Dark blue', 2]);
  const e = p.equipment;
  assert.deepEqual([e.filter, e.media_kg, e.pump_hp, e.lights, e.skimmers, e.jets, e.drains, e.suction_points, e.ladders, e.hose_m, e.dispenser],
    ['450', 40, 1, 4, 1, 0, 1, 1, 1, 9, false]);   // 450Ø filter (40 kg sand), 1 hp, 1 skimmer, length 30 ft ÷ 8 → 4 lights, 9 m hose
  assert.ok(['filter', 'media_kg', 'pump_hp', 'lights', 'hose_m'].every(k => p.auto.includes(k)));
  assert.equal(p.flow_m3h, 10.44);
  assert.equal(p.pool.perimeter_ft, 84);

  // Filtration is one package for pools of 30 ft and above; the filter, media and pump are not priced separately.
  assert.ok(quote.lines.some(l => l.code === 'filtration_basic' && l.amount === 145000));
  assert.deepEqual(quote.lines.map(l => l.code), ['shell', 'filtration_basic']);
  assert.equal(quote.lines.find(l => l.code === 'shell').rate, 1000);

  // Same package price and payment stages as the PDF.
  assert.equal(quote.total, 874600);
  assert.deepEqual(quote.payments.map(s => [s.percent, s.amount]), [[50, 437300], [40, 349840], [10, 87460]]);
  assert.equal(Math.round(quote.lines.reduce((s, l) => s + l.amount, 0) * 100) / 100, quote.subtotal);
  assert.equal(quote.lines.find(l => l.code === 'shell').qty, 729.6);
  // 10.44 m³/h is above the 450Ø filter's rated 10 m³/h (capacity assumed, see migration 0016): the agent warns.
  assert.deepEqual(quote.issues.map(i => i.level), ['warn']);

  // Optional upgrades in price-list order, all "price on request" by default.
  assert.deepEqual(p.upgrades.map(u => u.code), ['water_descent_4ft', 'heat_pump', 'lion', 'dolphin', 'jacuzzi']);
  assert.ok(p.upgrades.every(u => u.price === null && u.text));
  assert.equal(days(quote.quote_date, quote.valid_till), 15);
  assert.equal(quote.quote_date, await today(ctx));
  assert.deepEqual([p.customer.name, p.customer.location, p.requirement_number, p.prepared_by.name], ['Mr Nilesh Shukla', 'Mahabaleshwar', requirement.number, 'Sagar Kale']);
  assert.deepEqual([p.terms.company.phone, p.terms.warranty.shell, p.terms.delivery_days], ['7507899555', 10, 28]);

  // Numbering continues per month.
  const second = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mrs Asha Patil', location: 'Wai' } });
  assert.match(second.quote.reference, /\/02-V1$/);
  assert.match(second.requirement.number, /\/0002$/);

  // Past the 99th proposal of a month the number grows to three digits instead of clashing with the 10th.
  await ctx.db.query(`update cac.doc_counter set n = 99 where prefix = 'FRP'`);
  const hundredth = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mr Hundred' } });
  assert.match(hundredth.quote.reference, /^FRP\/SK\/\d{2}\/[A-Z][a-z]{2}\/100-V1$/);
});

test('the agent: sizes from the Jaiswal quote, explicit choices, large pools and swapped sides', async t => {
  const ctx = await setup(t);
  const jaiswal = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 27.5, width_ft: 9.5, depth_ft: 4.7, upgrades: [] }) });
  const jp = jaiswal.quote.proposal;
  assert.deepEqual([jp.pool.area_sqft, jp.pool.volume_l, jp.pool.water_depth_ft, jp.pool.tiles_long], [609.05, 32578, 4.3, 165]);
  assert.equal(jp.equipment.pump_hp, 1);
  assert.deepEqual(jp.upgrades, []);
  assert.equal(jaiswal.quote.name, 'Mr Nilesh Shukla · Mahabaleshwar · 27.5 × 9.5 ft');

  // Equipment choices on the form are ignored: the agent decides everything by the sales rules.
  const chosen = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ lights: 6, suction_points: 1, dispenser: true, hose_m: 9, filter: '700', pump_hp: 2, ladders: 3 }) });
  const c = chosen.quote.proposal;
  assert.deepEqual([c.equipment.lights, c.equipment.suction_points, c.equipment.dispenser, c.equipment.hose_m, c.equipment.filter, c.equipment.media_kg, c.equipment.pump_hp, c.equipment.ladders],
    [4, 1, false, 9, '450', 40, 1, 1]);
  assert.equal(c.auto.length, 10);
  const codes = chosen.quote.lines.map(l => l.code);
  assert.ok(!codes.includes('dispenser') && codes.includes('filtration_basic'));
  assert.equal(chosen.quote.lines.find(l => l.code === 'filtration_basic').amount, 145000);

  // Lights follow the total pool length ÷ 8, at least 3; 9 m hose under 30 ft, 11 m from 30 ft.
  const small = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 20, width_ft: 10, depth_ft: 4 }) });
  assert.deepEqual([small.quote.proposal.equipment.lights, small.quote.proposal.equipment.hose_m, small.quote.proposal.equipment.filter], [3, 9, '450']);
  assert.ok(small.quote.lines.some(l => l.code === 'filtration_basic' && l.amount === 145000));
  const tiny = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 6, width_ft: 4, depth_ft: 3 }) });
  assert.equal(tiny.quote.proposal.equipment.lights, 3);
  assert.equal(tiny.quote.proposal.equipment.skimmers, 1);

  // A large pool needs more than a 650Ø filter can do: the agent keeps the 650Ø and says so.
  const big = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 40, width_ft: 20, depth_ft: 6 }) });
  assert.equal(big.quote.proposal.equipment.filter, '650');
  assert.equal(big.quote.issues[0].level, 'warn');
  assert.match(big.quote.issues[0].text, /engineer/);
  assert.deepEqual([big.quote.proposal.equipment.skimmers, big.quote.proposal.equipment.jets, big.quote.proposal.equipment.hose_m, big.quote.proposal.equipment.lights], [1, 0, 11, 5]);

  // Length is always the longer side.
  const swapped = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 12, width_ft: 30 }) });
  assert.deepEqual([swapped.requirement.details.length_ft, swapped.requirement.details.width_ft], [30, 12]);
  assert.equal(swapped.quote.total, 874600);
});

test('requirement forms are validated and only the right roles submit them', async t => {
  const ctx = await setup(t);
  const bad = (values, pattern) => assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: values }), pattern);
  await bad({ ...nilesh(), customer_name: 'A' }, /customer name/);
  await bad({ ...nilesh(), phone: '12345' }, /phone number/);
  await bad({ ...nilesh(), phone: '' }, /phone number/);
  await bad({ ...nilesh(), email: 'not-an-email' }, /valid email/);
  await bad({ ...nilesh(), location: '' }, /site location/);
  await bad({ ...nilesh(), visit_date: 'yesterday' }, /visit date/);
  await bad({ ...nilesh(), type: 'concrete_pool' }, /requirement type/);
  await bad({ ...nilesh(), details: null }, /pool details/);
  await bad(withDetails({ length_ft: '' }), /length and width/);
  await bad(withDetails({ length_ft: 100 }), /Pool length \(ft\) must be between 6 and 40/);
  await bad(withDetails({ depth_ft: 'deep' }), /Pool depth \(ft\) must be a number/);
  await bad(withDetails({ tile_colour: 'Red' }), /tile print colour/);
  await bad(withDetails({ upgrades: ['rocket'] }), /from the list/);
  await bad(withDetails({ notes: 'x'.repeat(2001) }), /2,000/);
  for (const role of ['engineer', 'project', 'viewer']) {
    await assert.rejects(ctx.rpc(role, 'submit_frp_requirement', { p_values: nilesh() }), /role/);
    await assert.rejects(ctx.rpc(role, 'preview_frp', { p_details: nilesh().details }), /role/);
  }
  assert.equal((await ctx.rpc('commercial', 'submit_frp_requirement', { p_values: nilesh() })).quote.total, 874600);
  assert.equal((await ctx.rpc('admin', 'submit_frp_requirement', { p_values: nilesh() })).quote.total, 874600);
  // The admin can give field staff a login.
  const created = await ctx.rpc('admin', 'create_staff', { p_email: 'site.visits@cac.test', p_name: 'Site Visits', p_role: 'field', p_password: 'temporary-pass-123' });
  assert.equal(created.role, 'field');
});

test('field staff see only their own requirements and nothing else in CAC', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const priya = await fieldStaff(ctx, 'Priya Rao', 'priya@cac.test');
  const mine = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh() });
  const theirs = await as_(ctx, priya, 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mr Other' } });
  await ctx.rpc('engineer', 'create_drawing', { p_values: { name: 'Pool GA', discipline: 'FRP', requirement_id: mine.requirement.id } });
  assert.match(theirs.quote.reference, /^FRP\/PR\//);

  const state = await as_(ctx, sagar, 'workspace_state');
  assert.deepEqual(state.records.frp_requirement.map(r => r.id), [mine.requirement.id]);
  assert.deepEqual(state.records.frp_quote.map(q => q.id), [mine.quote.id]);   // ready at once
  assert.deepEqual([state.records.drawing, state.records.drawing_revision], [[], []]);
  assert.deepEqual(state.users.map(u => u.user_id), [sagar]);
  assert.ok(state.frp.prices.length > 0 && state.frp.prices.every(p => !('rate' in p) && !('note' in p)));
  assert.equal(state.frp.config, null);

  // Direct table reads return nothing for field staff (RLS), unlike office staff.
  const count = (user, table) => as(ctx.db, { user }, async tx => Number((await tx.query(`select count(*) from cac.${table}`)).rows[0].count));
  assert.equal(await count(sagar, 'frp_requirement'), 0);
  assert.equal(await count(sagar, 'drawing'), 0);
  assert.equal(await count(sagar, 'frp_price'), 0);
  assert.equal(await count(ctx.admin, 'frp_requirement'), 2);
  assert.equal(await count(ctx.admin, 'drawing'), 1);

  // Field staff change only their own requirements and never see prices in the live summary.
  await assert.rejects(as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh(), p_id: theirs.requirement.id }), /your own requirements/);
  const preview = await as_(ctx, sagar, 'preview_frp', { p_details: nilesh().details });
  assert.equal(preview.pool.volume_l, 41760);
  assert.ok(!('total' in preview) && !('lines' in preview) && preview.upgrades.every(u => !('price' in u)));
  assert.equal((await ctx.rpc('sales', 'preview_frp', { p_details: nilesh().details })).total, 874600);

  // Other CAC actions stay closed to them.
  await assert.rejects(as_(ctx, sagar, 'create_drawing', { p_values: { name: 'x', discipline: 'FRP', client: 'Somebody' } }), /role/);
  await assert.rejects(as_(ctx, sagar, 'review_frp_quote', { p_quote: mine.quote.id, p_decision: 'approved' }), /role/);
  await assert.rejects(as_(ctx, sagar, 'save_frp_prices', { p_prices: [] }), /role/);
  await assert.rejects(as_(ctx, sagar, 'export_workspace'), /role/);

  // After approval the proposal (without the internal price build-up) appears for them.
  await confirmPrices(ctx);
  const fresh = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: mine.requirement.id });
  // A quotation made by the agent is already approved: rerunning it gives a new approved version.
  const after = await as_(ctx, sagar, 'workspace_state');
  assert.deepEqual(after.records.frp_quote.map(q => q.id), [fresh.id]);
  assert.ok(!('lines' in after.records.frp_quote[0]) && after.records.frp_quote[0].total === 874600);
  assert.equal(after.records.frp_requirement[0].status, 'approved');
});

test('every quotation is approved when it is made; a price change makes a new approved version', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const { requirement, quote } = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh() });
  assert.equal(quote.status, 'approved');
  assert.equal(quote.quote_date, await today(ctx));
  assert.equal(days(quote.quote_date, quote.valid_till), 15);
  // There is no approval step left to wait for.
  await assert.rejects(ctx.rpc('commercial', 'review_frp_quote', { p_quote: quote.id, p_decision: 'approved' }), /waiting for approval/);

  // A price change makes a new quotation, also approved at once; the old one is superseded.
  const v2 = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id });
  assert.equal(v2.version, 2);
  assert.equal(v2.status, 'approved');
  assert.equal(v2.reference, `${quote.reference.split('-')[0]}-V2`);
  assert.equal((await ctx.one(`select status from cac.frp_quote where id = $1`, [quote.id])).status, 'superseded');

  // A missing package rate stops the quotation.
  await ctx.db.query(`update cac.frp_price set rate = null where code = 'filtration_basic'`);
  await assert.rejects(ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id }), /no rate for FRP 2026 filtration package/);
});
test('special price, and resubmitting a requirement', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const { requirement, quote } = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh() });

  await assert.rejects(ctx.rpc('sales', 'set_frp_special_price', { p_quote: quote.id, p_price: 700000, p_reason: 'Festival offer' }), /role/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_special_price', { p_quote: quote.id, p_price: 700000, p_reason: '' }), /reason/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_special_price', { p_quote: quote.id, p_price: 0, p_reason: 'Free' }), /greater than zero/);
  const special = await ctx.rpc('commercial', 'set_frp_special_price', { p_quote: quote.id, p_price: 700000, p_reason: 'Festival offer' });
  assert.deepEqual([special.total, special.special_price, special.special_reason], [700000, 700000, 'Festival offer']);
  assert.deepEqual(special.payments.map(s => s.amount), [350000, 280000, 70000]);
  const back = await ctx.rpc('commercial', 'set_frp_special_price', { p_quote: quote.id, p_price: null });
  assert.deepEqual([back.total, back.special_price], [874600, null]);

  const again = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: withDetails({ notes: 'Customer agreed to the changes' }), p_id: requirement.id });
  assert.deepEqual([again.requirement.status, again.requirement.return_note, again.requirement.number], ['approved', null, requirement.number]);
  assert.equal(again.quote.version, 2);
  assert.equal(again.quote.status, 'approved');
  assert.equal((await ctx.one(`select status from cac.frp_quote where id = $1`, [quote.id])).status, 'superseded');
});
test('FRP price list and terms: commercial or admin only, validated, used by new proposals', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'save_frp_prices', { p_prices: [] }), /role/);
  await assert.rejects(ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'shell', rate: '' }] }), /Enter a rate for FRP pool shell/);
  await assert.rejects(ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'shell', rate: '0' }] }), /more than zero/);
  await assert.rejects(ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'shell', rate: 'a lot' }] }), /number in rupees/);
  await assert.rejects(ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'nope', rate: '1' }] }), /Unknown price-list item/);

  const terms = (await ctx.one(`select terms from cac.frp_config`)).terms;
  const badTerms = (patch, pattern) => assert.rejects(ctx.rpc('commercial', 'save_frp_prices', { p_prices: [], p_terms: { ...terms, ...patch } }), pattern);
  await badTerms({ payment: [50, 40, 5] }, /add up to 100/);
  await badTerms({ payment: [0, 90, 10] }, /add up to 100/);
  await badTerms({ validity_days: 0 }, /Validity/);
  await badTerms({ litres_per_cft: 5 }, /Litres per cubic foot/);
  await badTerms({ round_to: 7 }, /Round the package price/);
  await badTerms({ company: { ...terms.company, email: 'nobody' } }, /company email/);

  const saved = await ctx.rpc('admin', 'save_frp_prices', {
    p_prices: [{ code: 'shell', rate: '800' }, { code: 'water_descent_4ft', rate: '20400' }, { code: 'pool_cover', rate: '120' }],
    p_terms: { ...terms, validity_days: 30, payment: [60, 30, 10] },
  });
  assert.ok(saved.config.prices_confirmed_at);
  assert.equal(saved.prices.find(p => p.code === 'shell').rate, 800);

  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ upgrades: ['water_descent_4ft', 'pool_cover', 'lion'] }) });
  assert.equal(quote.lines.find(l => l.code === 'shell').amount, 729.6 * 800);
  assert.equal(days(quote.quote_date, quote.valid_till), 30);
  assert.deepEqual(quote.payments.map(s => s.percent), [60, 30, 10]);
  assert.deepEqual(quote.proposal.upgrades.map(u => [u.code, u.price]), [['water_descent_4ft', 20400], ['lion', null], ['pool_cover', 43200]]);

  // Clearing an upgrade rate goes back to "price on request".
  await ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'water_descent_4ft', rate: null }] });
  assert.equal((await ctx.one(`select rate from cac.frp_price where code = 'water_descent_4ft'`)).rate, null);
});

test('the office edits prices: the agent regenerates as an approved quotation, and the site user sees it', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const { requirement, quote } = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: { ...nilesh(), referred_by: '  Architect Mehta ' } });
  assert.equal(requirement.referred_by, 'Architect Mehta');
  const repriced = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: requirement.id });

  // Admin or commercial only, valid rates only, and something must change.
  await assert.rejects(ctx.rpc('sales', 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { filtration_basic: 140000 } }), /role/);
  await assert.rejects(as_(ctx, sagar, 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { filtration_basic: 140000 } }), /role/);
  await assert.rejects(ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { filtration_basic: 'cheap' } }), /must be a number/);
  await assert.rejects(ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { rocket: 1 } }), /Unknown price-list item/);
  await assert.rejects(ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { filtration_basic: 145000 } }), /No price changed/);
  await assert.rejects(ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: quote.id, p_rates: { filtration_basic: 140000 } }), /latest version/);

  // Filtration at ₹1,40,000 instead of ₹1,45,000, and a price for the heat pump.
  const edited = await ctx.rpc('admin', 'regenerate_frp_quote', { p_quote: repriced.id, p_rates: { filtration_basic: 140000, heat_pump: '185000' } });
  assert.deepEqual([edited.version, edited.reference, edited.status], [3, `${quote.reference.split('-')[0]}-V3`, 'approved']);
  assert.equal(edited.total, 874600 - 5000);
  const filtration = edited.lines.find(l => l.code === 'filtration_basic');
  assert.deepEqual([filtration.rate, filtration.list_rate, filtration.edited], [140000, 145000, true]);
  assert.ok(edited.lines.filter(l => l.code !== 'filtration_basic').every(l => !l.edited && l.rate === l.list_rate));
  const heat = edited.proposal.upgrades.find(u => u.code === 'heat_pump');
  assert.deepEqual([heat.price, heat.list_rate, heat.edited], [185000, null, true]);
  assert.equal((await ctx.one(`select status from cac.frp_quote where id = $1`, [repriced.id])).status, 'superseded');
  assert.deepEqual((await ctx.one(`select price_overrides from cac.frp_requirement where id = $1`, [requirement.id])).price_overrides, { filtration_basic: 140000, heat_pump: 185000 });

  // The site user sees the new quotation at once, with the office price, and no internal fields.
  const field = await as_(ctx, sagar, 'workspace_state');
  assert.deepEqual(field.records.frp_quote.map(q => [q.id, q.total]), [[edited.id, 869600]]);
  assert.ok(!('price_overrides' in field.records.frp_requirement[0]) && !('lines' in field.records.frp_quote[0]));
  assert.deepEqual([field.records.frp_requirement[0].referred_by, field.records.frp_requirement[0].status], ['Architect Mehta', 'approved']);

  // Revised again: office prices carry into later versions.
  const revised = await ctx.rpc('commercial', 'regenerate_frp_quote', { p_quote: edited.id, p_rates: { filtration_basic: '', shell: '950' } });
  assert.equal(revised.lines.find(l => l.code === 'filtration_basic').edited, false);
  assert.equal(revised.total, 838120);
  assert.equal(revised.proposal.upgrades.find(u => u.code === 'heat_pump').price, 185000);
  const resubmitted = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: withDetails({ notes: 'Site visit done' }, { ...nilesh(), referred_by: '' }), p_id: requirement.id });
  assert.equal(resubmitted.requirement.referred_by, null);
  assert.equal(resubmitted.quote.total, 838120);
  assert.equal(resubmitted.quote.lines.find(l => l.code === 'shell').rate, 950);

  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: { ...nilesh(), referred_by: 'x'.repeat(121) } }), /Referred by/);
});
test('discount: office only, with a reason, as a new approved quotation; the site user never sees it', async t => {
  const ctx = await setup(t);
  const sagar = await fieldStaff(ctx, 'Sagar Kale', 'sagar@cac.test');
  const { quote } = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: nilesh() });

  // A discount is office only, needs a reason, and cannot be more than the package price.
  await assert.rejects(ctx.rpc('sales', 'set_frp_discount', { p_quote: quote.id, p_amount: 10000, p_reason: 'Repeat customer' }), /role/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_discount', { p_quote: quote.id, p_amount: 10000, p_reason: '' }), /reason/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_discount', { p_quote: quote.id, p_amount: -5, p_reason: 'Typo' }), /zero or more/);
  await assert.rejects(ctx.rpc('commercial', 'set_frp_discount', { p_quote: quote.id, p_amount: 2000000, p_reason: 'Too much' }), /more than the package price/);

  // The discount comes off the package total and the payment stages, as a new approved version.
  const discounted = await ctx.rpc('commercial', 'set_frp_discount', { p_quote: quote.id, p_amount: 10000, p_reason: 'Repeat customer' });
  assert.deepEqual([discounted.version, discounted.status, discounted.total, discounted.subtotal, discounted.proposal.discount], [2, 'approved', 864600, 874600, 10000]);
  assert.deepEqual(discounted.payments.map(s => s.amount), [432300, 345840, 86460]);
  assert.equal(discounted.lines.find(l => l.code === 'shell').amount, 729600);

  // The site user never sees the discount or its reason.
  const field = await as_(ctx, sagar, 'workspace_state');
  assert.ok(field.records.frp_requirement.every(r => !('discount' in r) && !('discount_reason' in r)));

  // Take the discount off: back to the list total.
  const cleared = await ctx.rpc('commercial', 'set_frp_discount', { p_quote: discounted.id, p_amount: 0, p_reason: '' });
  assert.deepEqual([cleared.version, cleared.status, cleared.total, cleared.proposal.discount], [3, 'approved', 874600, 0]);

  // Any role that enters a requirement gets a quotation at once, with no approval step.
  const byField = await as_(ctx, sagar, 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mr Field' } });
  assert.deepEqual([byField.quote.status, byField.requirement.status, byField.quote.approved_by], ['approved', 'approved', sagar]);
  const bySales = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mr Sales' } });
  assert.equal(bySales.quote.status, 'approved');
  const direct = await ctx.rpc('admin', 'submit_frp_requirement', { p_values: { ...nilesh(), customer_name: 'Mr Direct' } });
  assert.deepEqual([direct.quote.status, direct.requirement.status, direct.quote.total, direct.quote.approved_by], ['approved', 'approved', 874600, ctx.admin]);
  await assert.rejects(ctx.rpc('commercial', 'review_frp_quote', { p_quote: direct.quote.id, p_decision: 'approved' }), /waiting for approval/);

  // Changes to a direct quotation are approved at once too.
  const directDiscount = await ctx.rpc('commercial', 'set_frp_discount', { p_quote: direct.quote.id, p_amount: 5000, p_reason: 'Paid in advance' });
  assert.deepEqual([directDiscount.version, directDiscount.status, directDiscount.total], [2, 'approved', 869600]);
});

test('kids pool, sit out, steps, the 50,000 litre rule and V numbering', async t => {
  const ctx = await setup(t);
  const shell = q => q.lines.find(l => l.code === 'shell').amount;
  const base = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: nilesh() });
  assert.equal(shell(base.quote), 729600);
  assert.equal(base.quote.reference.endsWith('-V1'), true);
  assert.equal(base.quote.proposal.equipment.filter, '450');
  assert.equal(base.quote.proposal.equipment.pump_hp, 1);
  assert.equal(base.quote.proposal.equipment.hose_m, 9);

  // Sit out (default 18 × 18 in = 2.25 sq ft) and steps (1 × 1 ft each) take area off the shell
  const sit = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ sit_out: { enabled: true, side: 'West', length_in: 18, width_in: 18 } }) });
  assert.equal(shell(sit.quote), 729600 - 2250);
  const steps = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ steps: 3 }) });
  assert.equal(shell(steps.quote), 729600 - 3000);

  // Separate kids pool: its own skimmer, drain, inlet and light; main pool length capped at 40 ft
  const kid = { enabled: true, type: 'separate', length_ft: 20, width_ft: 10, height_ft: 3, colour: 'Aqua' };
  const sep = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ kids: kid }) });
  assert.equal(sep.quote.proposal.equipment.skimmers, 2);
  assert.equal(sep.quote.proposal.equipment.drains, 2);
  assert.equal(sep.quote.proposal.equipment.inlets, 3);
  assert.equal(sep.quote.proposal.equipment.lights, 5);   // main 30 ft ÷ 8 → 4, plus one for the kids pool
  assert.equal(sep.quote.proposal.pool.kids_colour, 'Aqua');
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 41 }) }), /between 6 and 40/);

  // Integrated kids pool: main + kids length together up to 40 ft, one extra light
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ kids: { enabled: true, type: 'integrated', length_ft: 15, width_ft: 10, height_ft: 3 } }) }), /cannot be longer than 40/);
  const integrated = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 25, kids: { enabled: true, type: 'integrated', length_ft: 15, width_ft: 10, height_ft: 3 } }) });
  assert.equal(integrated.quote.proposal.equipment.skimmers, 1);
  assert.equal(integrated.quote.proposal.equipment.lights, 6);   // total 40 ft ÷ 8 → 5, plus one for the kids pool

  // Above 50,000 litres: 650Ø filter, 2 hp pump, 11 m hose, ₹1,65,000 package
  const big = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 40, width_ft: 20, depth_ft: 6 }) });
  assert.deepEqual([big.quote.proposal.equipment.filter, big.quote.proposal.equipment.pump_hp, big.quote.proposal.equipment.hose_m], ['650', 2, 11]);
  assert.ok(big.quote.lines.some(l => l.code === 'filtration_650' && l.amount === 165000));

  // Water descents, the fountain and the robotic cleaner are priced in the total (once the office has
  // prices for them); the chosen fountain and robot are not listed as optional upgrades as well.
  const withExtras = withDetails({ water_descents: 2, water_descent_ft: 3, fountain: 'lion', robot_cleaner: true, special: ['Jacuzzi 4-seater'] });
  const asked = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withExtras });   // no rates yet: on request
  const onReq = asked.quote.proposal.upgrades.filter(u => ['water_descent', 'lion'].includes(u.code)).map(u => [u.code, u.price]);
  assert.deepEqual(onReq, [['water_descent', null], ['lion', null]]);
  await ctx.rpc('commercial', 'save_frp_prices', { p_prices: [{ code: 'water_descent', rate: '10000' }, { code: 'lion', rate: '35000' }] });
  const extras = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withExtras });
  assert.equal(extras.quote.proposal.equipment.water_descents, 2);
  const line = code => extras.quote.lines.find(l => l.code === code)?.amount;
  assert.deepEqual([line('water_descent'), line('pump_1_5'), line('lion'), line('robot_cleaner')], [60000, 24500, 35000, 90000]);   // 2 × 3 ft × ₹10,000
  assert.ok(!extras.quote.proposal.upgrades.some(u => ['lion', 'robot_cleaner'].includes(u.code)));
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ water_descents: 5 }) }), /between 0 and 4/);

  // Later versions are V2, V3 ...
  const v2 = await ctx.rpc('commercial', 'rerun_frp_agent', { p_requirement: base.requirement.id });
  assert.equal(v2.reference, `${base.quote.reference.split('-')[0]}-V2`);
});

test('integrated kids pool: main length is kept, the 40 ft total is the cap, kids dimensions are priced', async t => {
  const ctx = await setup(t);
  // Main 35 ft + integrated kids 5 ft = 40 ft total: allowed. Main pool stays 35 ft wide 12 ft, depth 4.5 ft.
  const kids = { enabled: true, type: 'integrated', length_ft: 5, width_ft: 10, height_ft: 3, colour: 'Aqua' };
  const r = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 35, width_ft: 12, depth_ft: 4.5, upgrades: [], kids }) });
  assert.deepEqual([r.quote.proposal.pool.length_ft, r.quote.proposal.pool.width_ft, r.quote.proposal.pool.depth_ft], [35, 12, 4.5]);
  // Shell = main walls and floor (35×12 + 2×47×4.5 = 843) + kids walls and floor (kids width is the main 12 ft: 5×12 + 2×17×3 = 162) = 1005 sq ft
  assert.equal(r.quote.proposal.pool.area_sqft, 1005);
  assert.equal(r.quote.lines.find(l => l.code === 'shell').amount, 1005000);
  assert.equal(r.quote.proposal.equipment.lights, 6);    // total 40 ft ÷ 8 → 5, plus one for the kids pool
  assert.equal(r.quote.proposal.equipment.skimmers, 1);  // integrated: still one skimmer and drain
  // Over 40 ft in total is refused, the main length on its own is not changed.
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: withDetails({ length_ft: 36, kids }) }), /cannot be longer than 40/);
});
