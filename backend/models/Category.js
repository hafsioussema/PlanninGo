const mongoose = require('mongoose');

const categorySchema = new mongoose.Schema({
  name: { 
    type: String, 
    required: true,
    unique: true,
    trim: true
  },
  icon: { 
    type: String, 
    default: '📋'
  },
  description: { 
    type: String,
    trim: true
  },
  color: { 
    type: String, 
    default: '#6C63FF'
  },
  isActive: { 
    type: Boolean, 
    default: true 
  }
}, { timestamps: true });

module.exports = mongoose.model('Category', categorySchema); 