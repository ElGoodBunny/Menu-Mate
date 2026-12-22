import { createClient } from "@supabase/supabase-js";
import { Meldung } from "./antwort.ts";

export const datenbank = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

/** Täglich anderer Hash, damit sich niemand über Tage verfolgen lässt. */
async function hash(art: string, wert: string): Promise<string> {
  const tag = new Date().toISOString().slice(0, 10);
  const salz = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const bytes = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(`${salz}|${tag}|${art}|${wert}`),
  );
  const hex = [...new Uint8Array(bytes)].map((b) => b.toString(16).padStart(2, "0")).join("");
  return `${art}:${hex.slice(0, 32)}`;
}

export interface Grenzen {
  geraet?: number;
  netz: number;
  gesamt: number;
}

export async function pruefeGrenze(req: Request, zweck: string, g: Grenzen) {
  const schluessel: string[] = [];
  const zahlen: number[] = [];
  if (g.geraet !== undefined) {
    const geraet = req.headers.get("x-geraet") ?? "";
    if (!/^[0-9a-f]{32}$/.test(geraet)) throw new Meldung(400, "Falsche Anfrage.");
    schluessel.push(await hash(`${zweck}-geraet`, geraet));
    zahlen.push(g.geraet);
  }
  const netz = req.headers.get("x-forwarded-for")?.split(",")[0].trim() ?? "unbekannt";
  schluessel.push(await hash(`${zweck}-netz`, netz), `${zweck}-gesamt`);
  zahlen.push(g.netz, g.gesamt);

  const { data, error } = await datenbank.rpc("verbrauche", { schluessel, grenzen: zahlen });
  if (error) throw new Error(`Zähler: ${error.message}`);
  if (data === null) return;
  throw new Meldung(
    429,
    data === `${zweck}-gesamt`
      ? "Heute haben schon sehr viele Menschen Menu Mate benutzt. Morgen geht es weiter."
      : "Für heute ist deine Grenze erreicht. Morgen geht es weiter.",
  );
}

export const zahl = (name: string, standard: number) => Number(Deno.env.get(name) ?? standard);
