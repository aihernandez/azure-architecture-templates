import Link from "next/link";
import { notFound } from "next/navigation";
import { isAvailable, portfolioRequest, readSession } from "../../../../lib/portfolio";
import { products, type Report } from "../../../../lib/products";

const money = new Intl.NumberFormat("en-US", { style: "currency", currency: "MXN", maximumFractionDigits: 0 });
const number = new Intl.NumberFormat("en-US", { maximumFractionDigits: 2 });
const date = new Intl.DateTimeFormat("en-US", { dateStyle: "medium", timeStyle: "short", timeZone: "UTC" });
const reportId = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/;

function displayValue(value: number | null | undefined, unit: string) {
  if (value == null) return "No data";
  if (unit.startsWith("MXN")) return `${money.format(value)} ${unit}`;
  return `${number.format(value)} ${unit}`;
}

export default async function ReportPage({ params }: { params: Promise<{ product: string; id: string }> }) {
  const { product, id } = await params;
  if (!isAvailable(product) || !reportId.test(id)) notFound();
  const session = await readSession();
  if (!session) notFound();

  const response = await portfolioRequest(product, `reports/${id}`, session);
  if (response.status === 404) notFound();
  if (!response.ok) throw new Error(`Report request returned ${response.status}.`);
  const report = await response.json() as Report;

  return (
    <article data-product={product}>
      <section className="intro">
        <Link href={`/${product}`}>← {products[product].name}</Link>
        <h1>Location comparison</h1>
        <p>{report.scenario.name} · {date.format(new Date(report.createdAt))} UTC · {report.evidenceVersion}</p>
        {report.scenario.vacancyRate !== null && <p>Vacancy assumption: {number.format(report.scenario.vacancyRate * 100)}%.</p>}
      </section>
      <div className="table-wrap" tabIndex={0} role="region" aria-labelledby="report-caption">
        <table>
          <caption id="report-caption">Comparable metrics</caption>
          <thead>
            <tr><th scope="col">Metric</th>{report.candidates.map((item) => <th scope="col" key={item.id}>{item.name}</th>)}</tr>
          </thead>
          <tbody>
            {report.metrics.map((metric) => (
              <tr key={metric.id}>
                <th scope="row">{metric.name}</th>
                {report.candidates.map((item) => <td key={item.id}>{displayValue(item.values[metric.id], metric.unit)}</td>)}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <div className="report-sections">
        <section>
          <h2>Evidence and method</h2>
          <dl>
            {report.metrics.map((item) => (
              <div key={item.id}><dt>{item.name}</dt><dd>{item.evidence}</dd></div>
            ))}
          </dl>
        </section>
        <section>
          <h2>What to check on site</h2>
          <ol>{report.visitChecks.map((item) => <li key={item}>{item}</li>)}</ol>
        </section>
      </div>
    </article>
  );
}
