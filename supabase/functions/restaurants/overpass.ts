import { Meldung } from "../_gemeinsam/antwort.ts";

export interface Restaurant {
  id: string;
  name: string;
  breite: number;
  laenge: number;
  kueche: string;
}

// overpass-api.de lehnt Apps ab. private.coffee erlaubt sie, auch kommerziell,
// und wünscht sich in der Kennung einen Namen und einen Link zum Projekt.
const adresse = Deno.env.get("OVERPASS_ADRESSE") ??
  "https://overpass.private.coffee/api/interpreter";
const kennung = Deno.env.get("OVERPASS_KENNUNG") ?? "restaurant-umkreis/1.0";

/** Einzige Stelle, die die Quelle der Restaurants kennt. */
export async function ausOverpass(breite: number, laenge: number): Promise<Restaurant[]> {
  try {
    return await hole(breite, laenge);
  } catch {
    // Der Dienst läuft auf mehreren Rechnern, von denen manchmal einer hakt.
    await new Promise((weiter) => setTimeout(weiter, 1500));
    return await hole(breite, laenge);
  }
}

async function hole(breite: number, laenge: number): Promise<Restaurant[]> {
  // Die Grenze schneidet nicht nach Entfernung ab, deshalb liegt sie so hoch.
  const frage = `[out:json][timeout:20];
nwr["amenity"~"^(restaurant|cafe|fast_food|biergarten|pub)$"]["name"](around:1500,${breite},${laenge});
out center 2000;`;
  const antwort = await fetch(adresse, {
    method: "POST",
    headers: {
      "content-type": "application/x-www-form-urlencoded",
      "user-agent": kennung,
    },
    body: new URLSearchParams({ data: frage }),
    signal: AbortSignal.timeout(15_000),
  }).catch(() => null);
  const text = await antwort?.text().catch(() => "") ?? "";
  // Fehler kommen je nach Server auch mit Status 200, dann als HTML.
  if (!antwort?.ok || !text.startsWith("{")) {
    const grund = text.replace(/<[^>]*>/g, " ").replace(/\s+/g, " ").trim().slice(-300);
    console.error(`Overpass: ${antwort?.status ?? "keine Antwort"} ${grund}`);
    throw nichtDa();
  }
  return lies(JSON.parse(text));
}

const nichtDa = () =>
  new Meldung(
    503,
    "Die Restaurants lassen sich gerade nicht laden. Versuch es gleich noch einmal.",
  );

// deno-lint-ignore no-explicit-any
export function lies(json: any): Restaurant[] {
  // Bei Überlastung antwortet Overpass mit 200 und einem Hinweis statt Daten.
  if (json.remark && json.elements.length === 0) {
    throw nichtDa();
  }
  // deno-lint-ignore no-explicit-any
  return json.elements.flatMap((e: any) => {
    const ort = e.center ?? e;
    if (typeof ort.lat !== "number" || !e.tags?.name) return [];
    return [{
      id: `${e.type}/${e.id}`,
      name: e.tags.name,
      breite: ort.lat,
      laenge: ort.lon,
      kueche: (e.tags.cuisine ?? "").split(";")[0].replaceAll("_", " "),
    }];
  });
}
