"use client";

import { useActionState, useEffect, useRef, useState } from "react";
import { createReport, type FormState } from "../actions";
import type { Product } from "../../lib/products";

export function ComparisonForm({ catalog }: { catalog: Product }) {
  const [state, action, pending] = useActionState<FormState, FormData>(createReport.bind(null, catalog.id), {
    error: null,
    selectionError: false,
  });
  const [chosen, setChosen] = useState(catalog.candidates.slice(0, 2).map(({ id }) => id));
  const [scenario, setScenario] = useState(catalog.scenarios[0].id);
  const errorRef = useRef<HTMLParagraphElement>(null);
  useEffect(() => {
    if (state.error) errorRef.current?.focus();
  }, [state]);

  function changeSelection(id: string, checked: boolean) {
    setChosen((items) => checked ? [...items, id] : items.filter((item) => item !== id));
  }

  return (
    <form action={action}>
      <fieldset>
        <legend>Locations</legend>
        <p className="hint" id="selection-hint">Select two or three locations.</p>
        <div className="cards">
          {catalog.candidates.map((candidate) => (
            <label className="choice" key={candidate.id}>
              <input
                type="checkbox"
                name="candidate"
                value={candidate.id}
                checked={chosen.includes(candidate.id)}
                onChange={(event) => changeSelection(candidate.id, event.currentTarget.checked)}
                aria-describedby="selection-hint"
                aria-invalid={state.selectionError && chosen.length < 2}
              />
              <span><strong>{candidate.name}</strong><span>{candidate.description}</span></span>
            </label>
          ))}
        </div>
      </fieldset>
      <fieldset>
        <legend>Scenario</legend>
        <div className="scenario-list">
          {catalog.scenarios.map((item) => (
            <label key={item.id}>
              <input
                type="radio" name="scenario" value={item.id} checked={scenario === item.id}
                onChange={() => setScenario(item.id)} required
              />
              {item.name}
              {item.vacancyRate === null ? "" : ` · ${item.vacancyRate * 100}% de vacancia`}
            </label>
          ))}
        </div>
      </fieldset>
      {state.error && <p className="error" role="alert" tabIndex={-1} ref={errorRef}>{state.error}</p>}
      <button type="submit" disabled={pending}>{pending ? "Saving…" : "Compare and save"}</button>
    </form>
  );
}
