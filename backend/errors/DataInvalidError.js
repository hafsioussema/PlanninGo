const AppError = require('./AppError');

class DataInvalidError extends AppError {
  constructor(message = 'Donnée(s) invalide(s)') {
    super(message, 400); // 400 Bad Request
    this.name = 'DataInvalidError';
  }
}

module.exports = DataInvalidError; 