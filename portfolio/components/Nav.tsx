import Link from "next/link";
import { site } from "@/lib/content";
import ThemeToggle from "./ThemeToggle";

export default function Nav() {
  return (
    <header className="nav">
      <div className="wrap-wide nav-inner">
        <Link href="https://kosmiha.eu/" className="prompt">
          <span className="at">~/</span>miha-kos
        </Link>
        <nav className="nav-links" aria-label="Primary">
          <Link href={site.photographyUrl}>photography</Link>
          <Link href={site.exchangeUrl}>korea-exchange</Link>
          <Link href="https://kosmiha.eu/">portfolio</Link>
          <ThemeToggle />
        </nav>
      </div>
    </header>
  );
}
