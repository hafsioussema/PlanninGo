const Category = require('../models/Category');

async function getAllCategories() {
  return Category.find().sort({ name: 1 });
}

async function createCategory(data) {
  const category = new Category(data);
  await category.save();
  return category;
}

async function updateCategory(id, data) {
  return Category.findByIdAndUpdate(id, data, { new: true });
}

async function deleteCategory(id) {
  return Category.findByIdAndDelete(id);
}

module.exports = { getAllCategories, createCategory, updateCategory, deleteCategory }; 