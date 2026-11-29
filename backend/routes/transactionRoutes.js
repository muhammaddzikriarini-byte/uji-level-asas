
const express = require("express");
const router = express.Router();

const authenticateToken = require("../middleware/auth");
const checkRole = require("../middleware/role");

const {
  getTransactions,
  getTransactionById,
  createTransaction,
} = require("../controllers/transactionController");

// Admin dan kasir dapat melihat transaksi sesuai hak aksesnya
router.get("/", authenticateToken, checkRole("admin", "kasir"), getTransactions);

router.get("/:id", authenticateToken, checkRole("admin", "kasir"), getTransactionById);

// Kasir membuat transaksi penjualan
router.post("/", authenticateToken, checkRole("kasir"), createTransaction);

module.exports = router;
