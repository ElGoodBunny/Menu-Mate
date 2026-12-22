# 5 Technische Umsetzung

## 5.1 Beschreibung der gewählten Entwicklungsumgebung

„MenuMate" wird mit einer modernen, plattformübergreifenden Architektur entwickelt. Das Frontend basiert auf dem Flutter-Framework von Google, das die native Entwicklung für iOS und Android aus einer gemeinsamen Codebasis ermöglicht. Im Unterschied zu No-Code-Plattformen wurde bewusst die vollständige Flutter-Entwicklung gewählt, um maximale Flexibilität bei der Integration nativer Gerätefunktionen wie Google ML Kit für Texterkennung und Geolocator für GPS-Zugriff zu gewährleisten.

Das Backend wurde mit .NET 9 und dem .NET Aspire-Framework entwickelt, das eine moderne Cloud-Native-Architektur mit integrierter Containerisierung, Service Discovery und Observability durch OpenTelemetry ermöglicht. Diese Wahl bietet nicht nur hohe Performance und Skalierbarkeit, sondern auch eine optimale Entwicklererfahrung durch deklarative Konfiguration der gesamten Infrastruktur.

## 5.2 Systemarchitektur: Flutter-Frontend, .NET Aspire Backend, KI-Integration

„MenuMate" ist in drei klar voneinander getrennte Schichten strukturiert:

**Frontend-Schicht (Flutter):**
Die erste Schicht bildet eine native Flutter-Anwendung, die nicht nur die Benutzeroberfläche bereitstellt, sondern auch sämtliche gerätespezifischen Funktionen orchestriert. Die App nutzt die Gerätekamera für die Bildaufnahme von Speisekarten, führt die Texterkennung mittels Google ML Kit direkt auf dem Gerät aus und erfasst GPS-Koordinaten über das Geolocator-Package. Die Authentifizierung erfolgt über Firebase Authentication mit OAuth 2.0, wobei die ID-Token an das Backend übertragen werden.

**Backend-Schicht (.NET Aspire):**
Die mittlere Schicht ist eine ASP.NET Core Web API, die über .NET Aspire orchestriert wird. Diese Schicht validiert Firebase-Tokens, verarbeitet erkannte Texte, verwaltet Nutzerprofile und Analyseverläufe in einer SQL Server-Datenbank und orchestriert die Kommunikation mit Large Language Models über Microsoft Semantic Kernel. Aspire ermöglicht dabei die deklarative Definition aller Abhängigkeiten (Datenbank, Secrets, Umgebungsvariablen) und bietet integrierte Telemetrie für Monitoring und Debugging.

**Intelligenzschicht (LLM):**
Die dritte Schicht nutzt Microsoft Semantic Kernel als Abstraktionsebene für die Integration verschiedener Large Language Models. Das System unterstützt sowohl OpenAI-Modelle (z.B. GPT-4) als auch selbst gehostete vLLM-Instanzen, die über eine OpenAI-kompatible API angebunden werden. Der aufbereitete Kontext aus Speisekartentext und Nutzerprofil wird an das LLM gesendet, das innerhalb von weniger als drei Sekunden eine strukturierte JSON-Antwort mit personalisierter Bewertung zurückliefert.

## 5.3 OCR-basierte Menüerkennung mit Google ML Kit

Die physische Speisekarte wird durch On-Device-OCR-Technologie digitalisiert. Nutzer können das Menü mit der integrierten Kamera fotografieren oder ein vorhandenes Bild hochladen. Die Texterkennung erfolgt direkt auf dem Mobilgerät mittels Google ML Kit Text Recognition, was mehrere Vorteile bietet: sofortige Verarbeitung ohne Netzwerklaufzeit, Schutz der Privatsphäre (Bilder werden nicht an externe Server gesendet) und Offline-Fähigkeit der OCR-Komponente.

Der erkannte Text wird als strukturierter String an das Backend übertragen, wo er zusammen mit dem Nutzerprofil für die KI-Analyse aufbereitet wird. Diese hybride Architektur optimiert sowohl die Geschwindigkeit als auch die Datensicherheit, da nur der extrahierte Text (nicht das Bild selbst) über das Netzwerk übertragen wird.

## 5.4 Kontextanreicherung durch GPS und Restaurant-Matching

Bei „MenuMate" dient GPS als wesentlicher Kontextsensor zur Standortbestimmung. Die Geolocator-Bibliothek erfasst die aktuellen GPS-Koordinaten des Nutzers mit hoher Genauigkeit und übermittelt diese an das Backend. Das System nutzt die OpenStreetMap Overpass API über einen OsmService, um Restaurants in der Nähe zu identifizieren und mit der lokalen Datenbank abzugleichen.

Wenn für ein Restaurant bereits Speisekartendaten in der zentralen SQL Server-Datenbank gespeichert sind, können diese direkt abgerufen werden, was dem Nutzer einen erneuten Scan erspart und die Analyse beschleunigt. Zudem ermöglicht die Standortfunktion die proaktive Suche nach Gastronomiebetrieben in unmittelbarer Nähe, deren Angebot mit dem persönlichen Nutzerprofil eine hohe Kompatibilität aufweist. Die Integration von Google Places API erweitert die Informationen um Öffnungszeiten, Bewertungen und weitere Kontextdaten.

## 5.5 Integration von KI-Modellen über Microsoft Semantic Kernel

Die Integration eines Large Language Models über Microsoft Semantic Kernel bildet das technologische Herzstück der Anwendung. Semantic Kernel fungiert als Orchestrierungs-Framework, das eine einheitliche Abstraktionsschicht über verschiedene LLM-Anbieter legt. Die Anwendung unterstützt sowohl cloud-basierte Modelle (OpenAI GPT-4, GPT-4o-mini) als auch selbst gehostete vLLM-Instanzen, die eine OpenAI-kompatible REST-API bereitstellen.

Der erkannte Speisekartentext wird nach dem OCR-Schritt zusammen mit dem Nutzerprofil (Allergien, Ernährungsform, medizinische Regeln) als strukturierter JSON-Kontext an das LLM gesendet. Durch sorgfältiges Prompt Engineering wird das Modell befähigt, auch implizite Risiken zu erkennen – das heißt, Zutaten, die üblicherweise in einem Gericht enthalten sind, aber nicht explizit auf der Speisekarte aufgeführt sind. Ein Beispiel ist das Gericht „Pad Thai": Die KI identifiziert die wahrscheinliche Verwendung von Fischsauce, Eiern oder Erdnussöl und bewertet das Gericht für Nutzer mit entsprechenden Allergien oder veganem Profil mit einer Wahrscheinlichkeit von bis zu 95 % als ungeeignet.

Die Antwort des LLMs erfolgt in einem strukturierten JSON-Format mit Feldern für Eignung (fit: low/medium/high), Konfidenzwert (confidence: 0-100), Begründungen (reasons) und Warnungen (warnings). Diese strukturierte Ausgabe wird durch die .NET-API validiert und an das Flutter-Frontend zurückgeliefert.

## 5.6 Datenhaltung und Sicherheitsaspekte

Da „MenuMate" sensible Gesundheits- und Ernährungsinformationen verarbeitet, müssen diese Daten den strengen Anforderungen der DSGVO für besondere Kategorien personenbezogener Daten (Art. 9 DSGVO) entsprechen.

**Datenbank-Architektur:**
Das System speichert alle Daten in einer relationalen SQL Server-Datenbank, die über .NET Aspire automatisch als Container bereitgestellt wird. Die Datenbank umfasst folgende Tabellen:

- **Users & UserProfile**: Nutzerkonten mit Allergien, Ernährungspräferenzen und Zielen
- **AnalysisHistory**: Verlauf aller durchgeführten Speisekarten-Analysen
- **ChatConversations & ChatMessages**: KI-Chat-Verläufe für erweiterte Beratung
- **Restaurants & RestaurantMenus**: Standortbezogene Restaurantdaten mit gespeicherten Speisekarten

**Verschlüsselung sensibler Benutzerdaten:**
Da Gesundheitsinformationen wie Allergien, religiöse Ernährungsvorschriften und medizinische Präferenzen zur Kategorie besonders sensibler personenbezogener Daten gemäß Art. 9 DSGVO gehören, implementiert „MenuMate" eine robuste Verschlüsselungslösung auf Datenbankebene:

- **Per-User-Verschlüsselung**: Jeder Nutzer erhält einen individuellen Encryption Key, der aus der Firebase UID (User ID) und einem Master Key deterministisch abgeleitet wird. Dies gewährleistet, dass die Daten eines Nutzers nur mit seinem spezifischen Schlüssel entschlüsselt werden können.

- **AES-256-GCM-Algorithmus**: Die Verschlüsselung erfolgt mit dem Advanced Encryption Standard in Galois/Counter Mode (AES-256-GCM), der sowohl Vertraulichkeit als auch Authentizität (Schutz vor Manipulation) bietet. Die Schlüssellänge von 256 Bit entspricht höchsten Sicherheitsstandards.

- **Geräteübergreifende Verfügbarkeit**: Da der Encryption Key aus der Firebase UID abgeleitet wird, kann der Nutzer auf jedem Gerät, auf dem er sich mit demselben Google-Account anmeldet, auf seine verschlüsselten Daten zugreifen. Die Schlüsselableitung erfolgt transparent während der Authentifizierung – der Nutzer benötigt kein separates Passwort für die Entschlüsselung.

- **Key Derivation mit HMAC-SHA256**: Die Ableitung des User Keys erfolgt mittels HMAC-SHA256, einer kryptografisch sicheren Hash-Funktion. Der Master Key wird mit der Firebase UID kombiniert, sodass jeder Nutzer einen eindeutigen, aber reproduzierbaren Schlüssel erhält.

- **Keine Schlüsselspeicherung**: Die User-spezifischen Encryption Keys werden nie in der Datenbank gespeichert, sondern bei jedem API-Request neu aus der Firebase UID abgeleitet. Dies reduziert das Risiko eines Schlüsselverlusts erheblich.

- **Datenformat**: Verschlüsselte Felder werden als Base64-kodierte Strings gespeichert, die den Nonce (12 Bytes für GCM), den Authentication Tag (16 Bytes) und den Ciphertext enthalten. Dies garantiert die Integrität der Daten.

In der Datenbank werden die Felder `AllergienEncrypted`, `PraeferenzenEncrypted`, `ZieleEncrypted` und `ReligionEncrypted` als verschlüsselte Strings abgelegt. Die Verschlüsselung und Entschlüsselung erfolgt transparent im EncryptionService des Backends, sodass die API-Controller mit den Klartextdaten arbeiten können.

**Authentifizierung und Autorisierung:**
Die Authentifizierung erfolgt über Firebase Authentication. Nutzer melden sich mit E-Mail/Passwort oder Google Sign-In an. Das Flutter-Frontend erhält ein Firebase ID-Token, das bei jeder API-Anfrage im Authorization-Header mitgesendet wird. Das Backend validiert dieses Token mittels Firebase Admin SDK und extrahiert die User-ID und E-Mail-Adresse für die Zuordnung zu den Datenbankeinträgen. Alle API-Endpunkte sind mit dem `[Authorize]`-Attribut geschützt.

Die Firebase UID dient gleichzeitig als Basis für die Verschlüsselungsschlüssel, wodurch eine enge Kopplung zwischen Authentifizierung und Datenverschlüsselung entsteht. Ohne gültige Firebase-Authentifizierung können die verschlüsselten Profildaten nicht entschlüsselt werden.

**Datenschutz-Prinzipien:**

- **Verschlüsselung at Rest**: Sensitive Gesundheitsdaten werden niemals unverschlüsselt in der Datenbank gespeichert, was vor unbefugtem Zugriff bei Datenbankexfiltration schützt.
- **Zweckbindung**: GPS-Standortdaten werden ausschließlich für Restaurant-Matching und Umkreissuche verwendet, nicht für Tracking oder Profiling.
- **Anonymisierung**: Gespeicherte Speisekarten sind ausschließlich dem Restaurant-Standort zugeordnet, ohne Verknüpfung zu individuellen Nutzern.
- **Datensparsamkeit**: Bilder werden nicht auf Servern gespeichert, nur der extrahierte OCR-Text.
- **Transparenz**: Nutzer können ihre Profilinformationen jederzeit einsehen und anpassen.

**Secret Management:**
API-Schlüssel und Credentials werden über .NET User Secrets (Entwicklung) und Azure Key Vault (Produktion) verwaltet. Das .NET Aspire AppHost injiziert diese Secrets als verschlüsselte Umgebungsvariablen in die laufenden Container, ohne sie in Quellcode oder Konfigurationsdateien zu exponieren. Der Master Key für die Benutzerdatenverschlüsselung wird ebenfalls über diesen Mechanismus verwaltet und niemals im Quellcode hinterlegt.

## 5.7 Nutzung von Sensoren und nativen Schnittstellen im Commerce-Kontext

„MenuMate" stellt ein hervorragendes Beispiel für eine wertschöpfende Nutzung nativer Mobiltechnologie im Bereich Commerce dar:

**Kamera als primärer Eingabekanal:**
Die Gerätekamera fungiert als nahtloser Übergang von der physischen zur digitalen Welt. Statt mühsamer manueller Dateneingabe ermöglicht die Kamera-Integration die Erfassung kompletter Speisekarten in Sekunden. Die Image Picker-Integration unterstützt sowohl direkte Aufnahmen als auch den Import aus der Galerie.

**On-Device ML mit Google ML Kit:**
Die lokale Texterkennung auf dem Gerät bietet nicht nur hohe Geschwindigkeit, sondern auch Datenschutz-Vorteile, da Bilder das Gerät nicht verlassen. Google ML Kit nutzt optimierte On-Device-Modelle für präzise Texterkennung in verschiedenen Sprachen und Schriftarten.

**GPS als Kontext-Enabler:**
In Verbindung mit der GPS-Verortung entsteht ein unmittelbarer Mehrwert direkt am „Point of Experience", dem Restauranttisch. Die mobile Nutzungssituation ist die eigentliche Quelle des Nutzens, da dieser spezifische Kontext (physische Präsenz im Restaurant mit Bedarf nach sofortiger Entscheidungshilfe) für stationäre Lösungen nicht reproduzierbar ist.

**Native Performance:**
Durch die native Kompilierung von Flutter-Code und die Integration platform-spezifischer Plugins erreicht die Anwendung eine flüssige 60fps-Performance und ein natives Look-and-Feel auf beiden Plattformen (iOS und Android), was für die Nutzererfahrung entscheidend ist.

Diese Integration multipler Sensoren und nativer APIs schafft ein nahtloses Nutzererlebnis, das die Stärken mobiler Endgeräte optimal ausnutzt und einen echten Mehrwert im Restaurant-Kontext liefert.
