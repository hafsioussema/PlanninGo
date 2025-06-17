const express = require('express');
const router = express.Router();
const User = require('../models/User');
const Preference = require('../models/Preference');
const Availability = require('../models/Availability');
const userService = require('../services/user.service');
const userController = require('../controllers/user.controller');

router.get('/', userController.getAllUsers);

router.post('/', userController.createUser);

// Routes for specific user by ID
router.get('/:id', userController.getUserById);
router.put('/:id', userController.updateUser);
router.delete('/:id', userController.deleteUser);

module.exports = router; 