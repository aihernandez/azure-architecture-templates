import Link from "next/link";

export default function NotFound() {
  return (
    <section className="intro">
      <h1>Content unavailable</h1>
      <p>Open the report from the product and browser session where you saved it.</p>
      <Link href="/">Back to home</Link>
    </section>
  );
}
