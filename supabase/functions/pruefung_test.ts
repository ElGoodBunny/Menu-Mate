import { Seite, stoffe } from "./karte-lesen/schema.ts";
import { lies } from "./restaurants/overpass.ts";

function gleich(a: unknown, b: unknown) {
  if (JSON.stringify(a) !== JSON.stringify(b)) {
    throw new Error(`${JSON.stringify(a)} ist nicht ${JSON.stringify(b)}`);
  }
}

Deno.test("App und Server kennen dieselben Stoffe", async () => {
  const dart = await Deno.readTextFile(
    new URL("../../projects/lib/daten/stoff.dart", import.meta.url),
  );
  const inDart = [...dart.matchAll(/^ {2}([a-z]+)\('/gm)].map((t) => t[1]);
  gleich(inDart, [...stoffe]);
});

Deno.test("Unbekannter Stoff wird abgelehnt", () => {
  const seite = {
    istSpeisekarte: true,
    restaurant: "",
    gerichte: [],
    legende: [{ kuerzel: "A", text: "Neu", stoffe: ["neu"] }],
  };
  gleich(Seite.safeParse(seite).success, false);
});

Deno.test("Overpass: Punkte und Flächen, ohne Namen fällt weg", () => {
  gleich(
    lies({
      elements: [
        { type: "node", id: 1, lat: 50, lon: 6, tags: { name: "A", cuisine: "ice_cream;coffee" } },
        { type: "way", id: 2, center: { lat: 51, lon: 7 }, tags: { name: "B" } },
        { type: "node", id: 3, lat: 50, lon: 6, tags: {} },
      ],
    }),
    [
      { id: "node/1", name: "A", breite: 50, laenge: 6, kueche: "ice cream" },
      { id: "way/2", name: "B", breite: 51, laenge: 7, kueche: "" },
    ],
  );
});

Deno.test("Überlastung ist ein Fehler und keine leere Liste", () => {
  let fehler = false;
  try {
    lies({ remark: "runtime error", elements: [] });
  } catch {
    fehler = true;
  }
  gleich(fehler, true);
});
