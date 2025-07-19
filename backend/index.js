require('dotenv').config();
const express = require('express');
const cors = require('cors');
const createSuperAdmin = require('./create-super-admin');
const connectDB = require('./config/db');

const app = express();
app.use(cors());
app.use(express.json());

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
connectDB();

const PORT = process.env.PORT || 5050;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`Serveur sur http://localhost:${PORT} et écoute sur toutes les interfaces`);
});
