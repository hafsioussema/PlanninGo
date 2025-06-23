const nodemailer = require('nodemailer');

// Configuration du transporteur email
const transporter = nodemailer.createTransporter({
  service: 'gmail',
  auth: {
    user: 'your-email@gmail.com', // Remplacez par votre email
    pass: 'your-app-password' // Remplacez par votre mot de passe d'application
  }
});

// Fonction pour obtenir l'IP locale
function getLocalIpAddress() {
  const { networkInterfaces } = require('os');
  const nets = networkInterfaces();
  
  for (const name of Object.keys(nets)) {
    for (const net of nets[name]) {
      // Ignorer les interfaces non IPv4 et les adresses internes
      if (net.family === 'IPv4' && !net.internal && net.address.startsWith('192.168.')) {
        return net.address;
      }
    }
  }
  
  // Fallback
  return '192.168.143.80';
}

// Configuration dynamique de l'URL d'invitation
function getInvitationUrl(token) {
  const localIp = getLocalIpAddress();
  return `http://localhost:8080/invitation?token=${token}`;
}

// Fonction pour envoyer un email d'invitation
async function sendInvitationEmail(email, token) {
  const invitationUrl = getInvitationUrl(token);
  
  const mailOptions = {
    from: 'your-email@gmail.com', // Remplacez par votre email
    to: email,
    subject: 'Invitation à rejoindre Planningo en tant qu\'administrateur',
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #2563eb;">Invitation Planningo</h2>
        <p>Vous avez été invité à rejoindre Planningo en tant qu'administrateur.</p>
        <p>Cliquez sur le lien ci-dessous pour configurer votre mot de passe :</p>
        <div style="text-align: center; margin: 30px 0;">
          <a href="${invitationUrl}" 
             style="background-color: #2563eb; color: white; padding: 12px 24px; 
                    text-decoration: none; border-radius: 6px; display: inline-block;">
            Configurer mon mot de passe
          </a>
        </div>
        <p style="color: #666; font-size: 14px;">
          Si le bouton ne fonctionne pas, copiez et collez ce lien dans votre navigateur :<br>
          <a href="${invitationUrl}">${invitationUrl}</a>
        </p>
        <p style="color: #666; font-size: 12px; margin-top: 30px;">
          Ce lien expirera dans 24 heures pour des raisons de sécurité.
        </p>
      </div>
    `
  };

  try {
    const info = await transporter.sendMail(mailOptions);
    console.log('Email envoyé: ', info.messageId);
    return true;
  } catch (error) {
    console.error('Erreur lors de l\'envoi de l\'email: ', error);
    return false;
  }
}

module.exports = {
  transporter,
  sendInvitationEmail,
  getLocalIpAddress,
  getInvitationUrl
}; 