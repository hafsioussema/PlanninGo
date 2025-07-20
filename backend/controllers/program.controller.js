const programService = require('../services/program.service');

async function generateProgram(req, res, next) {
  try {
    const userId = req.user ? req.user._id : req.body.userId;
    const dates = req.body.dates;
    if (!userId) return res.status(400).json({ error: 'userId requis' });
    const planning = await programService.generateProgram(userId, undefined, dates);
    res.json({ planning });
  } catch (err) {
    next(err);
  }
}

module.exports = { generateProgram }; 