#!/bin/bash

echo "🚀 Démarrage de Planningo en mode développement..."

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction pour obtenir l'IP locale
get_local_ip() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        ipconfig getifaddr en0
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        hostname -I | awk '{print $1}'
    else
        # Windows ou autre
        echo "192.168.143.80"
    fi
}

# Obtenir l'IP locale
LOCAL_IP=$(get_local_ip)
echo -e "${BLUE}📍 IP locale détectée: $LOCAL_IP${NC}"

# Mettre à jour la configuration Flutter
echo -e "${YELLOW}⚙️  Mise à jour de la configuration Flutter...${NC}"
cd frontend

# Mettre à jour app_config.dart avec la nouvelle IP
sed -i.bak "s/192\.168\.143\.80/$LOCAL_IP/g" lib/config/app_config.dart
echo -e "${GREEN}✅ Configuration Flutter mise à jour${NC}"

# Démarrer Flutter Web en arrière-plan
echo -e "${YELLOW}🌐 Démarrage de Flutter Web...${NC}"
flutter run -d chrome --web-port 8080 &
FLUTTER_PID=$!
echo -e "${GREEN}✅ Flutter Web démarré (PID: $FLUTTER_PID)${NC}"

# Attendre un peu pour que Flutter démarre
sleep 5

# Retourner au répertoire racine
cd ..

# Démarrer le backend
echo -e "${YELLOW}🔧 Démarrage du backend...${NC}"
cd backend

# Mettre à jour la configuration email si nécessaire
if [ -f "config/email.js" ]; then
    echo -e "${BLUE}📧 Configuration email détectée${NC}"
fi

# Démarrer le serveur backend
npm start &
BACKEND_PID=$!
echo -e "${GREEN}✅ Backend démarré (PID: $BACKEND_PID)${NC}"

# Attendre un peu pour que le backend démarre
sleep 3

# Afficher les informations de connexion
echo -e "${GREEN}🎉 Planningo est prêt !${NC}"
echo -e "${BLUE}📱 Frontend: http://localhost:8080${NC}"
echo -e "${BLUE}🔧 Backend: http://$LOCAL_IP:5050${NC}"
echo -e "${BLUE}📊 API: http://$LOCAL_IP:5050/api${NC}"
echo ""
echo -e "${YELLOW}💡 Pour arrêter les services, appuyez sur Ctrl+C${NC}"

# Fonction de nettoyage
cleanup() {
    echo -e "${YELLOW}🛑 Arrêt des services...${NC}"
    kill $FLUTTER_PID 2>/dev/null
    kill $BACKEND_PID 2>/dev/null
    echo -e "${GREEN}✅ Services arrêtés${NC}"
    exit 0
}

# Capturer Ctrl+C
trap cleanup SIGINT

# Attendre indéfiniment
wait 