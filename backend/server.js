require("dotenv").config();

const express = require("express");
const cors = require("cors");
const path = require("path");

const { testConnection } = require("./config/db");

const authRoutes = require("./routes/authRoutes");
const categoryRoutes = require("./routes/categoryRoutes");
const productRoutes = require("./routes/productRoutes");
const transactionRoutes = require("./routes/transactionRoutes");
const dashboardRoutes = require("./routes/dashboardRoutes");
const reportRoutes = require("./routes/reportRoutes");

const app = express();
const PORT = process.env.PORT || 5000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Akses gambar produk
app.use("/uploads", express.static(path.join(__dirname, "uploads")));

// Route utama
app.get("/", (req, res) => {
  res.status(200).json({
    success: true,
    message: "ATK Store API berhasil dijalankan",
  });
});

// Authentication
app.use("/api/auth", authRoutes);

// Kategori
app.use("/api/categories", categoryRoutes);

// Produk
app.use("/api/products", productRoutes);

// Transaksi
app.use("/api/transactions", transactionRoutes);

// Dashboard Admin
app.use("/api/dashboard", dashboardRoutes);

// Laporan Penjualan Admin
app.use("/api/reports", reportRoutes);

// Endpoint tidak ditemukan
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: "Endpoint tidak ditemukan",
  });
});

// Error handler
app.use((error, req, res, next) => {
  console.error("Server error:", error.message);

  if (error instanceof require("multer").MulterError) {
    return res.status(400).json({
      success: false,
      message: error.code === "LIMIT_FILE_SIZE"
        ? "Ukuran gambar maksimal 5 MB"
        : "Upload gambar gagal",
    });
  }

  if (error.message === "File harus berupa JPG, PNG, atau WEBP") {
    return res.status(400).json({
      success: false,
      message: error.message,
    });
  }

  return res.status(500).json({
    success: false,
    message: "Terjadi kesalahan pada server",
  });
});

// Menjalankan server
async function startServer() {
  try {
    await testConnection();

    app.listen(PORT, () => {
      console.log(`Server berjalan di http://localhost:${PORT}`);
    });
  } catch (error) {
    console.error("Server gagal dijalankan:", error.message);
    process.exit(1);
  }
}

startServer();