import { test } from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, readFileSync, readdirSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { DatabaseSync } from "node:sqlite";
import { randomUUID } from "node:crypto";
import { PrismaClient } from "@prisma/client";
import { createApp, initAdmin } from "./server";
import { once } from "node:events";
import { Script } from "node:vm";

test("Isolated SQLite: registration, profiles, bookings and admin controls", async (t) => {
  const dir = mkdtempSync(join(tmpdir(), "ink-"));
  const file = join(dir, "test.db");
  const sqlite = new DatabaseSync(file);
  for (const m of readdirSync("prisma/migrations")
    .filter((m) => /^\d/.test(m))
    .sort())
    sqlite.exec(
      readFileSync(join("prisma/migrations", m, "migration.sql"), "utf8"),
    );
  sqlite.close();
  const db = new PrismaClient({ datasourceUrl: "file:" + file });
  const server = createApp(db).listen(0, "127.0.0.1");
  t.after(async () => {
    server.close();
    await db.$disconnect();
    rmSync(dir, { recursive: true, force: true });
  });
  await once(server, "listening");
  const address = server.address();
  assert(address && typeof address === "object");
  const root = "http://127.0.0.1:" + address.port + "/local/api/v1/";
  const page = await fetch(new URL("/admin", root));
  assert.equal(page.status, 200);
  const script = (await page.text()).match(/<script>([\s\S]*?)<\/script>/);
  assert(script);
  new Script(script[1]);
  for (const file of ["/.admin-password", "/prisma/local.db"]) {
    assert.equal((await fetch(new URL(file, root))).status, 404);
  }
  const pass = randomUUID();
  await initAdmin(db, pass);
  async function call(
    path: string,
    method: string,
    status: number,
    body?: object,
    token = "",
  ) {
    const res = await fetch(root + path, {
      method,
      body: JSON.stringify(body),
      headers: {
        "Content-Type": "application/json",
        Authorization: "Bearer " + token,
      },
    });
    assert.equal(res.status, status, method + " " + path);
    return res.headers.get("content-type")?.includes("json")
      ? ((await res.json()) as any)
      : null;
  }
  const auth = (email: string, master_password = pass) => ({
    email,
    master_password,
  });
  const admin = (
    await call("admin/login", "POST", 200, auth("admin@inklusiva.test"))
  ).access_token;
  async function register(name: string, role: number) {
    const email = name + "@example.test";
    const data = { ...auth(email), full_name: name, id_user_role: role };
    await call("auth/signup", "POST", 201, data);
    await call("auth/signup", "POST", 409, data);
    const { id_user, access_token: token } = await call(
      "auth/signin",
      "POST",
      200,
      auth(email),
    );
    const route = role === 20 ? "customer" : "mitra";
    const profile = {
      id_user,
      nama_lengkap: name,
      email,
      no_hp: "08123456789",
      jenis_kelamin: "L",
      bio: "",
      alamat_domisili: "Alamat uji",
    };
    const bankProfile =
      role === 30
        ? { ...profile, nama_bank: "BCA", nomor_rekening: "1234789304358" }
        : profile;
    await call(
      route + "/get-by-user-id?id_user=" + id_user,
      "GET",
      404,
      undefined,
      token,
    );
    await call(route, "POST", 401, profile);
    if (role === 30) {
      await call(
        route,
        "POST",
        400,
        { ...profile, nama_bank: "", nomor_rekening: "" },
        token,
      );
      await call(
        route,
        "POST",
        400,
        { ...bankProfile, nomor_rekening: "12AB" },
        token,
      );
    }
    await call(route, "POST", 201, bankProfile, token);
    if (role === 30) {
      await call(
        route + "/" + id_user,
        "PUT",
        400,
        { ...profile, nama_bank: "", nomor_rekening: "" },
        token,
      );
    }
    await call(
      route + "/" + id_user,
      "PUT",
      200,
      { ...bankProfile, bio: "uji" },
      token,
    );
    await call(
      route + "/update-lat-long",
      "PUT",
      200,
      { id_user, latitude: "-6", longitude: "107", alamat_domisili: "Uji" },
      token,
    );
    const savedProfile = await call(
      route + "/get-by-user-id?id_user=" + id_user,
      "GET",
      200,
      undefined,
      token,
    );
    assert.equal(savedProfile.bio, "uji");
    if (role === 30) {
      assert.equal(savedProfile.nama_bank, "BCA");
      assert.equal(savedProfile.nomor_rekening, "1234789304358");
    }
    return { token, id: id_user, email };
  }
  await call("auth/signup", "POST", 400, {
    ...auth("other@example.test"),
    full_name: "Test",
    id_user_role: 1,
  });
  const c = await register("customer", 20),
    m = await register("partner", 30),
    other = await register("other", 30);
  await call("admin/users", "GET", 403, undefined, c.token);
  await call(
    "customer/get-by-user-id?id_user=" + c.id,
    "GET",
    403,
    undefined,
    m.token,
  );
  const publicMitras = await call("mitra", "GET", 200, undefined, c.token);
  assert.equal(publicMitras.length, 2);
  for (const mitra of publicMitras) {
    assert.equal(mitra.nama_bank, undefined);
    assert.equal(mitra.nomor_rekening, undefined);
  }
  assert.deepEqual(
    await call(`mitra/${m.id}/payment-details`, "GET", 200, undefined, c.token),
    { nama_bank: "BCA", nomor_rekening: "1234789304358" },
  );
  await call(
    `mitra/${m.id}/payment-details`,
    "GET",
    403,
    undefined,
    m.token,
  );
  await call(
    "mitra/9999/payment-details",
    "GET",
    404,
    undefined,
    c.token,
  );
  const users = await call("admin/users", "GET", 200, undefined, admin);
  assert.equal(users.length, 3);
  assert(!JSON.stringify(users).includes("password"));
  await call(
    "orders",
    "POST",
    400,
    {
      mitraId: m.id,
      schedule: "Sabtu",
      address: "Uji",
      paymentMethod: "QRIS",
    },
    c.token,
  );
  const { id } = await call(
    "orders",
    "POST",
    201,
    { mitraId: m.id, schedule: "Sabtu", address: "Uji" },
    c.token,
  );
  const change = (token: string, status: string, expected: number) =>
    call("orders/" + id, "PATCH", expected, { status }, token);
  await change(other.token, "accepted", 409);
  await change(c.token, "accepted", 403);
  await change(m.token, "completed", 409);
  await change(m.token, "accepted", 204);
  await change(m.token, "completed", 204);
  assert.equal(
    (await call("orders", "GET", 200, undefined, c.token))[0].status,
    "completed",
  );
  const manage = (action: string) =>
    call("admin/users/" + c.id, "POST", 200, { action }, admin);
  const reset = await manage("reset");
  await call("orders", "GET", 401, undefined, c.token);
  await call("auth/signin", "POST", 401, auth(c.email));
  await call("auth/signin", "POST", 200, auth(c.email, reset.password));
  await manage("disable");
  await call("auth/signin", "POST", 401, auth(c.email, reset.password));
  await manage("enable");
  await call("auth/signin", "POST", 200, auth(c.email, reset.password));
  await call("logout", "POST", 204, {}, admin);
  await call("admin/users", "GET", 401, undefined, admin);
});
