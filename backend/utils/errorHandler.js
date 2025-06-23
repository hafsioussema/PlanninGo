const AppError = require('../errors/AppError');

const handleValidationErrorDB = (err) => {
  const errors = Object.values(err.errors).map((el) => el.message);
  const message = `Données invalides. ${errors.join('. ')}`;
  return new AppError(message, 400);
};

const handleDuplicateFieldsDB = (err) => {
  const value = err.errmsg.match(/(["'])(\\?.)*?\1/)[0];
  const message = `Valeur de champ dupliquée: ${value}. Veuillez utiliser une autre valeur.`;
  return new AppError(message, 400);
};

const handleCastErrorDB = (err) => {
  const message = `Invalide ${err.path}: ${err.value}.`;
  return new AppError(message, 400);
};

const sendErrorDev = (err, res) => {
  console.log('Envoi de l\'erreur au client (dev) :', err.message);
  return res.status(err.statusCode).json({
    status: err.status,
    error: err,
    message: err.message,
    stack: err.stack,
  });
};

const sendErrorProd = (err, res) => {
  if (err.isOperational) {
    console.log('Envoi de l\'erreur opérationnelle au client (prod) :', err.message);
    return res.status(err.statusCode).json({
      status: err.status,
      message: err.message,
    });
  } else {
    console.error('ERREUR 💥', err);
    return res.status(500).json({
      status: 'error',
      message: 'Quelque chose s\'est très mal passé !',
    });
  }
};

module.exports = (err, req, res, next) => {
  console.error('Erreur capturée par le middleware :', err);
  err.statusCode = err.statusCode || 500;
  err.status = err.status || 'error';

  if (process.env.NODE_ENV === 'development') {
    return sendErrorDev(err, res);
  } else if (process.env.NODE_ENV === 'production') {
    let error = { ...err };
    error.message = err.message;

    if (error.name === 'CastError') error = handleCastErrorDB(error);
    if (error.code === 11000) error = handleDuplicateFieldsDB(error);
    if (error.name === 'ValidationError') error = handleValidationErrorDB(error);

    return sendErrorProd(error, res);
  } else {
    // Par défaut, toujours envoyer une réponse en dev
    return sendErrorDev(err, res);
  }
}; 