const NewsFeed = require('../models/NewsFeed');

async function createNewsFeed(data) {
  const news = new NewsFeed(data);
  await news.save();
  return news;
}

async function getAllNewsFeeds() {
  return NewsFeed.find();
}

module.exports = { createNewsFeed, getAllNewsFeeds }; 