# Faces — Xcode Setup

## Bestanden
Kopieer deze 6 Swift-bestanden in je Xcode project:

1. `FacesApp.swift` — App entry point
2. `Models.swift` — SwiftData modellen
3. `ContentView.swift` — Klassenlijst + navigatie
4. `ClassDetailView.swift` — Klasdetail, foto importeren, gezichtsdetectie
5. `FaceTaggingView.swift` — Interactief gezichten taggen
6. `FlashcardView.swift` — Flashcards met spaced repetition
7. `Extensions.swift` — Color(hex:) helper

## Xcode project aanmaken

1. Xcode → File → New → Project
2. Kies **App** (iOS)
3. Product Name: `Faces`
4. Interface: **SwiftUI**
5. Storage: **SwiftData**
6. Minimum Deployment: **iOS 17.0**

## Bestanden toevoegen

1. Verwijder het automatisch aangemaakte `ContentView.swift` en `[AppNaam]App.swift`
2. Drag & drop alle 7 bestanden in het project navigator
3. Zorg dat "Copy items if needed" aangevinkt is
4. Target membership: je app target

## Permissies (Info.plist)

Voeg toe aan je `Info.plist`:
```
Key: Privacy - Photo Library Usage Description
Value: Faces gebruikt je fotobibliotheek om een klasfoto te importeren.
```

## Frameworks

Geen extra dependencies nodig. De app gebruikt enkel:
- SwiftUI (ingebouwd)
- SwiftData (ingebouwd, iOS 17+)
- Vision (ingebouwd)
- PhotosUI (ingebouwd)

## Testen

- Gebruik een **echte iPhone** voor gezichtsdetectie (Vision werkt ook op simulator maar is trager)
- Importeer een groepsfoto met duidelijk zichtbare gezichten
- Tik op elk groen kader om een naam toe te kennen

## Bekende beperkingen (PoC)

- Gezichten die sterk wegkijken worden mogelijk niet gedetecteerd → manueel toevoegen (nog niet geïmplementeerd)
- Klasfoto wordt niet opgeslagen tussen sessies (SwiftData slaat leerlingen op, niet de originele foto)
- Geen iCloud sync (bewust, alles lokaal)
