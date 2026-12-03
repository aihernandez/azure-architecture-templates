import "server-only";
import { cookies } from "next/headers";
import { isProduct, ProductId } from "./products";

export function hostedProduct(): ProductId | null {
  const product = process.env.LDI_PRODUCT;
  if (!product) return null;
  if (isProduct(product)) return product;
  throw new Error("LDI_PRODUCT must identify one of the three portfolio products.");
}

export function isAvailable(product: string): product is ProductId {
  const hosted = hostedProduct();
  return isProduct(product) && (hosted === null || hosted === product);
}

const sessionCookie = "ldi_session";
const sessionPattern = /^[a-f0-9]{8}(?:-[a-f0-9]{4}){3}-[a-f0-9]{12}$/;

export async function readSession() {
  const value = (await cookies()).get(sessionCookie)?.value;
  return value && sessionPattern.test(value) ? value : null;
}

export async function saveSession(value: string) {
  (await cookies()).set(sessionCookie, value, {
    httpOnly: true,
    sameSite: "lax",
    secure: process.env.NODE_ENV === "production" && process.env.LDI_COOKIE_SECURE !== "false",
    path: "/",
  });
}

export async function portfolioRequest(
  product: ProductId,
  resource: string,
  session?: string,
  data?: object,
) {
  const origin = process.env.LDI_API_URL ?? "http://127.0.0.1:5087";
  const key = process.env.LDI_BFF_KEY;
  if (!key || key.length < 32) throw new Error("LDI_BFF_KEY is required.");

  const headers = new Headers({ "X-Ldi-Bff-Key": key, Accept: "application/json" });
  if (session) headers.set("X-Ldi-Session", session);
  if (data) headers.set("Content-Type", "application/json");

  return fetch(new URL(`/api/v1/${product}/${resource}`, origin), {
    method: data ? "POST" : "GET",
    headers,
    body: data ? JSON.stringify(data) : undefined,
    cache: "no-store",
    signal: AbortSignal.timeout(8000),
  });
}
