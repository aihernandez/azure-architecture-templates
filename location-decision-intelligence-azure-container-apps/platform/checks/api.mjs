import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";

const origin = process.env.LDI_API_URL ?? "http://127.0.0.1:5087";
const key = process.env.LDI_BFF_KEY;
assert.ok(key, "Set LDI_BFF_KEY to the value used by the running API.");

const session = randomUUID();
const outsider = randomUUID();
const headers = (id) => ({ "X-Ldi-Bff-Key": key, "X-Ldi-Session": id });
const request = (path, options) => fetch(new URL(path, origin), options);

assert.equal((await request("/readyz")).status, 200);
assert.equal((await request("/api/v1/micasa/candidates")).status, 401);

const cases = [
    { product: "micasa", scenario: "laboral", candidateIds: ["casa-parque", "casa-estacion"] },
    { product: "minegocio", scenario: "cafeteria", candidateIds: ["local-paseo", "local-terminal"] },
    { product: "miinversion", scenario: "prudente", candidateIds: ["inversion-patio", "inversion-jardin"] },
];

for (const { product, ...selection } of cases) {
    const path = `/api/v1/${product}/reports`;
    const saved = await request(path, {
        method: "POST",
        headers: { ...headers(session), "Content-Type": "application/json" },
        body: JSON.stringify(selection),
    });
    assert.equal(saved.status, 201);
    const report = await saved.json();
    const location = saved.headers.get("Location");
    assert.equal(location, `${path}/${report.id}`);
    assert.equal(report.candidates.length, 2);
    assert.equal(report.evidenceVersion, "demo-2");
    assert.deepEqual(await (await request(location, { headers: headers(session) })).json(), report);
    assert.equal((await request(location, { headers: headers(outsider) })).status, 404);

    if (product === "micasa") {
        assert.equal(report.candidates.find(({ id }) => id === "casa-estacion").values.ruido, null);
    }
    if (product === "miinversion") {
        const values = report.candidates.find(({ id }) => id === "inversion-patio").values;
        assert.equal(values["ingreso-neto"], 124100);
        assert.ok(Math.abs(values.rendimiento - (124100 / 2280000 * 100)) < 1e-10);
    }
    console.log(`${product}: saved evidence and session isolation verified.`);
}
