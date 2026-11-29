
const { pool } = require("../config/db");

// GET: Menampilkan daftar transaksi
const getTransactions = async (req, res) => {
  try {
    let query = `
      SELECT
        transactions.*,
        users.nama AS nama_kasir
      FROM transactions
      JOIN users ON transactions.user_id = users.id
    `;

    let params = [];

    if (req.user.role === "kasir") {
      query += " WHERE transactions.user_id = ?";
      params.push(req.user.id);
    }

    query += " ORDER BY transactions.id DESC";

    const [transactions] = await pool.execute(query, params);

    return res.status(200).json({
      success: true,
      message: "Data transaksi berhasil diambil",
      data: transactions,
    });
  } catch (error) {
    console.error("Get transactions error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil data transaksi",
    });
  }
};

// GET: Detail transaksi
const getTransactionById = async (req, res) => {
  try {
    const { id } = req.params;

    const [transactions] = await pool.execute(
      `SELECT transactions.*, users.nama AS nama_kasir
       FROM transactions
       JOIN users ON transactions.user_id = users.id
       WHERE transactions.id = ?`,
      [id]
    );

    if (transactions.length === 0) {
      return res.status(404).json({
        success: false,
        message: "Transaksi tidak ditemukan",
      });
    }

    const transaction = transactions[0];

    if (
      req.user.role === "kasir" &&
      transaction.user_id !== req.user.id
    ) {
      return res.status(403).json({
        success: false,
        message: "Kamu tidak memiliki akses ke transaksi ini",
      });
    }

    const [items] = await pool.execute(
      `SELECT
        transaction_items.*,
        products.nama AS nama_produk
       FROM transaction_items
       JOIN products
         ON transaction_items.product_id = products.id
       WHERE transaction_items.transaction_id = ?`,
      [id]
    );

    return res.status(200).json({
      success: true,
      message: "Detail transaksi berhasil diambil",
      data: {
        ...transaction,
        items,
      },
    });
  } catch (error) {
    console.error("Get transaction detail error:", error);

    return res.status(500).json({
      success: false,
      message: "Gagal mengambil detail transaksi",
    });
  }
};

// POST: Membuat transaksi dengan pembayaran simulasi
const createTransaction = async (req, res) => {
  let connection;
  let transactionStarted = false;

  try {
    const { items } = req.body;

    const paymentMethod = req.body.payment_method || "tunai";
    const cashReceived = req.body.cash_received;

    if (!Array.isArray(items) || items.length === 0) {
      return res.status(400).json({
        success: false,
        message: "Daftar produk transaksi wajib diisi",
      });
    }

    if (!["tunai", "qris"].includes(paymentMethod)) {
      return res.status(400).json({
        success: false,
        message: "Metode pembayaran tidak valid",
      });
    }

    for (const item of items) {
      if (
        !Number.isInteger(Number(item.product_id)) ||
        Number(item.product_id) <= 0 ||
        !Number.isInteger(Number(item.qty)) ||
        Number(item.qty) <= 0
      ) {
        return res.status(400).json({
          success: false,
          message: "ID produk dan jumlah barang tidak valid",
        });
      }
    }

    const productQuantities = new Map();

    for (const item of items) {
      const productId = Number(item.product_id);
      const qty = Number(item.qty);

      productQuantities.set(
        productId,
        (productQuantities.get(productId) || 0) + qty
      );
    }

    connection = await pool.getConnection();

    await connection.beginTransaction();
    transactionStarted = true;

    let total = 0;
    const transactionItems = [];

    for (const [productId, qty] of productQuantities) {
      const [products] = await connection.execute(
        "SELECT id, nama, harga, stok FROM products WHERE id = ? FOR UPDATE",
        [productId]
      );

      if (products.length === 0) {
        throw new Error(`Produk dengan ID ${productId} tidak ditemukan`);
      }

      const product = products[0];

      if (product.stok < qty) {
        throw new Error(
          `Stok ${product.nama} tidak mencukupi. Stok tersedia: ${product.stok}`
        );
      }

      const subtotal = Number(product.harga) * qty;

      total += subtotal;

      transactionItems.push({
        product_id: product.id,
        qty,
        subtotal,
      });
    }

    total = Number(total.toFixed(2));

    // Pembayaran tunai simulasi
    let received = total;
    let change = 0;

    if (paymentMethod === "tunai") {
      received =
        cashReceived === undefined || cashReceived === null
          ? total
          : Number(cashReceived);

      if (!Number.isFinite(received) || received < total) {
        throw new Error("Uang pembayaran tidak mencukupi");
      }

      change = Number((received - total).toFixed(2));
    }

    // QRIS hanya simulasi, tidak melakukan pembayaran sungguhan
    const paymentStatus = "paid";

    // Mengurangi stok produk
    for (const item of transactionItems) {
      await connection.execute(
        "UPDATE products SET stok = stok - ? WHERE id = ?",
        [item.qty, item.product_id]
      );
    }

    // Menyimpan transaksi dan informasi pembayaran
    const [transactionResult] = await connection.execute(
      `INSERT INTO transactions
       (user_id, total, payment_status, payment_method, paid_at)
       VALUES (?, ?, ?, ?, NOW())`,
      [
        req.user.id,
        total,
        paymentStatus,
        paymentMethod,
      ]
    );

    const transactionId = transactionResult.insertId;

    // Menyimpan detail transaksi
    for (const item of transactionItems) {
      await connection.execute(
        `INSERT INTO transaction_items
         (transaction_id, product_id, qty, subtotal)
         VALUES (?, ?, ?, ?)`,
        [
          transactionId,
          item.product_id,
          item.qty,
          item.subtotal,
        ]
      );
    }

    await connection.commit();
    transactionStarted = false;

    return res.status(201).json({
      success: true,
      message: "Pembayaran simulasi berhasil",
      data: {
        transaction_id: transactionId,
        user_id: req.user.id,
        total,
        payment_method: paymentMethod,
        payment_status: paymentStatus,
        cash_received: paymentMethod === "tunai" ? received : null,
        change: paymentMethod === "tunai" ? change : null,
        payment_simulation: true,
        items: transactionItems,
      },
    });
  } catch (error) {
    if (connection && transactionStarted) {
      await connection.rollback();
    }

    console.error("Create transaction error:", error);

    return res.status(400).json({
      success: false,
      message: error.message || "Transaksi gagal dibuat",
    });
  } finally {
    if (connection) {
      connection.release();
    }
  }
};

module.exports = {
  getTransactions,
  getTransactionById,
  createTransaction,
};
