# Système d'Authentification Planningo

Ce document décrit l'implémentation du système d'authentification pour l'application Planningo.

## 🚀 Fonctionnalités Implémentées

### Backend (Node.js + Express + MongoDB)

1. **Middleware d'authentification** (`backend/middleware/auth.js`)
   - Vérification des tokens JWT
   - Protection des routes
   - Génération de tokens

2. **Contrôleur d'authentification** (`backend/controllers/auth.controller.js`)
   - `register` : Inscription d'un nouvel utilisateur
   - `login` : Connexion utilisateur
   - `getMe` : Récupération des informations de l'utilisateur connecté
   - `logout` : Déconnexion

3. **Routes d'authentification** (`backend/routes/auth.routes.js`)
   - `POST /api/auth/register` : Inscription
   - `POST /api/auth/login` : Connexion
   - `GET /api/auth/me` : Informations utilisateur (protégé)
   - `POST /api/auth/logout` : Déconnexion (protégé)

4. **Modèle User mis à jour** (`backend/models/User.js`)
   - Champ password avec `select: false`
   - Hachage automatique des mots de passe

### Frontend (Flutter)

1. **Service d'authentification** (`frontend/lib/services/auth_service.dart`)
   - Gestion des appels API
   - Stockage local des tokens
   - Vérification de l'état de connexion

2. **Écran de connexion** (`frontend/lib/screens/login_screen.dart`)
   - Interface moderne avec gradient
   - Validation des champs
   - Gestion des erreurs

3. **Écran d'inscription** (`frontend/lib/screens/register_screen.dart`)
   - Formulaire complet avec validation
   - Sélection de localisation
   - Confirmation de mot de passe

4. **Gestion de l'état d'authentification** (`frontend/lib/main.dart`)
   - Vérification automatique de l'état de connexion
   - Redirection appropriée
   - Écran de chargement

## 🔧 Installation et Configuration

### Backend

1. **Installer les dépendances** :
```bash
cd backend
npm install bcryptjs jsonwebtoken
```

2. **Variables d'environnement** (optionnel) :
Créez un fichier `.env` dans le dossier `backend` :
```env
JWT_SECRET=votre-secret-jwt-super-securise
MONGODB_URI=mongodb://localhost:27017/planningo
PORT=5050
```

3. **Démarrer le serveur** :
```bash
npm run dev
```

### Frontend

1. **Installer les dépendances** :
```bash
cd frontend
flutter pub get
```

2. **Configurer l'URL du backend** :
Modifiez `frontend/lib/services/auth_service.dart` si nécessaire :
```dart
static const String baseUrl = 'http://localhost:5050/api';
```

3. **Lancer l'application** :
```bash
flutter run
```

## 📱 Utilisation

### Inscription
1. Ouvrir l'application
2. Cliquer sur "S'inscrire"
3. Remplir le formulaire :
   - Nom complet
   - Email valide
   - Mot de passe (minimum 6 caractères)
   - Confirmer le mot de passe
   - Définir la localisation (optionnel)
4. Cliquer sur "S'inscrire"

### Connexion
1. Ouvrir l'application
2. Entrer email et mot de passe
3. Cliquer sur "Se connecter"

### Déconnexion
1. Dans l'écran principal, cliquer sur l'icône de déconnexion (🔓)
2. L'utilisateur sera redirigé vers l'écran de connexion

## 🔒 Sécurité

- **Mots de passe** : Hachés avec bcrypt (salt rounds: 10)
- **Tokens JWT** : Expiration de 30 jours
- **Validation** : Côté client et serveur
- **Stockage local** : Tokens sécurisés dans SharedPreferences

## 🛠️ API Endpoints

### Public
- `POST /api/auth/register` - Inscription
- `POST /api/auth/login` - Connexion

### Protégé (nécessite token)
- `GET /api/auth/me` - Informations utilisateur
- `POST /api/auth/logout` - Déconnexion

### Format des requêtes

#### Register
```json
{
  "name": "John Doe",
  "email": "john@example.com",
  "password": "password123",
  "location": {
    "type": "Point",
    "coordinates": [2.3522, 48.8566]
  }
}
```

#### Login
```json
{
  "email": "john@example.com",
  "password": "password123"
}
```

### Format des réponses

#### Succès
```json
{
  "success": true,
  "message": "Utilisateur créé avec succès",
  "token": "jwt_token_here",
  "user": {
    "_id": "user_id",
    "name": "John Doe",
    "email": "john@example.com",
    "location": {...},
    "preferences": [],
    "availability": []
  }
}
```

#### Erreur
```json
{
  "message": "Email ou mot de passe incorrect"
}
```

## 🎨 Interface Utilisateur

- **Design moderne** avec gradients et ombres
- **Validation en temps réel** des champs
- **Indicateurs de chargement** pendant les requêtes
- **Messages d'erreur** clairs et informatifs
- **Navigation fluide** entre les écrans

## 🔄 Flux d'Application

1. **Démarrage** → Vérification de l'état d'authentification
2. **Non connecté** → Écran de connexion
3. **Connecté** → Écran principal (liste des utilisateurs)
4. **Déconnexion** → Retour à l'écran de connexion

## 🚨 Gestion des Erreurs

- **Erreurs réseau** : Messages informatifs
- **Erreurs de validation** : Affichage sous les champs
- **Erreurs d'authentification** : Redirection automatique
- **Tokens expirés** : Déconnexion automatique

## 📝 Notes de Développement

- Le système utilise JWT pour l'authentification
- Les mots de passe sont hachés avant stockage
- L'état d'authentification est persistant
- Les routes protégées nécessitent le header `Authorization: Bearer <token>`
- La localisation est optionnelle lors de l'inscription 

## Génération automatique de programme week-end/jours off

### Backend
- Endpoint : `POST /api/program/generate` (authentification requise)
- Retourne : un planning personnalisé d'activités selon les préférences, disponibilités et localisation de l'utilisateur.
- Exemple de réponse :
```json
{
  "planning": [
    { "title": "Marche en forêt", "date": "2024-07-20T10:00:00Z", "category": "Marche" },
    { "title": "Brunch collectif", "date": "2024-07-20T12:30:00Z", "category": "Brunch" },
    { "title": "Atelier photo", "date": "2024-07-20T15:00:00Z", "category": "Atelier" }
  ]
}
```

### Frontend Flutter
- Un bouton "Générer mon programme week-end" est disponible sur l'écran principal.
- Le planning généré s'affiche dans une boîte de dialogue avec la liste des activités personnalisées.
- Nécessite d'être connecté (token stocké dans FlutterSecureStorage). 