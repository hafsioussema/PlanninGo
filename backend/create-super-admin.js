const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('./models/User');
const BadRequestError = require('./errors/BadRequestError');

async function createSuperAdmin() {
  const mongoUri = process.env.MONGODB_URI || 'mongodb://localhost:27017/planningo';
  await mongoose.connect(mongoUri);

  const email = process.env.SUPERADMIN_EMAIL;
  const password = process.env.SUPERADMIN_PASSWORD;
  const name = process.env.SUPERADMIN_NAME || 'Super Admin';

  if (!email || !password) {
    throw new BadRequestError('SUPERADMIN_EMAIL et SUPERADMIN_PASSWORD doivent être définis dans les variables d\'environnement');
  }

  // Vérifie si le super admin existe déjà
  const existing = await User.findOne({ email, role: 'superadmin' });
  if (existing) {
    console.log('Super admin déjà existant.');
    return;
  }

  const hashedPassword = await bcrypt.hash(password, 12);
  await User.create({
    name,
    email,
    password: hashedPassword,
    role: 'superadmin',
    location: { type: 'Point', coordinates: [0, 0] }
  });
  console.log('Super admin créé avec succès.');
}

if (require.main === module) {
  createSuperAdmin()
    .then(() => process.exit(0))
    .catch(err => { console.error(err); process.exit(1); });
}

module.exports = createSuperAdmin; 