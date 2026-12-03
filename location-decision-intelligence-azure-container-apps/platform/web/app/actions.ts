"use server";

import { randomUUID } from "node:crypto";
import { redirect } from "next/navigation";
import { isAvailable, portfolioRequest, readSession, saveSession } from "../lib/portfolio";
import type { Report } from "../lib/products";

export interface FormState {
  error: string | null;
  selectionError: boolean;
}

export async function createReport(product: string, _previous: FormState, form: FormData): Promise<FormState> {
  if (!isAvailable(product)) {
    return { error: "This product is unavailable here.", selectionError: false };
  }

  const candidateIds = form.getAll("candidate").filter((item): item is string => typeof item === "string");
  if (candidateIds.length < 2 || candidateIds.length > 3) {
    return { error: "Select two or three locations to compare.", selectionError: true };
  }

  const existingSession = await readSession();
  const session = existingSession ?? randomUUID();
  const scenario = form.get("scenario");
  let report: Report;
  try {
    const response = await portfolioRequest(product, "reports", session, { candidateIds, scenario });
    if (response.status === 400) {
      return { error: "Check your locations and scenario.", selectionError: true };
    }
    if (!response.ok) throw new Error(`Report service returned ${response.status}.`);
    report = await response.json() as Report;
  } catch {
    return { error: "We could not save the report. Try again.", selectionError: false };
  }

  if (!existingSession) await saveSession(session);
  redirect(`/${product}/resultados/${report.id}`);
}
