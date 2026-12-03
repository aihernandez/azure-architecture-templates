export const products = {
  micasa: { name: "MiCasa", action: "Compare homes", description: "Compare price, travel, and everyday amenities." },
  minegocio: { name: "MiNegocio", action: "Compare commercial spaces", description: "Compare rent, foot traffic, and competition." },
  miinversion: { name: "MiInversion", action: "Assess properties", description: "Compare operating income and yield by scenario." },
} as const;

export type ProductId = keyof typeof products;

export function isProduct(value: string): value is ProductId {
  return Object.hasOwn(products, value);
}

export interface Metric {
  id: string;
  name: string;
  unit: string;
  evidence: string;
}

export interface Candidate {
  id: string;
  name: string;
  description: string;
  values: Record<string, number | null>;
}

export interface Scenario {
  id: string;
  name: string;
  vacancyRate: number | null;
}

export interface Product {
  id: ProductId;
  name: string;
  description: string;
  metrics: Metric[];
  candidates: Candidate[];
  scenarios: Scenario[];
  visitChecks: string[];
}

export interface Report {
  id: string;
  product: ProductId;
  evidenceVersion: string;
  createdAt: string;
  scenario: Scenario;
  metrics: Metric[];
  candidates: Candidate[];
  visitChecks: string[];
}
