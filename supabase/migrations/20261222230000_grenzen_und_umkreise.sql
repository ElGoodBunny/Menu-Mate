-- Zähler gegen Missbrauch. Hier stehen nur Hashwerte und Zahlen, keine Karten,
-- keine Fotos und keine Profile.
create table public.nutzung (
  tag date not null,
  wer text not null,
  anzahl integer not null default 0,
  primary key (tag, wer)
);
alter table public.nutzung enable row level security;
revoke all on public.nutzung from anon, authenticated;

-- Zwischenspeicher für Restaurants aus OpenStreetMap, je Rasterfeld von etwa
-- einem Kilometer. Schont den kostenlosen Dienst, von dem sie kommen.
create table public.umkreise (
  feld text primary key,
  daten jsonb not null,
  geholt timestamptz not null default now()
);
alter table public.umkreise enable row level security;
revoke all on public.umkreise from anon, authenticated;

-- Zählt alle Schlüssel gemeinsam hoch oder keinen. Liefert den ersten
-- Schlüssel, dessen Tagesgrenze erreicht ist, sonst null.
create function public.verbrauche(schluessel text[], grenzen integer[])
returns text
language plpgsql
security invoker
set search_path = ''
as $$
declare
  heute date := (now() at time zone 'utc')::date;
  stand integer;
begin
  delete from public.nutzung where tag < heute - 1;
  for i in 1 .. array_length(schluessel, 1) loop
    insert into public.nutzung as n (tag, wer, anzahl)
    values (heute, schluessel[i], 1)
    on conflict (tag, wer) do update set anzahl = n.anzahl + 1
    returning anzahl into stand;
    if stand > grenzen[i] then
      raise exception using errcode = 'MM001', message = schluessel[i];
    end if;
  end loop;
  return null;
exception when sqlstate 'MM001' then
  return sqlerrm;
end;
$$;
revoke all on function public.verbrauche(text[], integer[]) from public, anon, authenticated;
grant execute on function public.verbrauche(text[], integer[]) to service_role;
grant select, insert, update, delete on public.nutzung, public.umkreise to service_role;
