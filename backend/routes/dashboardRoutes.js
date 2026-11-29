const express = require("express");
const router = express.Router();

const authenticateToken = require("../middleware/auth");
const checkRole = require("../middleware/role");

const { getDashboard } = require("../controllers/dashboardController");

router.get(
  "/",
  authenticateToken,
  checkRole("admin"),
  getDashboard
);

module.exports = router;