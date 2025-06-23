require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');

const app = express();
app.use(cors());
app.use(express.json());

// Connexion à MongoDB (sans options obsolètes)
mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo')
  .then(() => console.log('Connecté à MongoDB'))
  .catch((err) => console.error('Erreur de connexion à MongoDB:', err));

// Importation des routes
const authRoutes = require('./routes/auth.routes');
app.use('/api/auth', authRoutes);
app.use('/api/users', require('./routes/user.routes'));
app.use('/api/admins', require('./routes/admin.routes'));
app.use('/api/activities', require('./routes/activity.routes'));
app.use('/api/messages', require('./routes/message.routes'));
app.use('/api/notifications', require('./routes/notification.routes'));
app.use('/api/newsfeed', require('./routes/newsfeed.routes'));
app.use('/api/reports', require('./routes/report.routes'));
app.use('/api/statistics', require('./routes/statistic.routes'));
app.use('/api/preferences', require('./routes/preference.routes'));
app.use('/api/availability', require('./routes/availability.routes'));
app.use('/api/location', require('./routes/location.routes'));

// Gestionnaire d'erreurs global (à placer après toutes les routes)
const errorHandler = require('./utils/errorHandler');
app.use(errorHandler);

app.get('/', (req, res) => {
  res.send('API mobile sociale OK ');
});

// Route de test pour le middleware d'erreur
app.get('/test-error', (req, res, next) => {
  next(new Error('Erreur test'));
});

const PORT = process.env.PORT || 5050;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`Serveur sur http://localhost:${PORT} et écoute sur toutes les interfaces`);
});
