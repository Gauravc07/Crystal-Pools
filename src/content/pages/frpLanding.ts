import { seoSection } from '../types';
import type { PageSchema } from '../types';

// Landing page for paid campaigns: /frp. Its copy is in src/pages/Frp.tsx (from the landing page brief).
// Only the SEO fields are editable in Admin; the rest of the page is built from the brief.
export const frpLandingPage = {
  id: 'frp-landing',
  label: 'FRP Landing Page',
  path: '/frp',
  group: 'Services',
  sections: [
    seoSection(
      'Readymade FRP Swimming Pools in Pune & India',
      'Readymade FRP pools up to 12 x 40 ft, installed in about 5 days. 10+ year leakage warranty, filtration and installation included. 5000+ pools since 2000.',
    ),
  ],
} satisfies PageSchema;
