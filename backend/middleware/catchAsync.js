/**
 * Wrapper pour gérer les erreurs asynchrones dans les contrôleurs Express
 * @param {Function} fn - Fonction asynchrone à wrapper
 * @returns {Function} - Fonction Express middleware
 */
const catchAsync = (fn) => {
  return (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
};

module.exports = catchAsync; 