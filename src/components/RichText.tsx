import { Fragment } from 'react';
import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';

// Text with links in the form [link text](/page-address) or [link text](https://...).
// Text without links is shown exactly as before.
const LINK = /\[([^\]]+)\]\(((?:\/|https?:\/\/)[^)\s]+)\)/g;
const linkClass = 'font-semibold text-[#0a5c86] dark:text-[#f9c80e] underline decoration-[#f9c80e] decoration-2 underline-offset-4 hover:opacity-80';

export default function RichText({ text }: { text: string }) {
  const parts: ReactNode[] = [];
  const pattern = new RegExp(LINK.source, 'g');
  let last = 0;
  let match: RegExpExecArray | null;
  let key = 0;
  while ((match = pattern.exec(text))) {
    if (match.index > last) parts.push(<Fragment key={key++}>{text.slice(last, match.index)}</Fragment>);
    const [, label, href] = match;
    parts.push(
      href.startsWith('/')
        ? <Link key={key++} to={href} className={linkClass}>{label}</Link>
        : <a key={key++} href={href} target="_blank" rel="noopener noreferrer" className={linkClass}>{label}</a>,
    );
    last = pattern.lastIndex;
  }
  if (last < text.length) parts.push(<Fragment key={key++}>{text.slice(last)}</Fragment>);
  return <>{parts}</>;
}
