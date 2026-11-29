
const express = require("express");
const router = express.Router();

const authenticateToken = require("../middleware/auth");
const checkRole = require("../middleware/role");
const upload = require("../middleware/upload");

const {
  getProducts,
  getProductById,
  createProduct,
  updateProduct,
  deleteProduct,
} = require("../controllers/productController");

// Admin dan kasir dapat melihat produk
router.get("/", authenticateToken, getProducts);
router.get("/:id", authenticateToken, getProductById);

// Hanya admin yang dapat mengelola produk
router.post(
  "/",
  authenticateToken,
  checkRole("admin"),
  upload.single("gambar"),
  createProduct
);

router.put(
  "/:id",
  authenticateToken,
  checkRole("admin"),
  upload.single("gambar"),
  updateProduct
);

router.delete(
  "/:id",
  authenticateToken,
  checkRole("admin"),
  deleteProduct
);

module.exports = router;
