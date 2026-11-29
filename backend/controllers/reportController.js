const { pool } = require("../config/db");

const getSalesReport = async (req, res) => {
  try {
    const { start_date, end_date } = req.query;

    if (!start_date || !end_date) {
      return res.status(400).json({
        success: false,
        message: "Tanggal mulai dan tanggal akhir wajib diisi",
      });
    }

    const datePattern = /^\d{4}-\d{2}-\d{2}$/;

    if (!datePattern.test(start_date) || !datePattern.test(end_date)) {
      return res.status(400).json({
        success: false,
        message: "Format tanggal harus YYYY-MM-DD",
      });
    }

    if (start_date > end_date) {
      return res.status(400).json({
        success: false,
        message: "Tanggal mulai tidak boleh melebihi tanggal akhir",
      });
    }

    const [summary] = await pool.execute(
      `SELECT
        COUNT(*) AS total_transactions,
        COALESCE(SUM(total), 0) AS total_sales
       FROM transactions
       WHERE DATE(created_at) BETWEEN ? AND ?`,
      [start_date, end_date]
    );

    const [transactions] = await pool.execute(
      `SELECT
        transactions.id,
        transactions.total,
        transactions.created_at,
        users.nama AS nama_kasir
       FROM transactions
       JOIN users ON transactions.user_id = users.id
       WHERE DATE(transactions.created_at) BETWEEN ? AND ?
       ORDER BY transactions.created_at DESC`,
      [start_date, end_date]
    );

    return res.status(200).json({
      success: true,
      message: "Laporan penjualan berhasil diambil",
      data: {
        start_date,
        end_date,
        total_transactions: Number(summary[0].total_transactions),
        total_sales: Number(summary[0].total_sales),
        transactions,
      },
    });
  } catch (error) {
    console.error("Report error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil laporan penjualan",
    });
  }
};

module.exports = { getSalesReport };