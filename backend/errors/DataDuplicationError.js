const AppError = require('./AppError');

class DataDuplicationError extends AppError {
  constructor(message = 'Donnée(s) déjà existante(s)') {
    super(message, 409); // 409 Conflict
    this.name = 'DataDuplicationError';
  }
}

module.exports = DataDuplicationError; 