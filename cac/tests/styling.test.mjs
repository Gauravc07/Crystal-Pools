import test from 'node:test';
import assert from 'node:assert/strict';
import { setup } from './helpers/db.mjs';

const customer = { type: 'styling', customer_name: 'Mr Kiran Desai', phone: '98220 77777', location: 'Pune', visit_date: '2026-12-05' };
const styling = details => ({ ...customer, details });
const plain = (series, extra = {}) => ({ work: 'supply', length_ft: 10, breadth_ft: 8, series, finish: 'plain', colour: 'EL-34', ...extra });
const mix = (code, composition) => ({ work: 'supply', length_ft: 10, breadth_ft: 8, series: 'elantra', finish: 'random', mix: { code, composition } });
const ok = [{ colour: 'EL-31', percent: 50 }, { colour: 'EL-34', percent: 50 }];

test('supply is area × the series rate: Elantra ₹70, Crystal Mosaic ₹125, Porcelain ₹150, Mural ₹200 per sq ft', async t => {
  const ctx = await setup(t);
  const prices = { elantra: 6160, crystal: 11000, porcelain: 13200, mural: 17600 };
  for (const [series, amount] of Object.entries(prices)) {
    const details = series === 'mural'
      ? { work: 'supply', length_ft: 10, breadth_ft: 8, series, image_path: 'a'.repeat(32) + '.png' }
      : plain(series);
    if (series === 'mural') await ctx.db.query(`insert into storage.objects (bucket_id, name) values ('cac-styling-images', $1)`, ['a'.repeat(32) + '.png']);
    const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(details) });
    assert.equal(quote.total, amount, series);
    assert.deepEqual(quote.lines.map(l => [l.code, l.qty, l.amount]), [[`styling_${series}`, 88, amount]]);
    assert.equal(quote.proposal.product, 'styling');
    assert.equal(quote.proposal.styling.areaSqft, 80);
    assert.equal(quote.proposal.styling.extraPercent, 10);
    assert.ok(quote.reference.startsWith('ST/') && quote.reference.endsWith('-V1'));
    assert.equal(quote.status, 'approved');
  }
});

test('application: floor plus walls, with 10% extra, and ₹120 per sq ft added to the tile rate', async t => {
  const ctx = await setup(t);
  // 10 × 8 floor = 80; walls 2 × (10 + 8) × 9 = 324; area 404 sq ft; billable 444.4 sq ft (10% extra)
  const app = series => ({ work: 'application', length_ft: 10, breadth_ft: 8, height_ft: 9, series, finish: 'plain', colour: 'Black' });
  const elantra = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(app('elantra')) });
  assert.equal(elantra.quote.proposal.styling.areaSqft, 404);
  assert.equal(elantra.quote.proposal.styling.billableSqft, 444.4);
  assert.equal(elantra.quote.proposal.styling.extraPercent, 10);
  assert.deepEqual(elantra.quote.lines.map(l => [l.code, l.rate, l.qty, l.amount]), [['styling_elantra', 70, 444.4, 31108], ['styling_application', 120, 404, 48480]]);
  assert.equal(elantra.quote.total, 79590);   // tile ₹70 on 444.4 sq ft + application ₹120 on 404 sq ft, rounded to ₹10

  assert.equal((await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(app('crystal')) })).quote.total, 104030);
  assert.equal((await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(app('porcelain')) })).quote.total, 115140);   // tile ₹150 on 444.4 + application ₹120 on 404
});

test('mural has no mix or colour; the image must be attached and uploaded', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'supply', length_ft: 10, breadth_ft: 8, series: 'mural' }) }), /Attach the mural image/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'supply', length_ft: 10, breadth_ft: 8, series: 'mural', image_path: 'b'.repeat(32) + '.png' }) }), /did not upload/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'supply', length_ft: 10, breadth_ft: 8, series: 'mural', image_path: 'notes.pdf' }) }), /Attach the mural image/);
  await ctx.db.query(`insert into storage.objects (bucket_id, name) values ('cac-styling-images', $1)`, ['c'.repeat(32) + '.jpg']);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'application', length_ft: 10, breadth_ft: 8, height_ft: 9, series: 'mural', image_path: 'c'.repeat(32) + '.jpg', finish: 'random', mix: { code: 'custom', composition: ok } }) });
  assert.equal(quote.proposal.styling.finish, null);
  assert.equal(quote.proposal.styling.mix, null);
  assert.equal(quote.proposal.styling.imagePath, 'c'.repeat(32) + '.jpg');
  assert.equal(quote.total, 137360);   // tile ₹200 on 444.4 + application ₹120 on 404
});

test('random mix: a catalogue blend, or a custom mix that adds up to exactly 100%', async t => {
  const ctx = await setup(t);
  const blend = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('Blend-3301', [{ colour: 'EL-31', percent: 50 }, { colour: 'EL-32', percent: 30 }, { colour: 'EL-34', percent: 20 }])) });
  assert.equal(blend.quote.proposal.styling.mix.code, 'Blend-3301');
  assert.equal(blend.quote.total, 6160);
  const custom = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('custom', [{ colour: 'Red', percent: 5 }, { colour: 'EL-31', percent: 95 }])) });
  assert.equal(custom.quote.proposal.styling.mix.composition.length, 2);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('custom', [{ colour: 'EL-31', percent: 50 }, { colour: 'EL-34', percent: 40 }])) }), /add up to 100%/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('custom', [{ colour: 'EL-31', percent: 60 }, { colour: 'EL-34', percent: 50 }])) }), /add up to 100%/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('custom', [{ colour: 'EL-31', percent: 0 }, { colour: 'EL-34', percent: 100 }])) }), /above zero/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('custom', [{ colour: 'Pink', percent: 100 }])) }), /colour for each part/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(mix('Blend-9999x', ok)) }), /Choose the random mix/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'supply', length_ft: 10, breadth_ft: 8, series: 'crystal', finish: 'random' }) }), /Choose the random mix/);
});

test('plain: one colour from the chart; tiling application needs a height; work and series are checked', async t => {
  const ctx = await setup(t);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('porcelain', { colour: undefined })) }), /plain colour/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('porcelain', { colour: 'Pink' })) }), /plain colour/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling({ work: 'application', length_ft: 10, breadth_ft: 8, series: 'elantra', finish: 'plain', colour: 'Red' }) }), /height/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('marble')) }), /tile series/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('elantra', { work: 'fitting' })) }), /tiling supply or tiling application/);
  await assert.rejects(ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('elantra', { length_ft: '' })) }), /length and breadth/);
  const { quote } = await ctx.rpc('sales', 'submit_frp_requirement', { p_values: styling(plain('elantra', { colour: 'Jade Blue' })) });
  assert.equal(quote.proposal.styling.colour, 'Jade Blue');
});
