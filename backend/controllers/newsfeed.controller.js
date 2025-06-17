const newsFeedService = require('../services/newsfeed.service');

exports.createNewsFeed = async (req, res, next) => {
  try {
    // Ajoute ici la validation si tu as des champs obligatoires
    const news = await newsFeedService.createNewsFeed(req.body);
    res.status(201).json({ message: 'NewsFeed créé', news });
  } catch (err) {
    next(err);
  }
};

exports.getAllNewsFeeds = async (req, res, next) => {
  try {
    const news = await newsFeedService.getAllNewsFeeds();
    res.json(news);
  } catch (err) {
    next(err);
  }
}; 