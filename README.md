<div align="center">
  <img src="./logo.jpg" alt="Kodeji Logo" width="180" />

# Kodeji

**Application mobile de micro-apprentissage pour développeurs**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Node.js](https://img.shields.io/badge/Node.js-Express-339933?logo=node.js&logoColor=white)](https://nodejs.org)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL-3ECF8E?logo=supabase&logoColor=white)](https://supabase.com)
[![Firebase](https://img.shields.io/badge/Firebase-FCM-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Groq](https://img.shields.io/badge/Groq-LLaMA_3.3_70B-F55036?logo=groq&logoColor=white)](https://groq.com)

*Un concept par jour. Une compétence à la fois.*

</div>

---

## 📖 Vue d'ensemble

**Kodeji** est une application mobile de micro-apprentissage destinée aux développeurs qui souhaitent progresser régulièrement sur **Flutter** et **Angular**. Chaque jour, l'IA génère un concept technique approfondi, un quiz de validation et un défi pratique — directement dans votre poche.

L'application repose sur la science de la mémorisation : **Active Recall** (rappel actif avant révélation) et **Répétition Espacée** (algorithme SM-2 / Anki) pour maximiser la rétention sur le long terme.

---

## ✨ Fonctionnalités principales

| Fonctionnalité | Description |
|---|---|
| 🧠 **Concept du jour** | Génération IA d'un concept technique avancé avec explication, exemple de code et défi journalier |
| 🔁 **Active Recall** | Une question provocatrice est posée avant la révélation de la réponse pour stimuler la mémoire |
| 🃏 **Répétition Espacée** | Algorithme SM-2 (Anki) : les concepts reviennent au bon moment selon votre niveau de maîtrise |
| 🎯 **Quiz interactif** | Questionnaire généré par IA pour valider la compréhension d'un concept |
| 💬 **Chat IA** | Assistant conversationnel contextuel pour approfondir un sujet |
| 📊 **Suivi de progression** | Statistiques personnelles : concepts appris, maîtrisés, historique des quiz, timeline de maîtrise |
| 🔔 **Notifications Push** | Rappels quotidiens via Firebase Cloud Messaging (FCM) pour maintenir la régularité |
| 🌍 **Multilingue** | Support Français 🇫🇷 et Anglais 🇬🇧 |
| ⚡ **Cache intelligent** | Les concepts générés sont mis en cache dans Supabase pour éviter les coûts API redondants |

---

## 🏗️ Architecture

```
Kodeji/
├── backend/          # API REST Node.js / Express
│   ├── controllers/  # Logique métier (concept, quiz, chat, user, spaced-rep)
│   ├── services/     # Intégrations externes (Groq AI, Firebase FCM)
│   ├── routes/       # Définition des endpoints API
│   ├── config/       # Configuration Supabase
│   ├── database/     # Scripts SQL de migration
│   └── server.js     # Point d'entrée du serveur
│
└── frontend/         # Application Flutter (iOS, Android, Web)
    └── lib/
        ├── core/     # Thème, providers, réseau, modèles, localisation
        └── features/ # Modules fonctionnels (home, concept, quiz, chat, progression)
```

### Stack technique

**Frontend**
- [Flutter](https://flutter.dev) (Dart `^3.9.2`) — cible iOS, Android et Web
- [Riverpod](https://riverpod.dev) `^3.3.2` — gestion d'état réactive
- [Firebase Messaging](https://firebase.google.com) — notifications push FCM
- [Flutter Markdown](https://pub.dev/packages/flutter_markdown) — rendu riche du contenu IA
- [Google Fonts](https://pub.dev/packages/google_fonts) — typographie premium

**Backend**
- [Node.js](https://nodejs.org) + [Express](https://expressjs.com) `^4.19`
- [Groq SDK](https://console.groq.com) — LLM ultra-rapide (LLaMA 3.3 70B)
- [Supabase JS](https://supabase.com) — base de données PostgreSQL + API
- [Firebase Admin](https://firebase.google.com/docs/admin) — envoi FCM côté serveur
- [ws](https://github.com/websockets/ws) — support WebSocket

---

## 🚀 Démarrage rapide

### Prérequis

- **Node.js** ≥ 18
- **Flutter SDK** ≥ 3.9.2
- Un projet **Supabase** configuré
- Un projet **Firebase** avec FCM activé
- Une clé API **Groq**

---

### 1. Backend

```bash
cd backend
cp .envexemple .env
# Remplissez les variables dans .env
npm install
npm run dev
```

**Variables d'environnement (`.env`)**

```env
PORT=5000
SUPABASE_URL=https://votre-id.supabase.co
SUPABASE_KEY=votre-cle-service-role
GROQ_API_KEY=votre-cle-api-groq
GROQ_MODEL=llama-3.3-70b-versatile
CRON_SECRET=votre-secret-cron
```

> **Firebase Admin** : Placez votre fichier `firebase-service-account.json` (téléchargé depuis la console Firebase) dans le dossier `backend/`.

**Initialisation de la base de données Supabase**

Exécutez le script SQL dans l'éditeur Supabase :

```bash
# Copiez le contenu et exécutez dans l'éditeur SQL Supabase
backend/database/progression.sql
```

Tables créées :
- `concepts` — concepts générés par l'IA
- `user_config` — token FCM et préférences utilisateur
- `spaced_repetition` — état SM-2 par concept et utilisateur
- `quiz_scores` — historique des scores de quiz
- `mastery_events` — jalons de maîtrise atteints

---

### 2. Frontend

```bash
cd frontend
flutter pub get
flutter run
```

> Assurez-vous que `google-services.json` (Android) et `GoogleService-Info.plist` (iOS) sont correctement placés dans les dossiers natifs.

---

## 📡 API Reference

| Méthode | Endpoint | Description |
|---|---|---|
| `POST` | `/api/concept` | Obtenir / générer le concept du jour |
| `POST` | `/api/quiz` | Générer un quiz sur un concept |
| `POST` | `/api/chat` | Envoyer un message à l'assistant IA |
| `POST` | `/api/user/config` | Enregistrer/mettre à jour la config utilisateur (token FCM) |
| `POST` | `/api/user/progression` | Récupérer les statistiques de progression |
| `POST` | `/api/quiz/score` | Sauvegarder un score de quiz |
| `POST` | `/api/spaced-repetition/review` | Enregistrer une révision (algorithme SM-2) |
| `POST` | `/api/spaced-repetition/due` | Obtenir les concepts à réviser aujourd'hui |
| `POST` | `/api/cron/generate` | *(Protégé)* Déclencher la génération quotidienne batch |
| `POST` | `/api/user/test-push` | *(Protégé)* Tester l'envoi d'une notification |
| `POST` | `/api/log` | Log client-side pour le débogage en production |
| `GET` | `/health` | Healthcheck du serveur |

> **Endpoints protégés** : Nécessitent le header `x-cron-secret: <CRON_SECRET>`.

**Exemple — Obtenir le concept du jour**

```json
// POST /api/concept
{
  "framework": "flutter",
  "language": "fr"
}

// Réponse
{
  "title": "Le cycle de vie des Widgets StatefulWidget",
  "active_recall_question": "Sans regarder la doc, dans quel ordre sont appelées initState, build et dispose ?",
  "explanation": "...",
  "code_example": "...",
  "key_point": "...",
  "daily_challenge": "...",
  "daily_challenge_solution": "...",
  "cached": false
}
```

---

## 🧮 Algorithme de Répétition Espacée (SM-2)

Kodeji implémente une variante de l'algorithme **SM-2** (popularisé par Anki) :

| Note | Signification | Effet sur l'intervalle |
|---|---|---|
| **1** — À revoir | Échec complet | Intervalle remis à 1 jour, ease factor − 0.2 |
| **2** — Difficile | Souvenir difficile | Intervalle × 1.2, ease factor − 0.15 |
| **3** — Correct | Bonne mémorisation | Intervalle × ease factor |
| **4** — Facile | Parfaite maîtrise | Intervalle × ease factor × 1.3, ease factor + 0.15 |

Un concept est considéré **maîtrisé** lorsque son intervalle dépasse **7 jours**. Un événement de maîtrise est alors enregistré dans `mastery_events`.

---

## 🔔 Notifications Push (FCM)

- Au démarrage, l'application enregistre son **token FCM** auprès du backend
- Un **job CRON** déclenche l'endpoint `/api/cron/generate` chaque matin pour :
  1. Générer les concepts pour toutes les combinaisons framework × langue
  2. Envoyer une notification push à tous les utilisateurs abonnés

---

## 🗺️ Feuille de route

Consultez [`docs/commercial-roadmap.md`](./docs/commercial-roadmap.md) pour les éléments de sécurité à compléter avant un déploiement public :

- [ ] Restriction CORS aux origines mobiles/web publiées
- [ ] Rate limiting des endpoints IA (`/api/chat`, `/api/quiz`, `/api/concept`)
- [ ] Authentification utilisateur (remplacer l'identité basée sur le token FCM)
- [ ] Validation des requêtes, monitoring et alertes de coûts
- [ ] Désactivation ou authentification de `/api/log` en production

---

## 📁 Structure détaillée

<details>
<summary><strong>Backend</strong></summary>

```
backend/
├── controllers/
│   ├── chatController.js            # Gestion du chat IA
│   ├── conceptController.js         # Génération & cache des concepts + cron
│   ├── quizController.js            # Génération de quiz
│   ├── spacedRepetitionController.js # Algorithme SM-2
│   └── userController.js            # Config, scores, progression
├── services/
│   ├── groqService.js               # Client Groq (JSON + chat)
│   └── notificationService.js       # Broadcast FCM
├── routes/
│   └── api.js                       # Routage Express
├── config/
│   └── supabase.js                  # Client Supabase
├── database/
│   └── progression.sql              # Migrations SQL
└── server.js                        # Entrée principale
```

</details>

<details>
<summary><strong>Frontend</strong></summary>

```
frontend/lib/
├── core/
│   ├── theme/        # AppTheme (dark mode)
│   ├── network/      # ApiClient (baseUrl, requêtes HTTP)
│   ├── providers/    # Providers Riverpod globaux (FCM token…)
│   ├── models/       # Modèles de données
│   └── localization/ # Gestion des langues
└── features/
    ├── home/         # Splash screen, navigation
    ├── concept/      # Affichage du concept du jour + active recall
    ├── quiz/         # Interface de quiz
    ├── chat/         # Assistant IA conversationnel
    └── progression/  # Dashboard de statistiques
```

</details>

---

## 📄 Licence

Ce projet est un prototype personnel à usage unique. Voir [`docs/commercial-roadmap.md`](./docs/commercial-roadmap.md) pour les conditions préalables à une release publique ou commerciale.

---

<div align="center">
  <sub>Fait avec ⚡ par <strong>Tchango Louis Miller</strong> — <em>Un concept par jour, une compétence à la fois.</em></sub>
</div>
