const { pool } = require("../config/db");

const getDashboard = async (req, res) => {
  try {
    const [products] = await pool.execute(
      "SELECT COUNT(*) AS total FROM products"
    );

    const [categories] = await pool.execute(
      "SELECT COUNT(*) AS total FROM categories"
    );

    const [transactions] = await pool.execute(
      "SELECT COUNT(*) AS total, COALESCE(SUM(total), 0) AS total_value FROM transactions"
    );

    res.status(200).json({
      success: true,
      message: "Dashboard berhasil diambil",
      data: {
        total_products: Number(products[0].total),
        total_categories: Number(categories[0].total),
        total_transactions: Number(transactions[0].total),
        total_value: Number(transactions[0].total_value),
      },
    });
  } catch (error) {
    console.error("Dashboard error:", error);

    res.status(500).json({
      success: false,
      message: "Gagal mengambil data dashboard",
    });
  }
};

module.exports = { getDashboard };