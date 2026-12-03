"use client";

export default function ErrorPage({ reset }: { reset: () => void }) {
  return (
    <section className="intro">
      <h1>Service temporarily unavailable</h1>
      <p>Make sure the analysis service is running, then try again.</p>
      <button type="button" onClick={reset}>Try again</button>
    </section>
  );
}
