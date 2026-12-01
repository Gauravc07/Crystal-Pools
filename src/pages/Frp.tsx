import { useEffect, useState, type FormEvent } from 'react';
import { usePageMeta } from '../hooks/usePageMeta';
import { supabase } from '../lib/supabase';
import { getAttribution } from '../lib/attribution';
import { useSiteSettings } from '../lib/siteSettings';
import { IMAGES } from '../config/images';
import { responsive } from '../lib/responsiveImage';

// Landing page for readymade FRP pools (landing page brief, Dec 2026).
// Business claims come from the brief: confirm the warranty, pricing bands and technical claims before launch.

type Track = (event: string, params: Record<string, string>) => void;
const track: Track = (event, params) => {
  const w = window as unknown as { gtag?: (...args: unknown[]) => void };
  w.gtag?.('event', event, params);
};

const PROPERTY_TYPES = ['Villa / Bungalow', 'Farmhouse', 'Hotel / Resort', 'Architectural / Development project', 'Other'];
const TIMELINES = ['Within 1 month', 'Within 3 months', 'Within 6 months', 'Currently exploring'];
const BUDGETS = ['Below ₹5 lakh', '₹5–10 lakh', '₹10–20 lakh', '₹20 lakh+', 'Not finalised'];

const SECTIONS = [
  { id: 'designs', label: 'Designs' },
  { id: 'projects', label: 'Projects' },
  { id: 'process', label: 'Process' },
  { id: 'faqs', label: 'FAQs' },
];

const PERSONAS = [
  { title: 'Villa & Farmhouse Owners', text: 'Create a private luxury retreat without prolonged construction.', image: IMAGES.services.readymadeAdvantages[0], cta: 'Find the Right Pool for Your Property', id: 'persona' },
  { title: 'Hotels & Resorts', text: 'Enhance guest experience with a pool ready in a short timeline.', image: IMAGES.services.readymadeAdvantages[1], cta: 'Find the Right Pool for Your Property', id: 'persona' },
  { title: 'Architects & Developers', text: 'Integrate a pre-engineered pool with predictable timelines and technical support.', image: IMAGES.services.readymadeAdvantages[2], cta: 'Find the Right Pool for Your Property', id: 'persona' },
];

const BENEFITS = [
  { title: 'Faster installation (~5 days)', text: 'Approximately 5 days of installation once the site is ready and the shell is unloaded.' },
  { title: 'Factory manufactured', text: 'A one-piece FRP shell made in a factory, with no shuttering or curing on site.' },
  { title: 'Custom designs & finishes', text: 'Choose the size, depth, steps, benches, lighting and colour, including tile-print finishes.' },
  { title: 'Lower maintenance', text: 'A smooth, non-porous surface that can reduce cleaning and chemical needs.' },
  { title: 'Owner training', text: 'We train your staff on routine care and filter servicing.' },
  { title: 'After-sales service', text: 'An optional Annual Servicing Contract (ASC) for ongoing care.' },
];

const COMPARE = [
  ['Construction', 'Factory-made one-piece shell', 'Constructed on site'],
  ['On-site installation', 'Approx. 5 days*', 'Project-dependent'],
  ['Shuttering / curing', 'Not required for the shell on site', 'Typically required'],
  ['Surface', 'Smooth, non-porous FRP', 'Dependent on finish'],
  ['Size', 'Up to 12 × 40 ft', 'Greater size flexibility'],
  ['Customisation', 'Within the manufacturing range', 'Greater structural flexibility'],
];

const PROCESS = [
  ['Consultation', 'Understand property type, location, space, requirements and budget.'],
  ['Site feasibility', 'Review access, site, soil, water table and structural requirements.'],
  ['Design & quote', 'Confirm dimensions, depth, finish, filtration and an itemised scope.'],
  ['Manufacturing', '28 working days for the shell; site preparation runs in parallel.'],
  ['Installation', 'Approx. 5 days after site readiness and unloading; filtration commissioning.'],
  ['Handover & support', 'Owner-operator training, routine upkeep guidance and optional ASC.'],
];

const SCOPE_US = ['FRP shell manufacturing', 'Shell installation', 'Filtration supply and commissioning', 'Owner-operator training', 'Optional Annual Servicing Contract'];
const SCOPE_CLIENT = ['Excavation and civil work', 'Transport to site', 'Unloading / lifting arrangements', 'Structural consultant where required', 'Other site work specified in the quote'];

const FAQS = [
  ['Will a pool fit my plot or terrace?', 'One-piece FRP shells are available up to 12 × 40 ft. For a terrace, your structural engineer must assess the loading; we supply the shell weight data.'],
  ['Will it take too long or complicate construction?', 'The shell is manufactured in 28 working days while site work goes on. Installation takes approximately 5 days after unloading and site readiness. There is no on-site shell shuttering, curing or waterproofing work.'],
  ['Can the design and finish suit my property?', 'Choose available sizes, depths, finishes and colours, including tile-print finishes. Surrounds and decking can be coordinated with your architect.'],
  ['Who handles delivery, installation and filtration?', 'We manufacture and install the shell, and supply and commission the filtration. Transport and unloading are in your scope, and we give you the shell size and weight to plan them.'],
  ['What about maintenance and running costs?', 'FRP has a smooth, non-porous surface that can reduce cleaning and chemical needs compared with tiled pools. Actual use depends on use, water quality and operation. Owner training covers routine care; an ASC is available.'],
  ['How do I know the final cost before committing?', 'An itemised quotation sets out the scope and price. Excavation, civil work, transport and unloading are identified as your responsibilities from the start.'],
  ['What is the largest size?', 'Up to 12 × 40 ft. For larger pools we recommend RCC.'],
  ['Can a readymade pool go on a terrace?', 'Yes, once your structural engineer approves the load. We give them the weight data.'],
];

const AREAS = ['Pune', 'Kolhapur', 'Nashik', 'Sindhudurg', 'Goa', 'Karnataka', 'Udaipur'];

type Form = { propertyType: string; location: string; timeline: string; budget: string; name: string; email: string; phone: string; requirements: string; consent: boolean };
const EMPTY: Form = { propertyType: '', location: '', timeline: '', budget: '', name: '', email: '', phone: '', requirements: '', consent: false };

export default function Frp() {
  usePageMeta(
    'Readymade FRP Swimming Pools in Pune & India | Crystal Pools',
    'Readymade FRP pools up to 12 x 40 ft, installed in about 5 days. 10+ year leakage warranty, filtration and installation included. 5000+ pools since 2000.',
    IMAGES.services.readymadeHero,
  );
  const settings = useSiteSettings();
  const whatsapp = `https://wa.me/${settings.whatsapp.replace(/\D/g, '')}`;
  const tel = `tel:${settings.phone.replace(/\s/g, '')}`;

  const [open, setOpen] = useState(false);
  const [source, setSource] = useState('hero');
  const [step, setStep] = useState<1 | 2>(1);
  const [form, setForm] = useState<Form>(EMPTY);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [status, setStatus] = useState<'idle' | 'saving' | 'done' | 'error'>('idle');
  const [sent, setSent] = useState(false);

  // Escape closes the form
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    window.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => { window.removeEventListener('keydown', onKey); document.body.style.overflow = ''; };
  }, [open]);

  const openForm = (cta: string) => {
    setSource(cta);
    track('cta_click', { cta_id: cta, page_path: window.location.pathname });
    if (!sent) track('form_start', { cta_id: cta });
    setOpen(true);
  };

  const set = <K extends keyof Form>(k: K, v: Form[K]) => setForm(f => ({ ...f, [k]: v }));

  const validateStep1 = () => {
    const e: Record<string, string> = {};
    if (!form.propertyType) e.propertyType = 'Choose your property type.';
    if (form.location.trim().length < 2) e.location = 'Enter your city or district.';
    if (!form.timeline) e.timeline = 'Choose an installation timeline.';
    setErrors(e);
    return Object.keys(e).length === 0;
  };

  const validateStep2 = () => {
    const e: Record<string, string> = {};
    if (!form.budget) e.budget = 'Choose an estimated budget.';
    if (form.name.trim().length < 2) e.name = 'Enter your full name.';
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(form.email.trim())) e.email = 'Enter a valid email address.';
    if (form.phone.replace(/\D/g, '').length < 10) e.phone = 'Enter a 10-digit mobile number.';
    if (!form.consent) e.consent = 'Please tick to agree to WhatsApp and email follow-up, or you can call us instead.';
    setErrors(e);
    return Object.keys(e).length === 0;
  };

  async function submit(ev: FormEvent) {
    ev.preventDefault();
    if (!validateStep2() || status === 'saving') return;
    setStatus('saving');
    const message = [
      `Project location: ${form.location.trim()}`,
      `Installation timeline: ${form.timeline}`,
      `Estimated budget: ${form.budget}`,
      `WhatsApp and email follow-up agreed: yes`,
      `Source: ${source}`,
      form.requirements.trim() ? `Requirements: ${form.requirements.trim()}` : '',
    ].filter(Boolean).join('\n');
    const lead = {
      name: form.name.trim(),
      email: form.email.trim(),
      phone: form.phone.trim(),
      project_type: form.propertyType,
      message,
      source_page: window.location.pathname,
    };
    try {
      let { error } = await supabase.from('leads').insert({ ...lead, ...getAttribution() });
      if (error) ({ error } = await supabase.from('leads').insert(lead));   // never lose an enquiry over tracking
      if (error) throw error;
      track('generate_lead', { cta_id: source, project_type: form.propertyType });
      setStatus('done');
      setSent(true);
      setForm(EMPTY);
    } catch {
      setStatus('error');
    }
  }

  const inputCls = 'w-full rounded-md border border-slate-300 bg-white px-3 py-3 text-[#202124] focus:outline-none focus:ring-2 focus:ring-[#007D89]';
  const btn = 'inline-flex items-center justify-center rounded-md bg-[#007D89] px-7 py-4 font-semibold tracking-wide text-white hover:bg-[#006a75] transition-colors';

  return (
    <div className="bg-[#F5F4EF] text-[#202124] w-full pb-24 md:pb-0">
      {/* Sticky header */}
      <header className="sticky top-0 z-40 bg-[#102E3A] text-white shadow-md">
        <div className="mx-auto flex max-w-[1200px] items-center justify-between gap-4 px-5 py-3">
          <a href="/" className="flex items-center gap-3 font-bold">
            <img src="/logo.png" alt="Crystal Pools" className="h-9 w-auto bg-white rounded p-0.5" />
            <span className="hidden sm:inline">Crystal Pools</span>
          </a>
          <nav className="hidden md:flex gap-6 text-sm">
            {SECTIONS.map(s => <a key={s.id} href={`#${s.id}`} className="hover:text-[#7fd6de]">{s.label}</a>)}
          </nav>
          <button id="cta-header" onClick={() => openForm('header')} className="rounded-md bg-[#007D89] px-4 py-2 text-sm font-semibold hover:bg-[#006a75]">
            Request a Quote
          </button>
        </div>
      </header>

      {/* 1. Attention: hero */}
      <section className="relative overflow-hidden bg-[#102E3A] text-white">
        <img src={IMAGES.services.readymadeHero} {...responsive(IMAGES.services.readymadeHero)} alt="A premium readymade FRP swimming pool at a property" className="absolute inset-0 h-full w-full object-cover opacity-45" />
        <div className="absolute inset-0 bg-gradient-to-r from-[#102E3A] via-[#102E3A]/70 to-transparent" />
        <div className="relative mx-auto max-w-[1200px] px-5 py-20 md:py-32">
          <p className="text-sm font-semibold uppercase tracking-[0.2em] text-[#7fd6de]">For Villa, Farmhouse & Hospitality Property Owners</p>
          <h1 className="mt-4 max-w-3xl font-display text-4xl leading-tight md:text-6xl">
            Your Dream Swimming Pool. <span className="text-[#7fd6de]">Without Months of On-Site Construction.</span>
          </h1>
          <p className="mt-6 max-w-2xl text-lg text-white/90">
            Customised, factory-manufactured FRP swimming pools with approximately 5 days of on-site installation after site readiness and unloading.
          </p>
          <button id="cta-hero" onClick={() => openForm('hero')} className={`${btn} mt-8 text-lg`}>Get a Custom Pool Quote</button>
          <ul className="mt-10 grid gap-4 text-sm sm:grid-cols-3">
            <li className="rounded-md bg-white/10 px-4 py-3"><strong className="block text-xl text-white">28 working days</strong> shell manufacturing</li>
            <li className="rounded-md bg-white/10 px-4 py-3"><strong className="block text-xl text-white">Approx. 5 days</strong> installation*</li>
            <li className="rounded-md bg-white/10 px-4 py-3"><strong className="block text-xl text-white">Up to 12 × 40 ft</strong> custom sizes</li>
          </ul>
          <p className="mt-4 text-xs text-white/70">*After site readiness and unloading. Manufacturing, transport and civil works are separate stages.</p>
        </div>
      </section>

      {/* 3. Persona identification */}
      <section className="mx-auto max-w-[1200px] px-5 py-20">
        <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">Designed for Your Project</h2>
        <div className="mt-12 grid gap-8 md:grid-cols-3">
          {PERSONAS.map(p => (
            <div key={p.title} className="overflow-hidden rounded-lg bg-white shadow-sm">
              <img src={p.image} {...responsive(p.image)} alt={p.title} className="h-52 w-full object-cover" loading="lazy" />
              <div className="p-6">
                <h3 className="text-xl font-semibold text-[#102E3A]">{p.title}</h3>
                <p className="mt-2 text-slate-600">{p.text}</p>
                <button id={`persona-${p.title.split(' ')[0].toLowerCase()}`} onClick={() => openForm(p.id)} className="mt-4 text-[#007D89] font-semibold hover:underline">{p.cta} →</button>
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* 4. Education: benefits */}
      <section id="benefits" className="bg-white py-20">
        <div className="mx-auto max-w-[1200px] px-5">
          <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">Why building a swimming pool does not have to be complicated</h2>
          <div className="mt-12 grid gap-6 sm:grid-cols-2 lg:grid-cols-3">
            {BENEFITS.map(b => (
              <div key={b.title} className="rounded-lg border border-slate-200 p-6">
                <h3 className="text-lg font-semibold text-[#007D89]">{b.title}</h3>
                <p className="mt-2 text-slate-600">{b.text}</p>
              </div>
            ))}
          </div>
          <div className="mt-10 text-center">
            <button id="cta-benefits" onClick={() => openForm('benefits')} className={btn}>Explore Your Pool Options</button>
          </div>
        </div>
      </section>

      {/* 5. Solution awareness: FRP vs RCC */}
      <section id="comparison" className="mx-auto max-w-[1200px] px-5 py-20">
        <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">Readymade FRP vs conventional RCC</h2>
        <div className="mt-10 overflow-x-auto rounded-lg bg-white shadow-sm">
          <table className="w-full min-w-[560px] text-left text-sm md:text-base">
            <thead className="bg-[#102E3A] text-white">
              <tr><th className="px-4 py-3">Parameter</th><th className="px-4 py-3">Readymade FRP</th><th className="px-4 py-3">Conventional RCC</th></tr>
            </thead>
            <tbody>
              {COMPARE.map((row, i) => (
                <tr key={row[0]} className={i % 2 ? 'bg-[#F5F4EF]' : ''}>
                  <th className="px-4 py-3 font-semibold text-[#102E3A]">{row[0]}</th>
                  <td className="px-4 py-3">{row[1]}</td>
                  <td className="px-4 py-3">{row[2]}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <p className="mt-4 text-sm text-slate-600">*After site readiness and unloading. Civil work, transport and manufacturing are additional stages. FRP is not suitable for every project: larger or technically unsuitable sites may need RCC.</p>
        <div className="mt-8 text-center">
          <button id="cta-comparison" onClick={() => openForm('comparison')} className={btn}>Find Out Which Pool Suits Your Property</button>
        </div>
      </section>

      {/* 6. Desire: gallery */}
      <section id="designs" className="bg-[#102E3A] py-20 text-white">
        <div className="mx-auto max-w-[1200px] px-5">
          <h2 className="text-center font-display text-3xl md:text-4xl">Explore pool designs and finishes</h2>
          <p className="mx-auto mt-4 max-w-2xl text-center text-white/80">Rectangular and full-size pools, depth profiles, built-in steps and benches, colours, tile-print finishes and lighting.</p>
          <div className="mt-12 grid grid-cols-2 gap-4 md:grid-cols-4">
            {[IMAGES.services.readymadeHero, ...IMAGES.services.readymadeAdvantages].slice(0, 4).map((src, i) => (
              <img key={src} src={src} {...responsive(src)} alt={`Readymade FRP pool design ${i + 1}`} className="h-44 w-full rounded-md object-cover md:h-56" loading="lazy" />
            ))}
          </div>
          <div className="mt-10 text-center">
            <button id="cta-gallery" onClick={() => openForm('gallery')} className={btn}>Get a Quote for Your Preferred Design</button>
          </div>
        </div>
      </section>

      {/* 8. Real projects: shown once we have verified case studies */}
      <section id="projects" className="mx-auto max-w-[1200px] px-5 py-20 text-center">
        <h2 className="font-display text-3xl md:text-4xl text-[#102E3A]">Featured case studies</h2>
        <p className="mx-auto mt-4 max-w-2xl text-slate-600">Verified project case studies will appear here, with the property type, the site, the installation timeline and the completed photos.</p>
        <div className="mt-8">
          <button id="cta-case-studies" onClick={() => openForm('case_studies')} className={btn}>Plan a Similar Pool</button>
        </div>
      </section>

      {/* 10. Decision: process */}
      <section id="process" className="bg-white py-20">
        <div className="mx-auto max-w-[1200px] px-5">
          <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">From enquiry to a finished pool</h2>
          <ol className="mt-12 grid gap-6 md:grid-cols-3">
            {PROCESS.map(([t, d], i) => (
              <li key={t} className="rounded-lg border border-slate-200 p-6">
                <span className="text-sm font-bold text-[#007D89]">{String(i + 1).padStart(2, '0')}</span>
                <h3 className="mt-1 text-lg font-semibold text-[#102E3A]">{t}</h3>
                <p className="mt-2 text-slate-600">{d}</p>
              </li>
            ))}
          </ol>
          <div className="mt-10 text-center">
            <button id="cta-process" onClick={() => openForm('process')} className={btn}>Start Planning Your Pool</button>
          </div>
        </div>
      </section>

      {/* 11. Objection handling: scope */}
      <section id="scope" className="mx-auto max-w-[1200px] px-5 py-20">
        <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">Scope of work: clearly defined</h2>
        <div className="mt-12 grid gap-6 md:grid-cols-2">
          <div className="rounded-lg bg-white p-6 shadow-sm">
            <h3 className="text-lg font-semibold text-[#007D89]">Crystal Pools' scope</h3>
            <ul className="mt-4 space-y-2">{SCOPE_US.map(s => <li key={s}>✓ {s}</li>)}</ul>
          </div>
          <div className="rounded-lg bg-white p-6 shadow-sm">
            <h3 className="text-lg font-semibold text-[#102E3A]">Your scope</h3>
            <ul className="mt-4 space-y-2">{SCOPE_CLIENT.map(s => <li key={s}>• {s}</li>)}</ul>
          </div>
        </div>
        <p className="mt-6 text-sm text-slate-600">We provide shell dimensions and weights for transport, unloading and structural planning, and confirm plumbing and electrical requirements early. Exact responsibilities are stated in the quotation.</p>
      </section>

      {/* FAQs */}
      <section id="faqs" className="bg-white py-20">
        <div className="mx-auto max-w-[900px] px-5">
          <h2 className="text-center font-display text-3xl md:text-4xl text-[#102E3A]">Frequently asked questions</h2>
          <div className="mt-10 divide-y divide-slate-200 rounded-lg border border-slate-200">
            {FAQS.map(([q, a]) => (
              <details key={q} className="group p-5">
                <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold text-[#102E3A]">
                  {q}<span className="text-[#007D89] transition-transform group-open:rotate-45">+</span>
                </summary>
                <p className="mt-3 text-slate-600">{a}</p>
              </details>
            ))}
          </div>
          <div className="mt-10 text-center">
            <button id="cta-faq" onClick={() => openForm('faq_scope')} className={btn}>Discuss Your Requirements</button>
          </div>
        </div>
      </section>

      {/* Service areas */}
      <section className="mx-auto max-w-[1200px] px-5 py-16 text-center">
        <h2 className="font-display text-2xl text-[#102E3A]">Our branches and service areas</h2>
        <p className="mt-4 text-lg text-slate-700">{AREAS.join('  ·  ')}</p>
      </section>

      {/* 15. Final CTA */}
      <section className="bg-[#102E3A] py-24 text-center text-white">
        <h2 className="font-display text-3xl md:text-5xl">Ready to Plan Your Swimming Pool?</h2>
        <p className="mx-auto mt-4 max-w-xl text-white/85">Tell us about your property, requirements and project timeline.</p>
        <div className="mt-8 flex flex-wrap justify-center gap-4">
          <button id="cta-final" onClick={() => openForm('final')} className={btn}>Get Your Custom Pool Quote</button>
          <a href={whatsapp} target="_blank" rel="noopener noreferrer" onClick={() => track('cta_click', { cta_id: 'final_whatsapp', page_path: '/frp' })} className="rounded-md border border-white px-7 py-4 font-semibold">WhatsApp us</a>
          <a href={tel} className="rounded-md border border-white px-7 py-4 font-semibold">Call us</a>
        </div>
      </section>

      {/* Sticky mobile CTA (hidden while the form is open) */}
      {!open && (
        <div className="fixed inset-x-0 bottom-0 z-40 p-3 md:hidden">
          <button id="cta-mobile-sticky" onClick={() => openForm('mobile_sticky')} className="w-full rounded-md bg-[#007D89] py-4 font-semibold text-white shadow-lg">Get a Quote</button>
        </div>
      )}

      {/* Two-step lead form */}
      {open && (
        <div role="dialog" aria-modal="true" aria-label="Get your custom quote" className="fixed inset-0 z-50 flex items-end justify-center bg-black/60 p-0 sm:items-center sm:p-4" onClick={e => { if (e.target === e.currentTarget) setOpen(false); }}>
          <div className="max-h-[92vh] w-full overflow-y-auto rounded-t-2xl bg-white p-6 sm:max-w-lg sm:rounded-2xl">
            <div className="mb-4 flex items-center justify-between">
              <span className="text-sm font-semibold text-[#007D89]">{sent ? 'Thank you' : `Step ${step} of 2`}</span>
              <button aria-label="Close" onClick={() => setOpen(false)} className="text-2xl leading-none text-slate-500">×</button>
            </div>
            {!sent && <div className="mb-6 h-1.5 w-full rounded bg-slate-200"><div className="h-1.5 rounded bg-[#007D89] transition-all" style={{ width: step === 1 ? '50%' : '100%' }} /></div>}

            {sent ? (
              <div className="py-6 text-center">
                <h3 className="font-display text-2xl text-[#102E3A]">Your enquiry has been received.</h3>
                <p className="mt-3 text-slate-600">Our pool specialist will be in touch to discuss your project.</p>
                <button onClick={() => { setSent(false); setStep(1); setOpen(false); }} className={`${btn} mt-6`}>Close</button>
              </div>
            ) : step === 1 ? (
              <div className="space-y-4">
                <h3 className="font-display text-2xl text-[#102E3A]">Tell us about your project</h3>
                <fieldset>
                  <legend className="mb-2 text-sm font-semibold">Property type</legend>
                  <div className="grid gap-2">
                    {PROPERTY_TYPES.map(p => (
                      <label key={p} className="flex items-center gap-3 rounded-md border border-slate-300 px-3 py-2">
                        <input type="radio" name="propertyType" checked={form.propertyType === p} onChange={() => set('propertyType', p)} /> {p}
                      </label>
                    ))}
                  </div>
                  {errors.propertyType && <p role="alert" className="mt-1 text-sm text-red-600">{errors.propertyType}</p>}
                </fieldset>
                <label className="block text-sm font-semibold">Project location (city / district)
                  <input className={`${inputCls} mt-1`} value={form.location} onChange={e => set('location', e.target.value)} />
                  {errors.location && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.location}</p>}
                </label>
                <label className="block text-sm font-semibold">Installation timeline
                  <select className={`${inputCls} mt-1`} value={form.timeline} onChange={e => set('timeline', e.target.value)}>
                    <option value="">Choose…</option>
                    {TIMELINES.map(t => <option key={t}>{t}</option>)}
                  </select>
                  {errors.timeline && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.timeline}</p>}
                </label>
                <button onClick={() => { if (validateStep1()) setStep(2); }} className={`${btn} w-full`}>Continue →</button>
              </div>
            ) : (
              <form onSubmit={submit} className="space-y-4" noValidate>
                <button type="button" onClick={() => setStep(1)} className="text-sm text-[#007D89] underline">← Back</button>
                <h3 className="font-display text-2xl text-[#102E3A]">Get your custom quote</h3>
                <label className="block text-sm font-semibold">Estimated pool budget
                  <select className={`${inputCls} mt-1`} value={form.budget} onChange={e => set('budget', e.target.value)}>
                    <option value="">Choose…</option>
                    {BUDGETS.map(b => <option key={b}>{b}</option>)}
                  </select>
                  {errors.budget && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.budget}</p>}
                </label>
                <label className="block text-sm font-semibold">Full name
                  <input className={`${inputCls} mt-1`} value={form.name} onChange={e => set('name', e.target.value)} autoComplete="name" />
                  {errors.name && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.name}</p>}
                </label>
                <label className="block text-sm font-semibold">Email
                  <input type="email" className={`${inputCls} mt-1`} value={form.email} onChange={e => set('email', e.target.value)} autoComplete="email" />
                  {errors.email && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.email}</p>}
                </label>
                <label className="block text-sm font-semibold">WhatsApp / mobile number
                  <input type="tel" className={`${inputCls} mt-1`} value={form.phone} onChange={e => set('phone', e.target.value)} autoComplete="tel" placeholder="+91" />
                  {errors.phone && <p role="alert" className="mt-1 text-sm font-normal text-red-600">{errors.phone}</p>}
                </label>
                <label className="block text-sm font-semibold">Additional requirements (optional)
                  <textarea rows={3} className={`${inputCls} mt-1`} value={form.requirements} onChange={e => set('requirements', e.target.value)} placeholder="Pool size, available space, finish or special requirements" />
                </label>
                <label className="flex items-start gap-3 text-sm">
                  <input type="checkbox" className="mt-1" checked={form.consent} onChange={e => set('consent', e.target.checked)} />
                  <span>I agree that Crystal Pools may contact me by WhatsApp and email about my enquiry. Your details are used only to respond to this enquiry.</span>
                </label>
                {errors.consent && <p role="alert" className="text-sm text-red-600">{errors.consent}</p>}
                {status === 'error' && <p role="alert" className="text-sm text-red-600">We could not send your enquiry. Please try again, or call us on {settings.phone}.</p>}
                <button type="submit" disabled={status === 'saving'} className={`${btn} w-full disabled:opacity-60`}>{status === 'saving' ? 'Sending…' : 'Request My Custom Quote'}</button>
              </form>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
