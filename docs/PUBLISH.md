# friedn im Google Play Store

## Termin und Produktionszugang

Beim ersten Release zuerst im Dashboard der Play Console prüfen, ob der Produktions-Track freigeschaltet ist. Für persönliche Konten, die nach dem 13. November 2023 erstellt wurden, verlangt Google für die Freischaltung einen geschlossenen Test mit mindestens zwölf Testern, die 14 Tage durchgehend angemeldet bleiben. Danach folgt die Prüfung des Antrags. Google nennt dafür üblicherweise bis zu sieben Tage. Die Prüfung des Releases kann zusätzliche Zeit benötigen. Wenn die 14 Tage am 14. Dezember 2026 erst beginnen, enden sie frühestens am 28. Dezember. Ein öffentlicher Start bis zum 31. Dezember ist dann nicht verlässlich planbar. Einen geschlossenen Test im Dezember starten und währenddessen das Testerfeedback dokumentieren. [Testanforderungen](https://support.google.com/googleplay/android-developer/answer/14151465)

## Checkliste zur Veröffentlichung

### 1. Play Console und Produktionszugang

- [ ] In der [Play Console](https://play.google.com/console) anmelden oder ein Entwicklerkonto registrieren. Die im Dashboard angezeigte Identitäts- und gegebenenfalls Geräteverifizierung abschließen.
- [ ] Kostenlose Android-App **friedn** anlegen. Beim ersten Bundle-Upload die Paket-ID `com.friedn.friedn` prüfen.
- [ ] Prüfen, ob der Produktions-Track freigeschaltet ist. Falls Google einen geschlossenen Test verlangt, jetzt mindestens zwölf Tester mit kompatiblem NFC-Gerät und Tag organisieren. [Testanforderungen](https://support.google.com/googleplay/android-developer/answer/14151465)

### 2. Bundle und Gerätetests

- [x] Release-Kandidat `1.0.1+2` als signiertes AAB gebaut und lokal validiert. Datei: `build/app/outputs/bundle/release/app-release.aab`.
- [x] Ziel-API 36 und 16-KB-Ausrichtung lokal geprüft. [Ziel-API](https://support.google.com/googleplay/android-developer/answer/11926878) · [16-KB-Anforderung](https://developer.android.com/guide/practices/page-sizes)
- [x] `flutter analyze` und alle acht automatisierten Tests für den Release-Kandidaten ausgeführt.
- [ ] Play App Signing einrichten und prüfen, ob das Zertifikat des Bundles zum vorgesehenen Upload-Schlüssel passt. Bei einem neuen Upload gegebenenfalls den Versionscode erhöhen. [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756)
- [ ] Die [Gerätematrix](#überprüfung-auf-echten-geräten) auf einem Android-16-Gerät und einem weiteren unterstützten Gerät abarbeiten.

### 3. Store-Eintrag und Prüfung durch Google

- [x] Englischen Store-Text und [Datenschutzerklärung](PRIVACY.md) vorbereitet. Der Datenschutztext ist in der App abrufbar.
- [x] Accessibility-Dialog mit Erklärung und ausdrücklicher Zustimmung vor dem Öffnen der Android-Einstellungen umgesetzt.
- [ ] Datenschutzerklärung unter einer dauerhaft öffentlichen URL ohne Anmeldung veröffentlichen. Vor Veröffentlichung eine direkte Datenschutz-Kontaktmöglichkeit und den in Google Play angezeigten App- oder Entwicklernamen in den Text aufnehmen. Angaben zu Aufbewahrung und Löschung prüfen und die URL in der Play Console hinterlegen. [Datenschutzanforderungen](https://support.google.com/googleplay/android-developer/answer/10144311)
- [ ] Store-Text und Support-E-Mail eintragen. App-Symbol (512 × 512), Feature-Grafik (1024 × 500) und mindestens zwei aktuelle Handy-Screenshots hochladen. [Store-Grafiken](https://support.google.com/googleplay/android-developer/answer/9866151)
- [ ] Data Safety, Inhaltsbewertung, Zielgruppe, Werbung und App-Zugriff ausfüllen. Die Angaben zum Datenschutz mit dem eingereichten Bundle abgleichen.
- [ ] Accessibility als Produktivitätsfunktion und den Vordergrunddienst als `specialUse` deklarieren. Für die Review Einwilligung, Aktivierung, App-Sperre und tatsächlichen Einsatz des Vordergrunddienstes im Video zeigen. Unter „App-Zugriff“ englische Schritt-für-Schritt-Anweisungen für Einrichtung, NFC-Registrierung und Sperrtest eintragen. Das benötigte NFC-Gerät und den physischen Tag nennen. Review-Video ohne Zugangshürde bereitstellen. [App für die Prüfung vorbereiten](https://support.google.com/googleplay/android-developer/answer/9859455) [Accessibility-Deklaration](https://support.google.com/googleplay/android-developer/answer/10964491) · [Vordergrunddienste](https://support.google.com/googleplay/android-developer/answer/13392821)

### 4. Test-Track und Veröffentlichung

- [ ] AAB im passenden Test-Track hochladen. App Bundle Explorer und verfügbare Vorabprüfungen kontrollieren.
- [ ] Falls vorgeschrieben, mindestens zwölf Tester 14 Tage durchgehend im geschlossenen Test behalten. Rückmeldungen und daraus entstandene Änderungen dokumentieren. Danach Produktionszugang beantragen.
- [ ] Bei freigeschaltetem Produktions-Track Länder und Regionen, Listungssprache und Release-Hinweise prüfen. Das tatsächlich getestete Bundle aus dem Test-Track übernehmen. Falls es Änderungen gab, den neuen Build vor der Einreichung erneut prüfen.
- [ ] Produktionsrelease zur Prüfung einreichen und den Status in der Veröffentlichungsübersicht verfolgen. Bei der allerersten Veröffentlichung steht „Managed Publishing“ laut Google noch nicht zur Verfügung. Keinen festen Starttag zusagen, solange die Prüfung läuft. [Veröffentlichungssteuerung](https://support.google.com/googleplay/android-developer/answer/9859654)
- [ ] Sobald der Eintrag öffentlich ist, Sichtbarkeit in den gewählten Ländern, Installation über Google Play und die erste NFC-Sperre prüfen. In den ersten Tagen Android Vitals auf Abstürze und ANRs sowie Support-Anfragen kontrollieren.

## Englischer Store-Eintrag

**Name** friedn

**Kurzbeschreibung** Block distracting apps with an NFC tag and a focus timer.

**Beschreibung**

Choose which apps distract you, then use an NFC card, sticker, or keychain to control your focus sessions. When you open a blocked app during a session, friedn shows a lock screen. You can also set a timer and see how much focus time you have logged.

friedn uses Android Accessibility to detect which app opens and check it against your list. Your settings and focus history stay on your device. You need an Android phone with NFC and a physical NFC tag.

## Überprüfung auf echten Geräten

| Funktion | Erwartung |
| --- | --- |
| Neuinstallation und Berechtigungen | Abbrechen im Accessibility-Dialog öffnet keine Einstellungen. Nach Zustimmung lässt sich der Dienst aktivieren. Setup zeigt den Status nach Rückkehr korrekt an. |
| App-Auswahl | Startbare Apps erscheinen. Auswahl, Alle auswählen und Leeren werden gespeichert. Eine aktive Sperre erlaubt keine Entfernung gesperrter Apps. |
| NFC | Tag registrieren, erneut öffnen und Registrierung prüfen. Registrierter Tag startet und beendet die Sperre im vorgesehenen Ablauf. Ein fremder Tag ändert den Sperrstatus nicht. |
| App-Sperre | Gesperrte App aus Launcher und Übersicht öffnen. Sperrbildschirm erscheint. Ungesperrte Apps bleiben zugänglich. |
| Timer und Statistik | Fokus-Timer starten, friedn in den Hintergrund legen und den Ablauf prüfen. Nach Ende ist die App wieder zugänglich. Sitzungsstatistik prüfen. |
| Neustart | Während einer Sperre neu starten. Sperre und Timer sind aus. Tag und App-Auswahl bleiben gespeichert. |
| Android-Kompatibilität | Auf einem Android-16-Gerät und einem weiteren unterstützten Gerät prüfen. App-Bundle im Play App Bundle Explorer auf 16-KB-Unterstützung prüfen. |
