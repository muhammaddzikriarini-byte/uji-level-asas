const express = require("express");
const router = express.Router();

const authenticateToken = require("../middleware/auth");
const checkRole = require("../middleware/role");
const { getSalesReport } = require("../controllers/reportController");

router.get(
  "/",
  authenticateToken,
  checkRole("admin"),
  getSalesReport
);

module.exports = router;