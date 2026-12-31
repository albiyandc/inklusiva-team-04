import express, { type ErrorRequestHandler } from "express";
import { rateLimit } from "express-rate-limit";
import { PrismaClient, Prisma, type User, type Profile } from "@prisma/client";
import { randomBytes, createHash, scrypt, timingSafeEqual } from "node:crypto";
import { writeFileSync } from "node:fs";
import path from "node:path";
import { z } from "zod";

const adminEmail = "admin@inklusiva.test";
const ADMIN = 1,
  CUSTOMER = 20,
  MITRA = 30;
const secret = () => randomBytes(24).toString("base64url");
const digest = (s: string) => createHash("sha256").update(s).digest("hex");
async function hash(password: string, salt = secret()) {
  const key = await new Promise<Buffer>((resolve, reject) =>
    scrypt(
      password,
      salt,
      64,
      { N: 32768, r: 8, p: 3, maxmem: 64 * 1024 * 1024 },
      (err, key) => (err ? reject(err) : resolve(key)),
    ),
  );
  return salt + ":" + key.toString("hex");
}
export async function initAdmin(db: PrismaClient, password: string) {
  await db.user.create({
    data: {
      email: adminEmail,
      name: "Admin lokal",
      role: ADMIN,
      passwordHash: await hash(password),
    },
  });
}
class Failure extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}
function check(
  ok: unknown,
  status = 403,
  message = "Akses ditolak",
): asserts ok {
  if (!ok) throw new Failure(status, message);
}
const email = z.string().trim().toLowerCase().email().max(254);
const password = z
  .string()
  .max(1024)
  .refine((p) => p.trim().length > 0);
const credentials = z.object({ email, master_password: password });
const text = z.string().trim().min(1).max(250);
const defaultServices = [
  { name: "Pijat seluruh tubuh", durationMinutes: 60, price: 75000 },
  { name: "Pijat refleksi kaki", durationMinutes: 45, price: 55000 },
  { name: "Pijat punggung & bahu", durationMinutes: 90, price: 110000 },
];
const serviceSchema = z.object({
  name: z.string().trim().min(1).max(80),
  durationMinutes: z.coerce.number().int().min(15).max(300),
  price: z.coerce.number().int().min(0).max(10000000),
});
const parseServices = (raw: string, fallbackPrice = 75000) => {
  if (!raw.trim()) {
    return fallbackPrice > 0 && fallbackPrice !== 75000
      ? [
          {
            name: "Pijat seluruh tubuh",
            durationMinutes: 60,
            price: fallbackPrice,
          },
          ...defaultServices.slice(1),
        ]
      : defaultServices;
  }
  try {
    const parsed = z
      .array(serviceSchema)
      .min(1)
      .max(12)
      .safeParse(JSON.parse(raw));
    return parsed.success ? parsed.data : defaultServices;
  } catch {
    return defaultServices;
  }
};
const profileFields = z.object({
  nama_lengkap: text,
  email,
  no_hp: text,
  jenis_kelamin: text,
  nama_bank: z.string().trim().max(60).optional(),
  nomor_rekening: z.string().trim().max(30).optional(),
  bio: z.string().max(3000).optional(),
  alamat_domisili: z.string().max(2000).optional(),
  foto_url: z.string().max(1500000).optional(),
  tarif_per_jam: z.coerce.number().int().min(0).max(10000000).optional(),
  status_ketersediaan: z.enum(["Tersedia", "Tutup sementara"]).optional(),
  layanan: z.array(serviceSchema).max(12).optional(),
});
const validateMitraBankDetails = (
  data: Pick<z.infer<typeof profileFields>, "nama_bank" | "nomor_rekening">,
) => {
  check(data.nama_bank?.trim(), 400, "Nama bank wajib diisi.");
  check(
    /^\d{6,30}$/.test(data.nomor_rekening ?? ""),
    400,
    "Nomor rekening harus berisi 6–30 digit.",
  );
};
const optionalCoord = (max: number) =>
  z
    .union([z.string(), z.number(), z.null()])
    .optional()
    .transform((v) => (v == null ? "" : String(v).trim()))
    .refine(
      (v) =>
        v === "" ||
        (!Number.isNaN(Number(v)) && Number(v) >= -max && Number(v) <= max),
      { message: `Koordinat harus di antara -${max} dan ${max}` },
    );
const profileJson = (p: Profile) => {
  const services = parseServices(p.layanan_json, p.tarif_per_jam);
  return {
    ...p,
    id: p.id_user,
    status_verifikasi: "approved",
    kode_customer: "LOCAL-" + p.id_user,
    layanan: services,
    rating_rata_rata: 0,
    tarif_per_jam: services[0]?.price ?? p.tarif_per_jam,
  };
};
const roles: Record<number, string> = {
  1: "Admin",
  20: "Pelanggan",
  30: "Mitra",
};
export function createApp(db: PrismaClient) {
  const app = express(),
    api = express.Router({ caseSensitive: true });
  app.disable("x-powered-by");
  app.use((req, res, next) => {
    res.set({
      "X-Content-Type-Options": "nosniff",
      "Referrer-Policy": "no-referrer",
      "Cache-Control": "no-store",
    });
    next();
  });
  app.use("/local/api/v1", api);
  api.use(express.json({ limit: "2mb" }));
  api.use(["/auth", "/admin/login"], rateLimit({ windowMs: 60000, limit: 30 }));
  api.post("/auth/signup", async (req, res) => {
    const input = credentials
      .extend({
        full_name: text,
        id_user_role: z.union([z.literal(CUSTOMER), z.literal(MITRA)]),
      })
      .parse(req.body);
    check(
      input.master_password.length >= 8,
      400,
      "Kata sandi minimal 8 karakter",
    );
    await db.user.create({
      data: {
        name: input.full_name,
        email: input.email,
        role: input.id_user_role,
        passwordHash: await hash(input.master_password),
      },
    });
    res.status(201).json({ created: true });
  });
  api.post(["/auth/signin", "/admin/login"], async (req, res) => {
    const input = credentials.parse(req.body);
    const u = await db.user.findUnique({ where: { email: input.email } });
    const candidate = await hash(
      input.master_password,
      u?.passwordHash.split(":")[0],
    );
    check(
      u?.active &&
        (u.role === ADMIN) === (req.path === "/admin/login") &&
        timingSafeEqual(Buffer.from(candidate), Buffer.from(u.passwordHash)),
      401,
      "Email atau kata sandi salah, atau akun nonaktif",
    );
    const token = secret(),
      expires = new Date(Date.now() + (u.role === ADMIN ? 1 : 12) * 3600000);
    await db.$transaction(async (tx) => {
      const current = await tx.user.findUnique({ where: { id: u.id } });
      check(current?.active && current.passwordHash === u.passwordHash, 401);
      await tx.session.deleteMany({ where: { expires: { lte: new Date() } } });
      await tx.session.create({
        data: { digest: digest(token), expires, userId: u.id },
      });
    });
    res.json({
      id_user: u.id,
      email: u.email,
      full_name: u.name,
      roles: [{ id_user_role: u.role, user_role: roles[u.role] }],
      access_token: token,
      access_token_expires_at: expires,
    });
  });
  api.use(async (req, res, next) => {
    const token = req.get("authorization")?.match(/^Bearer ([\w-]{32})$/)?.[1];
    check(token, 401);
    const session = await db.session.findUnique({
      where: { digest: digest(token) },
      include: { user: true },
    });
    check(
      session?.user.active && session.expires > new Date(),
      401,
      "Sesi berakhir",
    );
    res.locals.user = session.user;
    res.locals.digest = session.digest;
    next();
  });
  api.post("/logout", async (_, res) => {
    await db.session.deleteMany({ where: { digest: res.locals.digest } });
    res.sendStatus(204);
  });
  api.use("/admin", (_, res, next) => {
    check(res.locals.user.role === ADMIN);
    next();
  });
  api.get("/admin/users", async (_, res) => {
    const users = await db.user.findMany({
      where: { role: { not: ADMIN } },
      select: {
        id: true,
        email: true,
        name: true,
        role: true,
        active: true,
        createdAt: true,
        profile: { select: { id_user: true } },
        _count: { select: { jobs: true, purchases: true } },
      },
      orderBy: { id: "desc" },
    });
    res.json(
      users.map(({ profile, _count, ...u }) => ({
        ...u,
        role: roles[u.role],
        complete: !!profile,
        orders: _count.jobs + _count.purchases,
      })),
    );
  });
  api.post("/admin/users/:id", async (req, res) => {
    const id = z.coerce.number().int().positive().parse(req.params.id);
    const { action } = z
      .object({ action: z.enum(["reset", "enable", "disable"]) })
      .parse(req.body);
    const replacement = action === "reset" ? secret() : undefined;
    const data = replacement
      ? { passwordHash: await hash(replacement) }
      : { active: action === "enable" };
    await db.$transaction(async (tx) => {
      const result = await tx.user.updateMany({
        where: { id, role: { not: ADMIN } },
        data,
      });
      check(result.count, 404, "Akun tidak ditemukan");
      await tx.session.deleteMany({ where: { userId: id } });
    });
    res.json({ password: replacement, ok: true });
  });
  api.get("/users", (_, res) => {
    const { id, email } = res.locals.user;
    res.json([{ id, email }]);
  });
  api.get("/mitra", async (_, res) => {
    check(res.locals.user.role === CUSTOMER);
    const list = await db.profile.findMany({
      where: { user: { role: MITRA, active: true } },
      select: {
        id_user: true,
        nama_lengkap: true,
        bio: true,
        foto_url: true,
        tarif_per_jam: true,
        status_ketersediaan: true,
        layanan_json: true,
        alamat_domisili: true,
        latitude: true,
        longitude: true,
      },
    });
    res.json(
      list.map((p) => {
        const layanan = parseServices(p.layanan_json, p.tarif_per_jam);
        return {
          ...p,
          id: p.id_user,
          rating_rata_rata: 0,
          tarif_per_jam: layanan[0]?.price ?? p.tarif_per_jam,
          status_ketersediaan: p.status_ketersediaan || "Tersedia",
          layanan,
        };
      }),
    );
  });
  api.get("/mitra/:id/payment-details", async (req, res) => {
    check(res.locals.user.role === CUSTOMER);
    const id = z.coerce.number().int().positive().parse(req.params.id);
    const profile = await db.profile.findFirst({
      where: { id_user: id, user: { role: MITRA, active: true } },
      select: { nama_bank: true, nomor_rekening: true },
    });
    check(profile, 404, "Detail rekening Mitra tidak tersedia.");
    check(
      profile.nama_bank.trim() && profile.nomor_rekening.trim(),
      404,
      "Detail rekening Mitra tidak tersedia.",
    );
    res.json({
      nama_bank: profile.nama_bank,
      nomor_rekening: profile.nomor_rekening,
    });
  });
  api.use("/:kind", (req, res, next) => {
    if (["customer", "mitra"].includes(req.params.kind))
      check(
        res.locals.user.role ===
          (req.params.kind === "customer" ? CUSTOMER : MITRA),
      );
    next();
  });
  api.get(
    ["/customer/get-by-user-id", "/mitra/get-by-user-id"],
    async (req, res) => {
      const id = res.locals.user.id;
      check(Number(req.query.id_user) === id);
      const p = await db.profile.findUnique({ where: { id_user: id } });
      check(p, 404, "Profil belum dibuat");
      res.json(profileJson(p));
    },
  );
  api.post(["/customer", "/mitra"], async (req, res) => {
    const u: User = res.locals.user;
    check(req.body?.id_user === u.id);
    const { layanan, ...data } = profileFields.parse(req.body);
    if (u.role === MITRA) validateMitraBankDetails(data);
    const p = await db.profile.create({
      data: {
        ...data,
        id_user: u.id,
        ...(layanan && layanan.length > 0
          ? {
              layanan_json: JSON.stringify(layanan),
              tarif_per_jam: layanan[0].price,
            }
          : {}),
      },
    });
    res.status(201).json(profileJson(p));
  });
  api.put(
    ["/customer/update-lat-long", "/mitra/update-lat-long"],
    async (req, res) => {
      const id = res.locals.user.id;
      check(req.body?.id_user === id);
      const data = z
        .object({
          alamat_domisili: z.string().max(2000),
          latitude: optionalCoord(90),
          longitude: optionalCoord(180),
        })
        .parse(req.body);
      res.json(
        profileJson(await db.profile.update({ where: { id_user: id }, data })),
      );
    },
  );
  api.put(["/mitra/:id", "/customer/:id"], async (req, res) => {
    const id = res.locals.user.id;
    check(Number(req.params.id) === id);
    const { layanan, ...data } = profileFields.parse(req.body);
    if (res.locals.user.role === MITRA) validateMitraBankDetails(data);
    res.json(
      profileJson(
        await db.profile.update({
          where: { id_user: id },
          data: {
            ...data,
            ...(layanan && layanan.length > 0
              ? {
                  layanan_json: JSON.stringify(layanan),
                  tarif_per_jam: layanan[0].price,
                }
              : {}),
          },
        }),
      ),
    );
  });
  api.get("/orders", async (_, res) => {
    const u: User = res.locals.user;
    check(u.role === CUSTOMER || u.role === MITRA);
    const list = await db.booking.findMany({
      where: u.role === CUSTOMER ? { customerId: u.id } : { mitraId: u.id },
      include: {
        mitra: { select: { profile: { select: { nama_lengkap: true } } } },
      },
      orderBy: { createdAt: "desc" },
    });
    res.json(
      list.map(({ mitra, customerId, mitraId, ...o }) => ({
        ...o,
        customer: "pelanggan:" + customerId,
        mitra: "mitra:" + mitraId,
        mitraName: mitra.profile?.nama_lengkap,
      })),
    );
  });
  api.post("/orders", async (req, res) => {
    const u: User = res.locals.user;
    check(u.role === CUSTOMER);
    const data = z
      .object({
        mitraId: z.number().int().positive(),
        address: z.string().trim().min(1).max(2000),
        schedule: text,
        serviceName: z.string().trim().min(1).max(120).optional(),
        durationMinutes: z.coerce.number().int().min(15).max(300).optional(),
        price: z.coerce.number().int().min(0).max(10000000).optional(),
        paymentMethod: z.enum(["Tunai di tempat", "Transfer bank"]).optional(),
        notes: z.string().max(1000).optional(),
        latitude: optionalCoord(90),
        longitude: optionalCoord(180),
      })
      .parse(req.body);
    const profiles = await db.profile.count({
      where: {
        OR: [
          { id_user: u.id },
          { id_user: data.mitraId, user: { role: MITRA, active: true } },
        ],
      },
    });
    check(profiles === 2, 400, "Profil belum tersedia");
    const order = await db.booking.create({
      data: {
        mitraId: data.mitraId,
        address: data.address,
        schedule: data.schedule,
        serviceName: data.serviceName ?? "Pijat seluruh tubuh",
        durationMinutes: data.durationMinutes ?? 60,
        price: data.price ?? 75000,
        paymentMethod: data.paymentMethod ?? "Tunai di tempat",
        paymentStatus: "Belum bayar",
        notes: data.notes?.trim() ?? "",
        latitude: data.latitude ?? "",
        longitude: data.longitude ?? "",
        customerId: u.id,
      },
    });
    res.status(201).json({ id: order.id });
  });
  api.patch("/orders/:id", async (req, res) => {
    const u: User = res.locals.user;
    check(u.role === MITRA);
    const input = z
      .object({
        status: z.enum(["accepted", "rejected", "completed"]).optional(),
        paymentStatus: z.enum(["Belum bayar", "Lunas"]).optional(),
      })
      .refine((v) => v.status !== undefined || v.paymentStatus !== undefined, {
        message: "Tidak ada perubahan",
      })
      .parse(req.body);
    if (input.status) {
      const result = await db.booking.updateMany({
        where: {
          id: req.params.id,
          mitraId: u.id,
          status: input.status === "completed" ? "accepted" : "waiting",
        },
        data: {
          status: input.status,
          ...(input.paymentStatus
            ? { paymentStatus: input.paymentStatus }
            : {}),
        },
      });
      check(result.count, 409, "Status tidak dapat diubah");
    } else if (input.paymentStatus) {
      const result = await db.booking.updateMany({
        where: { id: req.params.id, mitraId: u.id },
        data: { paymentStatus: input.paymentStatus },
      });
      check(result.count, 404, "Pesanan tidak ditemukan");
    }
    res.sendStatus(204);
  });
  app.get("/admin", (_, res) =>
    res.sendFile(path.join(__dirname, "admin.html")),
  );
  app.use(
    express.static(path.join(__dirname, "../build/web"), {
      cacheControl: false,
    }),
  );
  const errors: ErrorRequestHandler = (err, _, res, next) => {
    if (res.headersSent) return next(err);
    if (err instanceof Failure)
      return res.status(err.status).json({ message: err.message });
    if (err instanceof z.ZodError || err.type === "entity.parse.failed")
      return res.status(400).json({ message: "Data tidak valid" });
    if (err instanceof Prisma.PrismaClientKnownRequestError) {
      if (err.code === "P2002")
        return res
          .status(409)
          .json({ message: "Email atau profil sudah terdaftar" });
      if (err.code === "P2025") return res.sendStatus(404);
    }
    res.sendStatus(500);
  };
  app.use(errors);
  return app;
}
async function main() {
  const db = new PrismaClient();
  if (!(await db.user.findUnique({ where: { email: adminEmail } }))) {
    const password = secret();
    writeFileSync(path.join(__dirname, ".admin-password"), password, {
      flag: "wx",
      mode: 0o600,
    });
    await initAdmin(db, password);
  }
  createApp(db).listen(8083, "127.0.0.1", () =>
    console.log("Inklusiva lokal http://localhost:8083/"),
  );
}
if (require.main === module) void main();
