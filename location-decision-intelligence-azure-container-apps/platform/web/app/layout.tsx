import type { Metadata } from "next";
import Link from "next/link";
import { hostedProduct } from "../lib/portfolio";
import { products } from "../lib/products";
import "./styles.css";

export const dynamic = "force-dynamic";
export const metadata: Metadata = {
  title: { default: "Location Decision Intelligence", template: "%s · Location Decision Intelligence" },
  description: "Compare homes, commercial spaces, and investment properties using synthetic evidence.",
};

export default function Layout({ children }: { children: React.ReactNode }) {
  const hosted = hostedProduct();
  return (
    <html lang="en">
      <body>
        <a className="skip-link" href="#main-content">Skip to content</a>
        <header className="site-header">
          <div className="frame bar">
            <Link className="brand" href="/">Location Decision Intelligence</Link>
            <nav aria-label="Products">
              {Object.entries(products).filter(([id]) => hosted === null || hosted === id).map(([id, product]) => (
                <Link href={`/${id}`} key={id}>{product.name}</Link>
              ))}
            </nav>
          </div>
        </header>
        <main className="frame" id="main-content">{children}</main>
        <footer className="frame footer">Synthetic demonstration data · Mexico</footer>
      </body>
    </html>
  );
}
