const express = require('express');
const cors = require('cors');
const mongoose = require('mongoose');
require('dotenv').config();

const app = express();
app.use(cors());
app.use(express.json());

// Connexion à MongoDB
mongoose.connect(process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo', {
  useNewUrlParser: true,
  useUnifiedTopology: true
}).then(() => {
  console.log('Connecté à MongoDB');
}).catch((err) => {
  console.error('Erreur de connexion à MongoDB:', err);
});

// Importation des routes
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

app.get('/', (req, res) => {
  res.send('API mobile sociale OK ');
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
  console.log(`Serveur sur http://localhost:${PORT}`);
});
