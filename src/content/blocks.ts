import type { PageSchema, Section } from './types';

// FAQ and content section blocks, added to every service and pool type page (see components/ContentBlocks.tsx).
export const contentBlockSections: Section[] = [
  {
    title: 'FAQ',
    fields: {
      'faq.items': {
        type: 'list', resizable: true,
        label: 'FAQ questions and answers',
        help: 'Add as many questions as you need. They appear below the page content.',
        item: {
          question: { type: 'text', label: 'Question' },
          answer: { type: 'text', label: 'Answer', multiline: true },
        },
        default: [],
      },
    },
  },
  {
    title: 'Content sections',
    fields: {
      'content.sections': {
        type: 'list', resizable: true,
        label: 'Content sections, in order',
        help: 'Each section has a heading, body text and an optional photo. Press Enter for a new line. Start a line with - for a bullet point.',
        item: {
          heading: { type: 'text', label: 'Heading (H2)' },
          body: { type: 'text', label: 'Body text', multiline: true },
          photo: { type: 'image', label: 'Photo (optional)' },
          alt: { type: 'text', label: 'Photo description (alt text)' },
        },
        default: [],
      },
    },
  },
];

/** Adds the FAQ and content section blocks to a page schema. */
export function withBlocks<T extends PageSchema>(schema: T): T {
  return { ...schema, sections: [...schema.sections, ...contentBlockSections] };
}
