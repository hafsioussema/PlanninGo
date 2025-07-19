const categoryService = require('../services/category.service');

exports.getAllCategories = async (req, res, next) => {
  try {
    const categories = await categoryService.getAllCategories();
    res.json(categories);
  } catch (err) {
    next(err);
  }
};

exports.createCategory = async (req, res, next) => {
  try {
    const category = await categoryService.createCategory(req.body);
    res.status(201).json({ message: 'Catégorie créée', category });
  } catch (err) {
    next(err);
  }
};

exports.updateCategory = async (req, res, next) => {
  try {
    const id = req.params.id;
    const updated = await categoryService.updateCategory(id, req.body);
    if (!updated) return res.status(404).json({ error: 'Catégorie non trouvée' });
    res.json({ message: 'Catégorie modifiée', category: updated });
  } catch (err) {
    next(err);
  }
};

exports.deleteCategory = async (req, res, next) => {
  try {
    const id = req.params.id;
    const deleted = await categoryService.deleteCategory(id);
    if (!deleted) return res.status(404).json({ error: 'Catégorie non trouvée' });
    res.status(204).send();
  } catch (err) {
    next(err);
  }
}; 