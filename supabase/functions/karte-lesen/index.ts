import { bediene, Meldung } from "../_gemeinsam/antwort.ts";
import { pruefeGrenze, zahl } from "../_gemeinsam/datenbank.ts";
import { beurteileGericht, liesSeite } from "./ki.ts";

const hoechstensZeichen = 6_000_000;

/**
 * Liest eine Seite einer Speisekarte oder beurteilt ein eingetipptes Gericht.
 * Mehrere Seiten schickt die App einzeln und gleichzeitig, das ist schneller
 * und bleibt unter der Zeitgrenze.
 * Foto, Eingabe und Ergebnis werden nicht gespeichert.
 */
bediene("POST", async (req) => {
  const { seite, gericht } = await req.json().catch(() => ({}));
  const getippt = typeof gericht === "string" ? gericht.trim() : "";
  if (getippt.length > 80) throw new Meldung(400, "Der Name ist zu lang.");
  // JPEG beginnt in Base64 immer mit /9j/.
  if (!getippt && (typeof seite !== "string" || !seite.startsWith("/9j/"))) {
    throw new Meldung(400, "Das Foto ist nicht angekommen. Versuch es noch einmal.");
  }
  if (!getippt && seite.length > hoechstensZeichen) throw new Meldung(413, "Das Foto ist zu groß.");

  await pruefeGrenze(req, "karte", {
    geraet: zahl("GRENZE_GERAET", 20),
    netz: zahl("GRENZE_NETZ", 40),
    gesamt: zahl("GRENZE_GESAMT", 100),
  });
  return await (getippt ? beurteileGericht(getippt) : liesSeite(seite));
});
