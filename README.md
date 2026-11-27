# Azura — Premium Mobile Banking & Smart Wallet App

A **next-generation mobile banking and smart wallet application** crafted with Flutter and Dart, featuring a cinematic launch sequence, split-block bank cards with sculpted 3D artwork, a fluid money transfer flow, visual spending analytics, and a built-in AI assistant. This is a demo project: all data is fictional and no real money is involved.

---

## Features

- **Cinematic Preloader & Onboarding** – Animated launch sequence where the star emblem draws itself, orbiting arcs revolve and the brand name rises letter by letter, followed by a dark welcome screen with floating liquid-chrome artwork and a single call to action.
- **Elegant Home Dashboard** – Total balance with rolling digits, horizontally scrollable split-block cards, notification center, and a transactions sheet gliding over the cards.
- **Vertical 3D Card Carousel** – Five portrait cards with depth and rotation transitions, tap-to-flip card details, a frost animation when freezing a card, and one-touch card number copy.
- **Card Security & Spending Controls** – Adjustable monthly limit slider, contactless and online payment toggles, and instant freeze / unfreeze that blocks any payment from a frozen card.
- **Fluid Money Transfer** – Recipient selection, debit card picker, custom keypad with cents support, live balance validation, zero commission, and a confirmation step before any transfer.
- **Animated Payment Success** – Full choreography combining a Lottie payment animation, a drawn checkmark seal, confetti burst, counting amount and sliding receipt.
- **Visual Spending Analytics** – Weekly view with segmented daily bars and category chips, monthly donut chart with tap-to-focus categories, and a savings goal tracker.
- **Azura AI Assistant** – Local rule-based demo agent that analyses spending, gives the balance and IBAN, and prepares card freezes or transfers, always waiting for user confirmation before acting.
- **Persistent Bottom Navigation** – Clean 4-tab bottom navigation bar (*Accueil*, *Envoyer*, *Analyses*, *Réglages*) with animated active states.
- **Personal Settings Hub** – Account profile, hide balance option, payment alerts, card management, IBAN sharing, and a searchable transaction history with filters.

---

## Technologies Used

- **Flutter SDK** – High-performance cross-platform framework delivering smooth native rendering and responsive UI layouts.
- **Dart** – Strongly-typed language structuring a clean layered architecture (data, domain, UI) and robust data models, with all amounts stored in cents.
- **Google Fonts** – Modern typography pairing **Urbanist** for the interface and **DM Mono** for amounts and branding.
- **Lottie & Bespoke Animations** – Vector animations combined with custom `AnimationController` choreographies, `CustomPainter` effects and 3D transforms.
- **Provider & MVVM Architecture** – `ChangeNotifier` view models on top of a repository layer for predictable state management.
- **Device Preview** – Real-time device frame simulation on desktop and web, automatically disabled in release builds.

---

## Preview

<p align="center">
  <img src="assets/Preview-img/view-1.png" width="380" alt="Azura Preview 1" />
  <img src="assets/Preview-img/view-2.png" width="380" alt="Azura Preview 2" />
</p>

<p align="center">
  <img src="assets/Preview-img/view-3.png" width="380" alt="Azura Preview 3" />
  <img src="assets/Preview-img/view-4.png" width="380" alt="Azura Preview 4" />
</p>

<p align="center">
  <img src="assets/Preview-img/view-5.png" width="380" alt="Azura Preview 5" />
  <img src="assets/Preview-img/view-6.png" width="380" alt="Azura Preview 6" />
</p>
# azura
