const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('./models/User');

async function createSuperAdmin() {
  await mongoose.connect('mongodb+srv://oussema:1hd6SfMTNDnK1WHU@cluster0.j1kiqlr.mongodb.net/test?retryWrites=true&w=majority&appName=Cluster0');

  const email = 'superadmin@planningo.com';
  const password = 'SuperPassword123'; // choisis un mot de passe fort
  const name = 'Super Admin';

  // Vérifie si le super admin existe déjà
  const existing = await User.findOne({ email });
  if (existing) {
    console.log('Super admin déjà existant.');
    process.exit(0);
  }

  const hashedPassword = await bcrypt.hash(password, 10);
  const superAdmin = new User({
    name,
    email,
    password: hashedPassword,
    role: 'admin',
    location: {
      type: 'Point',
      coordinates: [0, 0]
    }
  });

  await superAdmin.save();
  console.log('Super admin créé avec succès !');
  process.exit(0);
}

createSuperAdmin(); 