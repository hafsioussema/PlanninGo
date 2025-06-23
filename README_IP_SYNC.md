# 🔄 Synchronisation Automatique des URLs avec l'IP Locale

Ce guide explique comment le système Planningo synchronise automatiquement toutes les URLs avec votre IP locale pour éviter les problèmes de connexion.

## 🎯 Problème Résolu

Avant : Vous deviez mettre à jour manuellement toutes les URLs dans le code Flutter à chaque changement d'IP.
Maintenant : Le système détecte automatiquement votre IP locale et met à jour toutes les URLs.

## 🏗️ Architecture du Système

### 1. Configuration Centralisée (`frontend/lib/config/app_config.dart`)
```dart
class AppConfig {
  static String _localIp = '192.168.143.80';
  
  static void updateLocalIp(String newIp) {
    _localIp = newIp;
  }
  
  static String get backendBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:5050/api';
    } else {
      return 'http://$_localIp:5050/api';
    }
  }
}
```

### 2. Détection Automatique d'IP (`frontend/lib/utils/ip_detector.dart`)
- Détecte l'IP locale du réseau (192.168.x.x)
- Utilise des APIs externes en fallback
- Gère les erreurs gracieusement

### 3. Services Mise à Jour
- `auth_service.dart` - utilise `AppConfig.authUrl`
- `user_service.dart` - utilise `AppConfig.usersUrl`
- `admin_service.dart` - utilise `AppConfig.adminUrl`

## 🚀 Utilisation

### Méthode 1 : Script Automatique (Recommandé)
```bash
./start_dev.sh
```
Ce script :
1. Détecte automatiquement votre IP locale
2. Met à jour la configuration Flutter
3. Démarre Flutter Web et le backend
4. Affiche toutes les URLs

### Méthode 2 : Détection Manuelle
```bash
# Obtenir votre IP locale
ipconfig getifaddr en0  # macOS
hostname -I             # Linux

# Mettre à jour la configuration
cd frontend
# Modifier lib/config/app_config.dart avec la nouvelle IP
flutter run -d chrome --web-port 8080

cd ../backend
npm start
```

### Méthode 3 : Interface Graphique
1. Ouvrez l'application Flutter
2. Cliquez sur l'icône ⚙️ (configuration) dans l'écran de connexion
3. Utilisez le bouton "Détecter IP" ou saisissez manuellement l'IP
4. Sauvegardez la configuration

## 🔧 Configuration Avancée

### Variables d'Environnement
Vous pouvez définir des variables d'environnement pour personnaliser les ports :

```bash
export BACKEND_PORT=5050
export WEB_PORT=8080
```

### Configuration Email
Le backend détecte automatiquement l'IP locale pour les URLs d'invitation :
```javascript
function getInvitationUrl(token) {
  const localIp = getLocalIpAddress();
  return `http://localhost:8080/invitation?token=${token}`;
}
```

## 📱 Écran de Configuration

L'écran de configuration (`ConfigScreen`) permet de :
- Voir l'IP actuelle et les URLs
- Détecter automatiquement la nouvelle IP
- Saisir manuellement une IP
- Voir les commandes utiles

## 🔄 Synchronisation en Temps Réel

### Au Démarrage de l'App
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Détecter et configurer l'IP automatiquement
  final detectedIp = await IpDetector.detectIpAddress();
  AppConfig.updateLocalIp(detectedIp);
  
  runApp(MyApp());
}
```

### Pendant l'Exécution
Vous pouvez mettre à jour l'IP à tout moment :
```dart
AppConfig.updateLocalIp('192.168.1.100');
```

## 🛠️ Dépannage

### Problème : Détection d'IP Échoue
**Solution :** Utilisez la configuration manuelle dans l'écran de configuration

### Problème : Connexion Refusée
**Vérifiez :**
1. Le backend est-il démarré sur le bon port ?
2. L'IP dans la configuration correspond-elle à votre IP actuelle ?
3. Le pare-feu bloque-t-il les connexions ?

### Problème : URLs Incorrectes
**Solution :** Redémarrez l'application après avoir mis à jour l'IP

## 📋 Checklist de Démarrage

- [ ] Exécuter `./start_dev.sh`
- [ ] Vérifier que Flutter Web démarre sur `http://localhost:8080`
- [ ] Vérifier que le backend démarre sur `http://[IP]:5050`
- [ ] Tester la connexion dans l'application
- [ ] Vérifier les URLs dans l'écran de configuration

## 🎉 Avantages

1. **Automatique** : Plus besoin de modifier manuellement les URLs
2. **Robuste** : Gestion des erreurs et fallbacks
3. **Flexible** : Configuration manuelle possible
4. **Centralisé** : Une seule source de vérité pour les URLs
5. **Multi-plateforme** : Fonctionne sur macOS, Linux, Windows

## 🔮 Améliorations Futures

- [ ] Persistance de la configuration IP
- [ ] Détection automatique des changements d'IP
- [ ] Configuration par environnement (dev, staging, prod)
- [ ] Interface de configuration avancée
- [ ] Tests automatisés pour la détection d'IP 