const express = require('express');
const router = express.Router();
const categoryController = require('../controllers/category.controller');

// Routes publiques
router.get('/', categoryController.getAllCategories);

module.exports = router; 