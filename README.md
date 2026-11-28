# Demande d'accès – Camusat (Flutter)

Application web + Android + iOS pour générer le message « Demande d'accès » et l'envoyer sur WhatsApp.

## Fonctionnalités
- **Société** : fixe (camusat)
- **Site** : saisie avec suggestions en direct (recherche sans accents, insensible à la casse), ou choix dans la liste
- **Techniciens (FME)** : liste complète avec cases à cocher + filtre de recherche + puces des noms cochés
- **Motif** : saisie libre
- **Ticket** : liste déroulante (Refueling, Maintenance préventive, Maintenance curative, Commissioning)
- **ETA** : numérique (minutes)
- **Véhicule** : saisie libre
- **Date** : automatique (jour courant)
- Boutons : **Envoyer sur WhatsApp** (choix du groupe dans WhatsApp), **Copier**, **Partager**

## Format généré
```
Demande d'accès
Société : camusat
Site : ...
Techniciens : nom1, nom2
Motif : ...
Ticket : ...
ETA : 30 min
Véhicule : ...
Date : 28/11/2026
```

## Installation
Flutter doit être installé (https://docs.flutter.dev/get-started/install).

```bash
cd camusat_acces
flutter create . --platforms=web,android,ios   # génère les dossiers de plateformes (garde lib/ et pubspec.yaml)
flutter pub get
dart run flutter_launcher_icons   # applique le logo comme icône (Android, iOS, favicon web)
```

## Lancer / construire
```bash
flutter run -d chrome          # web
flutter run                    # téléphone branché (Android / iOS)
flutter build web              # dossier build/web à héberger
flutter build apk --release    # Android
flutter build ios --release    # iOS (nécessite un Mac + Xcode)
```

## Android : ouverture de WhatsApp
Dans `android/app/src/main/AndroidManifest.xml`, ajouter avant `<application>` :
```xml
<queries>
  <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
</queries>
```
## iOS : ouverture de WhatsApp
Dans `ios/Runner/Info.plist` :
```xml
<key>LSApplicationQueriesSchemes</key>
<array><string>https</string><string>whatsapp</string></array>
```

## Modifier les listes
Éditez `assets/sites.txt` et `assets/fme.txt` (un nom par ligne), puis relancez l'app.

## Note sur le groupe WhatsApp
WhatsApp n'autorise pas l'envoi automatique vers un groupe précis depuis une app externe : le bouton ouvre WhatsApp avec le message prêt, et vous choisissez le groupe puis validez.
