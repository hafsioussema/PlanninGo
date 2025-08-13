require('dotenv').config();
const express = require('express');
const http = require('http');
const { Server } = require('socket.io');
const cors = require('cors');
const createSuperAdmin = require('./create-super-admin');
const connectDB = require('./config/db');

const app = express();
const server = http.createServer(app);

// Configuration CORS pour Express
app.use(cors({
  origin: "*", // À remplacer par votre URL frontend en production
  methods: ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
  allowedHeaders: ["Content-Type", "Authorization"]
}));
app.use(express.json());

// Configuration du serveur WebSocket
const io = new Server(server, {
  cors: {
    origin: "*", // À remplacer par votre URL frontend en production
    methods: ["GET", "POST"],
    credentials: true
  },
  path: "/socket.io/",
  pingTimeout: 30000,
  pingInterval: 25000,
  allowEIO3: true
});

// Stockage des utilisateurs connectés
const connectedUsers = new Map();

// Gestion des connexions WebSocket
io.use((socket, next) => {
  // Middleware d'authentification simple
  // Dans une application réelle, utilisez JWT
  next();
});

io.on('connection', (socket) => {
  console.log('Nouvelle connexion WebSocket:', socket.id);

  // Événement quand un utilisateur se connecte
  socket.on('user_connected', (userId) => {
    console.log(`Utilisateur connecté: ${userId}`);
    connectedUsers.set(userId, {
      socketId: socket.id,
      userId: userId,
      connectedAt: new Date()
    });
    
    // Notifier tout le monde y compris l'émetteur
    io.emit('user_online', { 
      userId: userId,
      status: 'online',
      timestamp: new Date().toISOString()
    });
    
    // Envoyer immédiatement la liste des utilisateurs en ligne au client qui vient de se connecter
    socket.emit('online_users', Array.from(connectedUsers.keys()));
  });

  // Gestion de la déconnexion
  socket.on('disconnect', () => {
    console.log('Déconnexion WebSocket:', socket.id);
    
    // Trouver l'utilisateur correspondant à ce socket
    for (let [userId, userData] of connectedUsers.entries()) {
      if (userData.socketId === socket.id) {
        connectedUsers.delete(userId);
        io.emit('user_offline', { 
          userId: userId,
          status: 'offline',
          timestamp: new Date().toISOString()
        });
        console.log(`Utilisateur déconnecté: ${userId}`);
        break;
      }
    }
  });

  // Vérifier si un utilisateur est en ligne
  socket.on('check_user_online', (userId, callback) => {
    callback(connectedUsers.has(userId));
  });

  // Obtenir la liste des utilisateurs en ligne
  socket.on('get_online_users', (callback) => {
    callback(Array.from(connectedUsers.keys()));
  });
});

// Importation des routes
const apiRouter = require('./routes/api.routes');
app.use('/api', apiRouter);

// Gestionnaire d'erreurs global (à placer après toutes les routes)
const errorHandler = require('./middleware/errorHandler');
app.use(errorHandler);

app.use('/uploads', express.static(require('path').join(__dirname, 'uploads')));

app.get('/', (req, res) => {
  res.send('API mobile sociale OK ');
});

// Route de test pour le middleware d'erreur
app.get('/test-error', (req, res, next) => {
  next(new Error('Erreur test'));
});

createSuperAdmin().catch(err => {
  if (err.code === 11000 && err.keyPattern && err.keyPattern.email) {
    console.log('Super admin déjà existant (email dupliqué).');
  } else {
    console.error('Erreur création super admin:', err);
  }
});
// Connect DB and ensure indexes for critical models
connectDB().then(async () => {
  try {
    await require('./models/Report').init();
    await require('./models/Review').init();
  await require('./models/EventRating').init();
  await require('./models/EventFeedback').init();
    console.log('Indexes ensured for Report and Review');
  } catch (e) {
    console.error('Error ensuring model indexes:', e);
  }
});

const PORT = process.env.PORT || 5050;
server.listen(PORT, '0.0.0.0', () => {
  console.log(`Serveur HTTP et WebSocket sur http://localhost:${PORT} et écoute sur toutes les interfaces`);
  console.log(`Chemin WebSocket: /socket.io/`);
});
