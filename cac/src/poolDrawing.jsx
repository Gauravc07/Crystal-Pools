// Pool drawings for the FRP quotation: a top view (plan) and a side view (section), drawn to the
// dimensions of the quotation. The style follows the manufacturer's detail sheets: a coping outline,
// steps, sit outs, water descents, the kids pool with its partition, and dimension lines.
import { Fragment } from 'react';

const num = n => Number(n || 0).toLocaleString('en-IN', { maximumFractionDigits: 2 });
const ftLabel = n => `${num(n)} ft`;

function Dim({ x1, y1, x2, y2, label, tx, ty, rotate }) {
  return (
    <g className="pd-dim">
      <line x1={x1} y1={y1} x2={x2} y2={y2} />
      <line x1={x1} y1={y1 - 5} x2={x1} y2={y1 + 5} />
      <line x1={x2} y1={y2 - 5} x2={x2} y2={y2 + 5} />
      <text x={tx} y={ty} textAnchor="middle" transform={rotate ? `rotate(${rotate} ${tx} ${ty})` : undefined}>{label}</text>
    </g>
  );
}

export function PoolTopView({ p }) {
  const pool = p.pool, e = p.equipment;
  const L = Number(pool.lengthFt), W = Number(pool.widthFt);
  const kids = e.kids || null, kidsSeparate = kids?.type === 'separate';
  const KL = kids ? Number(kids.lengthFt) : 0;
  const steps = Number(e.steps || 0), lights = Number(e.lights || 0), descents = Number(e.waterDescents || 0);
  // Newer quotations list several sit outs; older ones have a single sit out
  const sits = e.sitOuts?.length ? e.sitOuts : e.sitOut?.side ? [e.sitOut] : [];
  const totalL = L + (kidsSeparate ? KL : 0);
  const VW = 520, VH = 300, margin = 58;
  const sc = Math.min((VW - margin * 2) / totalL, (VH - margin * 2) / W);
  const x0 = margin, y0 = margin;
  const mx = x0 + (kidsSeparate ? KL * sc : 0);         // main pool left edge
  const pw = L * sc, ph = W * sc;
  const kw = KL * sc;                                    // kids pool width on the plan (its length)
  const bulge = 16;

  // Each sit out sits on its side (North = top, South = bottom, East = right, West = left).
  // Several on one side are spaced evenly along it.
  const sitRects = sits.map((sit, i) => {
    const sitL = (Number(sit.lengthIn) / 12) * sc, sitD = (Number(sit.widthIn) / 12) * sc;
    const onSide = sits.filter(s => s.side === sit.side);
    const k = onSide.length, n = onSide.indexOf(sit);
    const at = (a, b) => a + ((b - a) * (n + 1)) / (k + 1);   // centre of this sit out along the side
    let r;
    if (sit.side === 'North') r = [at(mx, mx + pw) - sitL / 2, y0, sitL, sitD];
    else if (sit.side === 'South') r = [at(mx, mx + pw) - sitL / 2, y0 + ph - sitD, sitL, sitD];
    else if (sit.side === 'East') r = [mx + pw - sitD, at(y0, y0 + ph) - sitL / 2, sitD, sitL];
    else r = [mx, at(y0, y0 + ph) - sitL / 2, sitD, sitL];
    return { key: i, side: sit.side, r };
  });

  // Lights spread evenly along the inside of the pool wall
  const lightPts = [];
  for (let i = 0; i < lights; i++) {
    const t = (i + 0.5) / lights, perim = 2 * (pw + ph);
    let d = t * perim, x, y;
    if (d < pw) { x = mx + d; y = y0 + 12; }
    else if ((d -= pw) < ph) { x = mx + pw - 12; y = y0 + d; }
    else if ((d -= ph) < pw) { x = mx + pw - d; y = y0 + ph - 12; }
    else { d -= pw; x = mx + 12; y = y0 + ph - d; }
    lightPts.push([x, y]);
  }

  return (
    <svg className="pd-svg" viewBox={`0 0 ${VW} ${VH}`} role="img" aria-label={`Top view: pool ${ftLabel(L)} × ${ftLabel(W)}${kidsSeparate ? ` with a kids pool ${ftLabel(KL)} long` : ''}`}>
      {/* coping and pool outline */}
      <rect x={mx - bulge / 2} y={y0 - bulge / 2} width={pw + bulge} height={ph + bulge} rx={22} className="pd-coping" />
      <rect x={mx} y={y0} width={pw} height={ph} rx={12} className="pd-water" />

      {/* kids pool: separate (left of the partition) or integrated (shallow end of the main pool) */}
      {kids && (
        <Fragment>
          <rect x={kidsSeparate ? x0 : mx} y={y0} width={kw} height={ph} rx={kidsSeparate ? 12 : 0} className="pd-kids" />
          <line x1={mx + (kidsSeparate ? 0 : kw)} y1={y0} x2={mx + (kidsSeparate ? 0 : kw)} y2={y0 + ph} className="pd-partition" />
          <text x={(kidsSeparate ? x0 : mx) + kw / 2} y={y0 + ph / 2} textAnchor="middle" className="pd-label">Kids pool</text>
        </Fragment>
      )}

      {/* steps at the shallow end of the main pool */}
      {steps > 0 && Array.from({ length: Math.min(steps, 6) }, (_, i) => (
        <line key={`st-${i}`} x1={mx + 6 + i * 8} y1={y0 + 10} x2={mx + 6 + i * 8} y2={y0 + ph - 10} className="pd-step" />
      ))}

      {/* sit outs */}
      {sitRects.map(({ key, r }) => <rect key={`so-${key}`} x={r[0]} y={r[1]} width={r[2]} height={r[3]} className="pd-sitout" />)}

      {/* water descents along the far wall */}
      {descents > 0 && Array.from({ length: descents }, (_, i) => (
        <rect key={`wd-${i}`} x={mx + (pw / (descents + 1)) * (i + 1) - 10} y={y0 + ph - 9} width={20} height={9} className="pd-descent" />
      ))}

      {lightPts.map(([x, y], i) => <circle key={`l-${i}`} cx={x} cy={y} r={3.5} className="pd-light" />)}

      {/* dimensions */}
      <Dim x1={mx} y1={y0 + ph + 26} x2={mx + pw} y2={y0 + ph + 26} label={ftLabel(L)} tx={mx + pw / 2} ty={y0 + ph + 40} />
      <Dim x1={mx + pw + 24} y1={y0} x2={mx + pw + 24} y2={y0 + ph} label={ftLabel(W)} tx={mx + pw + 38} ty={y0 + ph / 2} rotate={-90} />
      {kids && <Dim x1={x0} y1={y0 - 18} x2={x0 + kw} y2={y0 - 18} label={`Kids ${ftLabel(KL)}`} tx={x0 + kw / 2} ty={y0 - 24} />}
      {sitRects.map(({ key, side, r }) => {
        // North and South labels sit above the sit out, as before; East and West labels go beside it,
        // inside the pool, so they stay clear of the width line
        const pos = side === 'East' ? { x: r[0] - 4, y: r[1] + r[3] / 2 + 3, anchor: 'end' }
          : side === 'West' ? { x: r[0] + r[2] + 4, y: r[1] + r[3] / 2 + 3, anchor: 'start' }
          : { x: r[0] + r[2] / 2, y: r[1] - 4, anchor: 'middle' };
        return (
          <text key={`sot-${key}`} x={pos.x} y={pos.y} textAnchor={pos.anchor} className="pd-note">
            {sitRects.length > 1 ? `Sit out ${key + 1}` : `Sit out ${side}`}
          </text>
        );
      })}
    </svg>
  );
}

export function PoolSideView({ p }) {
  const pool = p.pool, e = p.equipment;
  const L = Number(pool.lengthFt), D = Number(pool.depthFt);
  const kids = e.kids || null, kidsSeparate = kids?.type === 'separate';
  const KL = kids ? Number(kids.lengthFt) : 0, KD = kids ? Number(kids.heightFt) : 0;
  const descents = Number(e.waterDescents || 0), descFt = Number(e.waterDescentFt || 0);
  const totalL = L + (kidsSeparate ? KL : 0);
  const VW = 520, VH = 210, margin = 58;
  const sc = (VW - margin * 2) / totalL;
  const dd = Math.min(D * sc * 1.8, 120), kdd = kids ? Math.min(KD * sc * 1.8, dd) : dd;
  const top = 46, x0 = margin;
  const xe = x0 + totalL * sc;
  const bx = x0 + (kids ? KL * sc : 0);
  const profile = kids
    ? [[x0, top], [x0, top + kdd], [bx, top + kdd], [bx, top + dd], [xe, top + dd], [xe, top]]
    : [[x0, top], [x0, top + dd], [xe, top + dd], [xe, top]];
  const d = profile.map(([x, y], i) => `${i ? 'L' : 'M'}${x} ${y}`).join(' ') + ' Z';

  return (
    <svg className="pd-svg" viewBox={`0 0 ${VW} ${VH}`} role="img" aria-label={`Side view: ${ftLabel(D)} deep`}>
      <line x1={x0 - 10} y1={top} x2={xe + 10} y2={top} className="pd-water-line" />
      <path d={d} className="pd-section" />
      {kids && <line x1={bx} y1={top + kdd} x2={bx} y2={top + dd} className="pd-partition" />}
      {descents > 0 && descFt > 0 && (
        <g className="pd-note">
          <rect x={xe - 16} y={top + dd - descFt * sc * 1.8} width={14} height={descFt * sc * 1.8} className="pd-descent" />
          <text x={xe - 22} y={top + dd - descFt * sc * 1.8 / 2} textAnchor="end">{descents} × {ftLabel(descFt)} descent</text>
        </g>
      )}
      <Dim x1={x0} y1={top + dd + 26} x2={xe} y2={top + dd + 26} label={ftLabel(totalL)} tx={(x0 + xe) / 2} ty={top + dd + 40} />
      <Dim x1={xe + 26} y1={top} x2={xe + 26} y2={top + dd} label={`${ftLabel(D)} deep`} tx={xe + 40} ty={top + dd / 2} rotate={-90} />
      {kids && <text x={x0 + KL * sc / 2} y={top + kdd - 8} textAnchor="middle" className="pd-label">Kids {ftLabel(KD)}</text>}
    </svg>
  );
}

// Both drawings side by side, small enough to sit on the pool-at-a-glance page
export default function PoolDrawings({ p }) {
  return (
    <div className="pd-pair">
      <div className="pd-block">
        <small className="fp-label">TOP VIEW</small>
        <PoolTopView p={p} />
      </div>
      <div className="pd-block">
        <small className="fp-label">SIDE VIEW</small>
        <PoolSideView p={p} />
      </div>
    </div>
  );
}
