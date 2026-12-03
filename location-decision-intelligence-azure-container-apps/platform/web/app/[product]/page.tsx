import { notFound } from "next/navigation";
import { isAvailable, portfolioRequest } from "../../lib/portfolio";
import type { Product } from "../../lib/products";
import { ComparisonForm } from "./comparison-form";

export default async function ProductPage({ params }: { params: Promise<{ product: string }> }) {
  const { product } = await params;
  if (!isAvailable(product)) notFound();

  const response = await portfolioRequest(product, "candidates");
  if (response.status === 404) notFound();
  if (!response.ok) throw new Error(`Catalog request returned ${response.status}.`);
  const catalog = await response.json() as Product;

  return (
    <article data-product={product}>
      <section className="intro">
        <h1>{catalog.name}</h1>
        <p>{catalog.description}</p>
      </section>
      <ComparisonForm catalog={catalog} />
    </article>
  );
}
