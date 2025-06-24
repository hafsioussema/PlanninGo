const nodemailer = require('nodemailer');

const transporter = nodemailer.createTransport({
  service: 'gmail',
  auth: {
    user: 'ousemahafsi@gmail.com',
    pass: 'cxqv ulna ozri jygo',
  },
});

/**
 * Envoie un email via Gmail
 * @param {Object} mailOptions - { from, to, subject, text, html }
 * @returns {Promise}
 */
function sendMail(mailOptions) {
  return transporter.sendMail(mailOptions);
}

module.exports = { sendMail };
