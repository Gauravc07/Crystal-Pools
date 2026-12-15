import { Link } from 'react-router-dom';
import { projectImage, useProjects } from '../lib/content';

/** The latest three projects that are shown on the website (published in admin). Updates by itself. */
export default function RecentProjects({ heading = 'Recent projects' }: { heading?: string }) {
  const projects = useProjects();
  if (!projects || projects.length === 0) return null;
  const latest = [...projects]
    .sort((a, b) => String(b.created_at ?? '').localeCompare(String(a.created_at ?? '')))
    .slice(0, 3);

  return (
    <section className="max-w-7xl mx-auto px-6 lg:px-12 py-16">
      <h2 className="text-3xl md:text-4xl font-display font-medium text-[#0a5c86] dark:text-white mb-10">{heading}</h2>
      <div className="grid gap-8 md:grid-cols-3">
        {latest.map(project => (
          <Link key={project.slug} to={`/projects/${project.slug}`} className="group block overflow-hidden rounded-2xl bg-white dark:bg-[#0B1A2A] shadow-lg border border-slate-200 dark:border-white/10">
            <div className="aspect-[4/3] overflow-hidden bg-slate-100 dark:bg-slate-800">
              {project.cover_image && (
                <img src={projectImage(project.cover_image) ?? ''} alt={project.name} loading="lazy" className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105" />
              )}
            </div>
            <div className="p-6">
              <p className="text-lg font-bold text-[#0a5c86] dark:text-white">{project.name}</p>
              {project.location && <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">{project.location}</p>}
            </div>
          </Link>
        ))}
      </div>
    </section>
  );
}
