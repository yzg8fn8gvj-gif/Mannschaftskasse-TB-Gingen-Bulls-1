# Mannschaftskasse – TB Gingen Bulls I

Responsive Web-App für Mannschaftskasse, Strafenkatalog, Sachstrafen und Kassenbuch. Spieler melden sich über einen gemeinsamen Team-Zugang an (nur Lesen). Admins verwenden eigene E-Mail-/Passwort-Konten (Schreibrechte).

## Funktionen
- Mannschaftsübersicht und Spieler anlegen
- Strafenkatalog mit frei definierbaren Geld- und Sachstrafen
- Strafen einzelnen Spielern zuweisen
- Sachstrafen wie „Mäxle = 1 Kasten Bier“
- Status offen/erledigt
- Kassenbuch mit positiven Einnahmen und negativen Ausgaben
- Serverseitige Rollenprüfung durch Supabase Row Level Security

## Lokale Einrichtung
1. Node.js installieren und Repository klonen.
2. `npm install`
3. In Supabase ein kostenloses Projekt erstellen.
4. `supabase/schema.sql` vollständig im Supabase SQL Editor ausführen.
5. In Supabase → Project Settings → API Project URL und anon/public key kopieren.
6. `.env.example` nach `.env` kopieren und Werte eintragen:
   ```
   VITE_SUPABASE_URL=https://....supabase.co
   VITE_SUPABASE_ANON_KEY=...
   ```
7. `npm run dev` starten; für Veröffentlichung `npm run build` ausführen und den Ordner `dist` bei einem statischen Host (z. B. Cloudflare Pages oder Netlify) veröffentlichen.

## Benutzer und Rechte einrichten
In Supabase → Authentication → Users zwei Arten von Zugang anlegen:
- **Ein Team-Konto** mit einer Mannschafts-E-Mail und einem gemeinsamen Passwort. Dieses Passwort nur an die Spieler weitergeben.
- **Admin-Konten** mit persönlichen E-Mail-Adressen und eigenen Passwörtern.

Danach in SQL Editor die IDs der angelegten Benutzer einsetzen:
```sql
-- Team-Zugang (gemeinsamer Login)
insert into public.user_roles(user_id, role)
values ('UUID-DES-TEAM-BENUTZERS', 'team');

-- Admin (für jeden Admin einzeln wiederholen)
insert into public.user_roles(user_id, role)
values ('UUID-DES-ADMIN-BENUTZERS', 'admin');
```
Die UUID findest du unter Authentication → Users. Niemals Service-Role-Keys in die App oder ins Repository eintragen.

## Sicherheitshinweise
- Das Team-Konto ist ein gemeinsames Konto und Aktionen sind damit nicht einzelnen Spielern zuzuordnen. Admins haben getrennte persönliche Konten.
- Datenzugriffe sind durch Row Level Security geschützt: angemeldete Rollen dürfen lesen, ausschließlich Admins dürfen schreiben.
- Das Supabase-Projekt muss aktiv bleiben; kostenlose Anbieter können bei längerer Inaktivität pausieren. Regelmäßige Backups sind sinnvoll.
- Vor echtem Einsatz sollte ein Admin die Regeln, Kassenbuchungen und Berechtigungen testen.

## Stand
Die App-Oberfläche und Datenbankstruktur sind vorbereitet. Vor dem Livebetrieb müssen Supabase-Projekt und Konten eingerichtet sowie die App mit den Zugangsdaten verbunden werden.
