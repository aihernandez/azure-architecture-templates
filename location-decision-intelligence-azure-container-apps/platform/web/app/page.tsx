import Link from "next/link";
import { redirect } from "next/navigation";
import { hostedProduct } from "../lib/portfolio";
import { products } from "../lib/products";

export default function Home() {
  const hosted = hostedProduct();
  if (hosted) redirect(`/${hosted}`);

  return (
    <>
      <section className="intro">
        <h1>Compare locations</h1>
        <p>Choose a product to review the evidence, save a comparison, and plan a site visit.</p>
      </section>
      <div className="cards">
        {Object.entries(products).map(([id, product]) => (
          <Link className="product-card" data-product={id} href={`/${id}`} key={id}>
            <strong>{product.name}</strong>
            <span>{product.description}</span>
            <span className="card-action">{product.action} <span aria-hidden="true">→</span></span>
          </Link>
        ))}
      </div>
    </>
  );
}
