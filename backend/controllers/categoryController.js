
const { pool } = require("../config/db");

// GET: Menampilkan semua kategori
const getCategories = async (req, res) => {
  try {
    const [categories] = await pool.execute(
      "SELECT * FROM categories ORDER BY id DESC"
    );

    return res.status(200).json({
      success: true,
      message: "Data kategori berhasil diambil",
      data: categories,
    });
  } catch (error) {
    console.error("Get categories error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data kategori",
    });
  }
};

// GET: Menampilkan kategori berdasarkan ID
const getCategoryById = async (req, res) => {
  try {
    const { id } = req.params;

    const [categories] = await pool.execute(
      "SELECT * FROM categories WHERE id = ?",
      [id]
    );

    if (categories.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      data: categories[0],
    });
  } catch (error) {
    console.error("Get category error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil kategori",
    });
  }
};

// POST: Menambahkan kategori
const createCategory = async (req, res) => {
  try {
    const { nama } = req.body;

    if (!nama || !nama.trim()) {
      return res.status(400).json({
        success: false,
        message: "Nama kategori wajib diisi",
      });
    }

    const [result] = await pool.execute(
      "INSERT INTO categories (nama) VALUES (?)",
      [nama.trim()]
    );

    return res.status(201).json({
      success: true,
      message: "Kategori berhasil ditambahkan",
      data: {
        id: result.insertId,
        nama: nama.trim(),
      },
    });
  } catch (error) {
    console.error("Create category error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal menambahkan kategori",
    });
  }
};

// PUT: Mengubah kategori
const updateCategory = async (req, res) => {
  try {
    const { id } = req.params;
    const { nama } = req.body;

    if (!nama || !nama.trim()) {
      return res.status(400).json({
        success: false,
        message: "Nama kategori wajib diisi",
      });
    }

    const [result] = await pool.execute(
      "UPDATE categories SET nama = ? WHERE id = ?",
      [nama.trim(), id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Kategori berhasil diperbarui",
    });
  } catch (error) {
    console.error("Update category error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui kategori",
    });
  }
};

// DELETE: Menghapus kategori
const deleteCategory = async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await pool.execute(
      "DELETE FROM categories WHERE id = ?",
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Kategori berhasil dihapus",
    });
  } catch (error) {
    console.error("Delete category error:", error);

    if (error.code === "ER_ROW_IS_REFERENCED_2") {
      return res.status(409).json({
        success: false,
        message: "Kategori tidak bisa dihapus karena masih digunakan produk",
      });
    }

    return res.status(500).json({
      success: false,
      message: "Gagal menghapus kategori",
    });
  }
};

module.exports = {
  getCategories,
  getCategoryById,
  createCategory,
  updateCategory,
  deleteCategory,
};
