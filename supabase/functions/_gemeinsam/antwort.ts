const kopf = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "apikey, authorization, content-type, x-geraet",
  "content-type": "application/json; charset=utf-8",
};

export const antworte = (daten: unknown, status = 200) =>
  new Response(JSON.stringify(daten), { status, headers: kopf });

/** Fehler mit einem Satz, den die App so anzeigt. */
export class Meldung extends Error {
  constructor(public status: number, text: string) {
    super(text);
  }
}

export function bediene(methode: string, arbeit: (req: Request) => Promise<unknown>) {
  Deno.serve(async (req) => {
    if (req.method === "OPTIONS") return new Response(null, { headers: kopf });
    try {
      if (req.method !== methode) throw new Meldung(405, "Falsche Anfrage.");
      return antworte(await arbeit(req));
    } catch (fehler) {
      if (fehler instanceof Meldung) {
        return antworte({ meldung: fehler.message }, fehler.status);
      }
      // Nur Art und Text des Fehlers, nie Inhalte der Anfrage.
      console.error(fehler instanceof Error ? `${fehler.name}: ${fehler.message}` : "unbekannt");
      return antworte(
        { meldung: "Auf dem Server ist etwas schiefgegangen. Versuch es später noch einmal." },
        500,
      );
    }
  });
}
