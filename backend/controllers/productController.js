
const { pool } = require("../config/db");
const { uploadProductImage } = require("../config/cloudinary");

// GET: Menampilkan semua produk
const getProducts = async (req, res) => {
  try {
    const [products] = await pool.execute(`
      SELECT
        products.*,
        categories.nama AS kategori
      FROM products
      JOIN categories ON products.category_id = categories.id
      ORDER BY products.id DESC
    `);

    return res.status(200).json({
      success: true,
      message: "Data produk berhasil diambil",
      data: products,
    });
  } catch (error) {
    console.error("Get products error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data produk",
    });
  }
};

// GET: Menampilkan produk berdasarkan ID
const getProductById = async (req, res) => {
  try {
    const { id } = req.params;

    const [products] = await pool.execute(
      `SELECT products.*, categories.nama AS kategori
       FROM products
       JOIN categories ON products.category_id = categories.id
       WHERE products.id = ?`,
      [id]
    );

    if (products.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Produk tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      data: products[0],
    });
  } catch (error) {
    console.error("Get product error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil detail produk",
    });
  }
};

// POST: Menambahkan produk
const createProduct = async (req, res) => {
  try {
    const { category_id, nama, harga, stok } = req.body;

    if (!category_id || !nama || !nama.trim() ||
        harga === undefined || stok === undefined) {
      return res.status(400).json({
        success: false,
        message: "Kategori, nama, harga, dan stok wajib diisi",
      });
    }

    const categoryId = Number(category_id);
    const productPrice = Number(harga);
    const productStock = Number(stok);

    if (
      !Number.isInteger(categoryId) || categoryId <= 0 ||
      !Number.isFinite(productPrice) || productPrice < 0 ||
      !Number.isInteger(productStock) || productStock < 0
    ) {
      return res.status(400).json({
        success: false,
        message: "Kategori, harga, atau stok tidak valid",
      });
    }

    const image = req.file ? await uploadProductImage(req.file) : null;

    const [result] = await pool.execute(
      `INSERT INTO products
       (category_id, nama, harga, stok, gambar)
       VALUES (?, ?, ?, ?, ?)`,
      [categoryId, nama.trim(), productPrice, productStock, image]
    );

    return res.status(201).json({
      success: true,
      message: "Produk berhasil ditambahkan",
      data: {
        id: result.insertId,
        category_id: categoryId,
        nama: nama.trim(),
        harga: productPrice,
        stok: productStock,
        gambar: image,
      },
    });
  } catch (error) {
    console.error("Create product error:", error);

    if (error.code === "CLOUDINARY_CONFIG_MISSING") {
      return res.status(500).json({
        success: false,
        message: error.message,
      });
    }

    if (error.code === "CLOUDINARY_UPLOAD_FAILED") {
      return res.status(502).json({
        success: false,
        message: error.message,
      });
    }

    if (error.code === "ER_NO_REFERENCED_ROW_2") {
      return res.status(400).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(500).json({
      success: false,
      message: "Gagal menambahkan produk",
    });
  }
};

// PUT: Mengubah produk
const updateProduct = async (req, res) => {
  try {
    const { id } = req.params;
    const { category_id, nama, harga, stok } = req.body;

    if (!category_id || !nama || !nama.trim() ||
        harga === undefined || stok === undefined) {
      return res.status(400).json({
        success: false,
        message: "Kategori, nama, harga, dan stok wajib diisi",
      });
    }

    const categoryId = Number(category_id);
    const productPrice = Number(harga);
    const productStock = Number(stok);

    if (
      !Number.isInteger(categoryId) || categoryId <= 0 ||
      !Number.isFinite(productPrice) || productPrice < 0 ||
      !Number.isInteger(productStock) || productStock < 0
    ) {
      return res.status(400).json({
        success: false,
        message: "Kategori, harga, atau stok tidak valid",
      });
    }

    const [products] = await pool.execute(
      "SELECT gambar FROM products WHERE id = ?",
      [id]
    );

    if (products.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Produk tidak ditemukan",
      });
    }

    const image = req.file
      ? await uploadProductImage(req.file)
      : products[0].gambar;

    await pool.execute(
      `UPDATE products
       SET category_id = ?, nama = ?, harga = ?, stok = ?, gambar = ?
       WHERE id = ?`,
      [categoryId, nama.trim(), productPrice, productStock, image, id]
    );

    return res.status(200).json({
      success: true,
      message: "Produk berhasil diperbarui",
    });
  } catch (error) {
    console.error("Update product error:", error);

    if (error.code === "CLOUDINARY_CONFIG_MISSING") {
      return res.status(500).json({
        success: false,
        message: error.message,
      });
    }

    if (error.code === "CLOUDINARY_UPLOAD_FAILED") {
      return res.status(502).json({
        success: false,
        message: error.message,
      });
    }

    if (error.code === "ER_NO_REFERENCED_ROW_2") {
      return res.status(400).json({
        success: false,
        message: "Kategori tidak ditemukan",
      });
    }

    return res.status(500).json({
      success: false,
      message: "Gagal memperbarui produk",
    });
  }
};

// DELETE: Menghapus produk
const deleteProduct = async (req, res) => {
  try {
    const { id } = req.params;

    const [result] = await pool.execute(
      "DELETE FROM products WHERE id = ?",
      [id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        message: "Produk tidak ditemukan",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Produk berhasil dihapus",
    });
  } catch (error) {
    console.error("Delete product error:", error);

    if (error.code === "ER_ROW_IS_REFERENCED_2") {
      return res.status(409).json({
        success: false,
        message: "Produk tidak bisa dihapus karena sudah digunakan dalam transaksi",
      });
    }

    return res.status(500).json({
      success: false,
      message: "Gagal menghapus produk",
    });
  }
};

module.exports = {
  getProducts,
  getProductById,
  createProduct,
  updateProduct,
  deleteProduct,
};
