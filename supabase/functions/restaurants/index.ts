import { bediene, Meldung } from "../_gemeinsam/antwort.ts";
import { datenbank, pruefeGrenze } from "../_gemeinsam/datenbank.ts";
import { ausOverpass, Restaurant } from "./overpass.ts";

const frischTage = 14;

/** Restaurants rund um ein Rasterfeld. Die genaue Position kommt nie hier an. */
bediene("GET", async (req) => {
  const p = new URL(req.url).searchParams;
  const breite = koordinate(p.get("breite"), 90);
  const laenge = koordinate(p.get("laenge"), 180);
  const feld = `${breite.toFixed(2)},${laenge.toFixed(2)}`;

  const { data: alt } = await datenbank.from("umkreise").select("daten, geholt")
    .eq("feld", feld).maybeSingle();
  const alter = alt ? (Date.now() - Date.parse(alt.geholt)) / 86_400_000 : Infinity;
  if (alt && alter < frischTage) return { restaurants: alt.daten as Restaurant[] };

  try {
    await pruefeGrenze(req, "umkreis", { netz: 100, gesamt: 2000 });
    const daten = await ausOverpass(Number(breite.toFixed(2)), Number(laenge.toFixed(2)));
    const { error } = await datenbank.from("umkreise")
      .upsert({ feld, daten, geholt: new Date().toISOString() });
    if (error) console.error(`Zwischenspeicher: ${error.message}`);
    return { restaurants: daten };
  } catch (fehler) {
    // Lieber eine ältere Liste als gar keine.
    if (alt) return { restaurants: alt.daten as Restaurant[] };
    throw fehler;
  }
});

function koordinate(text: string | null, grenze: number): number {
  const wert = Number(text ?? NaN);
  if (!Number.isFinite(wert) || Math.abs(wert) > grenze) {
    throw new Meldung(400, "Der Ort ist nicht angekommen.");
  }
  return wert;
}
