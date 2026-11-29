
const express = require("express");
const router = express.Router();

const authenticateToken = require("../middleware/auth");
const checkRole = require("../middleware/role");

const {
  getCategories,
  getCategoryById,
  createCategory,
  updateCategory,
  deleteCategory,
} = require("../controllers/categoryController");

// Admin dan kasir boleh melihat kategori
router.get("/", authenticateToken, getCategories);
router.get("/:id", authenticateToken, getCategoryById);

// Hanya admin yang boleh mengelola kategori
router.post("/", authenticateToken, checkRole("admin"), createCategory);
router.put("/:id", authenticateToken, checkRole("admin"), updateCategory);
router.delete("/:id", authenticateToken, checkRole("admin"), deleteCategory);

module.exports = router;
