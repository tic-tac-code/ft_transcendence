import { NavLink, Route, Routes } from 'react-router';
import { LiveTest } from './realtime/LiveTest';

const navLinkClass = ({ isActive }: { isActive: boolean }) =>
  [
    'rounded px-3 py-2 text-sm font-medium focus:outline-none focus-visible:ring-2 focus-visible:ring-indigo-500',
    isActive ? 'bg-indigo-600 text-white' : 'text-slate-700 hover:bg-slate-200',
  ].join(' ');

function Home() {
  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight">ft_transcendence</h1>
      <p className="mt-4 max-w-prose text-slate-700">
        The application foundation is running. Game, friends, and statistics features arrive in
        later modules.
      </p>
    </>
  );
}

function About() {
  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight">About</h1>
      <p className="mt-4 max-w-prose text-slate-700">
        A game-based web platform built for the 42 curriculum.
      </p>
    </>
  );
}

export function App() {
  return (
    <div className="flex min-h-screen flex-col bg-slate-50 text-slate-900">
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:absolute focus:left-2 focus:top-2 focus:rounded focus:bg-white focus:px-3 focus:py-2 focus:ring-2 focus:ring-indigo-500"
      >
        Skip to main content
      </a>
      <header className="border-b border-slate-200 bg-white">
        <div className="mx-auto flex max-w-5xl flex-col gap-2 px-4 py-3 sm:flex-row sm:items-center sm:justify-between">
          <span className="text-lg font-semibold">ft_transcendence</span>
          <nav aria-label="Main">
            <ul className="flex gap-2">
              <li>
                <NavLink to="/" end className={navLinkClass}>
                  Home
                </NavLink>
              </li>
              <li>
                <NavLink to="/about" className={navLinkClass}>
                  About
                </NavLink>
              </li>
            </ul>
          </nav>
        </div>
      </header>
      <main id="main" tabIndex={-1} className="mx-auto w-full max-w-5xl flex-1 px-4 py-8">
        <Routes>
          <Route path="/" element={<Home />} />
          <Route path="/about" element={<About />} />
          <Route path="/live-test" element={<LiveTest />} />
        </Routes>
      </main>
    </div>
  );
}
