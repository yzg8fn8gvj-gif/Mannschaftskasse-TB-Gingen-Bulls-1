# Mannschaftskasse – TB Gingen Bulls I

Öffentliche, mobil nutzbare Mannschaftskassen-Web-App. Jeder darf die Daten ansehen. Nur ein Admin mit geheimem Code darf Einträge anlegen, ändern oder löschen.

## Kostenloser Aufbau

- GitHub Pages: statisches Hosting
- Supabase Free: zentrale Datenbank und serverseitige Admin-Code-Prüfung
- Keine kostenpflichtigen Funktionen eingeplant. Free-Tarife haben Nutzungsgrenzen und können sich ändern; eine lebenslange kostenlose Verfügbarkeit kann kein Anbieter garantieren.

## Einrichtung

1. Ein kostenloses Supabase-Projekt erstellen.
2. In Supabase → SQL Editor den vollständigen Inhalt von `supabase/schema.sql` ausführen.
3. Im selben SQL Editor den Admin-Code setzen. Im Schema steht dafür am Ende ein vorbereiteter SQL-Befehl. Ersetze den Platzhalter durch einen langen, zufälligen Code (mindestens 20 Zeichen) und führe nur diesen Befehl aus. Den Code niemals in GitHub, JavaScript oder Chatnachrichten eintragen.
4. Supabase → Project Settings → API: Project URL und anon/public key kopieren.
5. In GitHub → Settings → Secrets and variables → Actions zwei Repository Secrets anlegen:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_ANON_KEY`
6. GitHub Pages für das Repository aktivieren und als Quelle GitHub Actions wählen. Danach Workflow für Vite-Build/Deploy einrichten (siehe unten).

## Lokal starten

```bash
npm install
cp .env.example .env
# .env mit Supabase URL und anon/public key füllen
npm run dev
```

## Sicherheit

- Tabellen sind öffentlich lesbar, direkte Schreibzugriffe über den öffentlichen anon-Key sind durch RLS gesperrt.
- Admin-Code wird mit bcrypt-Hash in einer nicht öffentlich lesbaren Tabelle gespeichert.
- Nach erfolgreicher Codeprüfung erhält der Browser ein zeitlich begrenztes Admin-Token. Schreiboperationen laufen ausschließlich über eine serverseitige PostgreSQL-Funktion, die das Token prüft.
- Der Admin-Code wird nicht im Frontend oder Repository gespeichert.
- Admin-Sitzungen laufen nach 8 Stunden ab.
- Die SQL-RPC-Funktionen sind öffentlich aufrufbar, aber jede Schreiboperation verlangt ein gültiges Admin-Token.
- Ein sehr kurzer oder wiederverwendeter Code ist unsicher. Verwende einen langen, einzigartigen Code und teile ihn nicht.

## Datenbankwechsel / Backups

Die App verwendet Supabase-spezifische PostgreSQL-RPC-Funktionen. Ein Umzug zu einem anderen PostgreSQL-Anbieter ist möglich, erfordert aber eine Anpassung der RPC- und Authentifizierungsanbindung. Vor produktivem Einsatz regelmäßig Datenbank-Backups exportieren.

## Aktueller Stand

Die App-Oberfläche und die neue öffentliche/geschützte Datenbanklogik sind im Repository vorbereitet. **Noch nicht live:** Supabase muss eingerichtet, der Admin-Code gesetzt und das Hosting veröffentlicht werden. Vor Veröffentlichung müssen SQL-Schema und App mit einem echten Supabase-Free-Projekt getestet werden.
