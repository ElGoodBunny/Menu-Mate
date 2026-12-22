import { z } from "zod";

/** Muss zu `Stoff` in projects/lib/daten/stoff.dart passen. Ein Test prüft das. */
export const stoffe = [
  "gluten",
  "krebstiere",
  "ei",
  "fisch",
  "erdnuss",
  "soja",
  "milch",
  "schalenfruechte",
  "sellerie",
  "senf",
  "sesam",
  "sulfite",
  "lupine",
  "weichtiere",
  "schwein",
  "rind",
  "gefluegel",
  "fleisch",
  "alkohol",
  "gelatine",
  "honig",
] as const;

const stoff = z.enum(stoffe);

export const Seite = z.object({
  istSpeisekarte: z.boolean(),
  restaurant: z.string(),
  legende: z.array(z.object({
    kuerzel: z.string(),
    text: z.string(),
    stoffe: z.array(stoff),
  })),
  gerichte: z.array(z.object({
    name: z.string(),
    deutsch: z.string(),
    beschreibung: z.string(),
    abschnitt: z.string(),
    preis: z.string(),
    kuerzel: z.array(z.string()),
    genannt: z.array(stoff),
    vermutet: z.array(z.object({ stoff, grund: z.string() })),
    kennzeichnung: z.enum(["keine", "vegetarisch", "vegan"]),
    unleserlich: z.boolean(),
  })),
});
export type Seite = z.infer<typeof Seite>;
