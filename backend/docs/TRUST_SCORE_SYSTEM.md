# Système de Trust Score - PlanninGo

## Vue d'ensemble

Le système de Trust Score est un mécanisme de réputation qui évalue la fiabilité des utilisateurs de PlanninGo basé sur leur comportement et leurs interactions dans l'application. Il influence les permissions et les capacités des utilisateurs.

## Fonctionnalités

### 1. Calcul du Trust Score

Le trust score est calculé sur une échelle de 0 à 100 basé sur plusieurs facteurs :

#### Facteurs pris en compte :
- **Taux de succès des événements** (30%) : Pourcentage d'événements créés qui ont eu au moins un participant
- **Taux de participation** (20%) : Pourcentage d'événements auxquels l'utilisateur a effectivement participé après s'être inscrit
- **Nombre de signalements** (-20%) : Impact négatif des signalements reçus
- **Avis positifs** (20%) : Nombre d'avis positifs reçus
- **Expérience** (10%) : Bonus basé sur le nombre total d'événements créés

#### Score de base :
- Nouveaux utilisateurs : 50/100
- Période de grâce : 40/100 minimum pour les comptes de moins de 30 jours

### 2. Niveaux de confiance

| Score | Niveau | Couleur | Description |
|-------|--------|---------|-------------|
| 80-100 | Excellent | #4CAF50 | Utilisateur très fiable |
| 60-79 | Bon | #8BC34A | Utilisateur fiable |
| 40-59 | Moyen | #FF9800 | Utilisateur moyennement fiable |
| 0-39 | Faible | #F44336 | Utilisateur peu fiable |

### 3. Permissions basées sur le Trust Score

| Permission | Score requis | Description |
|------------|--------------|-------------|
| Créer un événement | 30+ | Permission de base |
| Créer un événement premium | 60+ | Événements avec fonctionnalités avancées |
| Modérer des événements | 80+ | Capacités de modération |
| Inviter des utilisateurs | 40+ | Envoyer des invitations |

### 4. Limites d'événements par semaine

| Score | Limite hebdomadaire |
|-------|-------------------|
| 70+ | 10 événements |
| 50-69 | 5 événements |
| 30-49 | 3 événements |
| <30 | 1 événement |

## API Endpoints

### Obtenir le trust score d'un utilisateur
```
GET /api/trust-score/:userId
```

### Recalculer le trust score
```
POST /api/trust-score/:userId/recalculate
```

### Ajouter un avis positif
```
POST /api/trust-score/:userId/review
Body: { "reviewerId": "userId" }
```

### Signaler un utilisateur
```
POST /api/trust-score/:userId/report
Body: { "reporterId": "userId", "reason": "string" }
```

### Vérifier les permissions de création d'événement
```
GET /api/trust-score/:userId/can-create-event
```

### Obtenir le niveau de confiance
```
GET /api/trust-score/:userId/level
```

### Obtenir des recommandations
```
GET /api/trust-score/:userId/recommendations
```

### Obtenir les permissions
```
GET /api/trust-score/:userId/permissions
```

### Mettre à jour les facteurs
```
PUT /api/trust-score/:userId/factors
Body: { "factors": { "eventSuccessRate": 0.8 } }
```

### Obtenir l'historique
```
GET /api/trust-score/:userId/history
```

### Statistiques globales
```
GET /api/trust-score/stats/global
```

### Mettre à jour les stats après un événement
```
POST /api/trust-score/event/update-stats
Body: { "eventId": "eventId" }
```

## Middlewares

### 1. checkTrustScoreForEventCreation
Vérifie si l'utilisateur a un trust score suffisant pour créer un événement.

### 2. checkEventCreationLimit
Vérifie si l'utilisateur n'a pas dépassé sa limite hebdomadaire d'événements.

### 3. checkAdvancedPermissions(permission)
Vérifie une permission spécifique basée sur le trust score.

### 4. autoUpdateTrustScore(action)
Met à jour automatiquement le trust score après certaines actions.

### 5. addTrustScoreInfo
Ajoute les informations de trust score à la requête.

## Utilisation dans les routes

```javascript
// Route de création d'événement avec vérifications
router.post('/', 
  auth.protect,
  trustScoreMiddleware.checkTrustScoreForEventCreation,
  trustScoreMiddleware.checkEventCreationLimit,
  activityController.createActivity
);

// Route avec permission avancée
router.post('/premium', 
  auth.protect,
  trustScoreMiddleware.checkAdvancedPermissions('canCreatePremiumEvent'),
  activityController.createPremiumActivity
);
```

## Service TrustScoreService

### Méthodes principales :

#### calculateTrustScore(userId)
Calcule et met à jour le trust score d'un utilisateur.

#### updateFactors(userId, updates)
Met à jour les facteurs du trust score.

#### canCreateEvent(userId)
Vérifie si un utilisateur peut créer un événement.

#### handleReport(userId)
Traite un signalement contre un utilisateur.

#### handlePositiveReview(userId)
Traite un avis positif pour un utilisateur.

#### updateEventStats(eventId)
Met à jour les statistiques après la fin d'un événement.

#### getTrustLevel(score)
Retourne le niveau de confiance basé sur le score.

#### getTrustScoreRecommendations(user)
Génère des recommandations pour améliorer le trust score.

#### checkPermissions(score)
Retourne les permissions basées sur le score.

## Recommandations automatiques

Le système génère automatiquement des recommandations pour aider les utilisateurs à améliorer leur trust score :

### Types de recommandations :
- **create_event** : Créer le premier événement
- **improve_events** : Améliorer la qualité des événements
- **participate_more** : Participer plus régulièrement
- **reduce_reports** : Respecter les règles de la communauté
- **get_reviews** : Encourager les avis positifs

### Priorités :
- **critical** : Action urgente requise
- **high** : Action importante
- **medium** : Action recommandée
- **low** : Action optionnelle

## Initialisation

Pour initialiser les trust scores des utilisateurs existants :

```bash
node backend/scripts/init_trust_scores.js
```

Ce script :
1. Connecte à la base de données
2. Récupère tous les utilisateurs
3. Initialise les facteurs du trust score
4. Calcule les statistiques basées sur les activités existantes
5. Recalcule les trust scores
6. Affiche les statistiques globales

## Intégration avec les autres systèmes

### Avec le système d'activités :
- Vérification automatique avant la création d'événements
- Mise à jour automatique des statistiques après les événements
- Limitation du nombre d'événements par semaine

### Avec le système de signalements :
- Impact automatique sur le trust score
- Seuils de modération basés sur le score

### Avec le système de notifications :
- Notifications pour les changements de niveau
- Alertes pour les scores faibles

## Sécurité

- Les utilisateurs ne peuvent pas s'évaluer eux-mêmes
- Les signalements et avis sont tracés
- Les permissions sont vérifiées côté serveur
- Les limites sont appliquées en temps réel

## Monitoring

Le système fournit des statistiques globales pour le monitoring :
- Score moyen de la communauté
- Distribution des niveaux de confiance
- Tendances d'évolution des scores
- Détection d'anomalies

## Configuration

Les seuils et poids peuvent être ajustés dans le service :

```javascript
// Poids des facteurs
const weights = {
    eventSuccessRate: 0.3,
    participationRate: 0.2,
    reportCount: -0.2,
    positiveReviews: 0.2,
    eventCount: 0.1
};

// Score minimum pour créer un événement
const minimumScore = 30;
```

## Évolutions futures

- Historique détaillé des trust scores
- Système de badges basé sur les scores
- Algorithme d'apprentissage automatique
- Intégration avec des systèmes externes de réputation
- Système de parrainage pour nouveaux utilisateurs
