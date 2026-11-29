require("dotenv").config({ path: require("path").join(__dirname, ".env") });

const bcrypt = require("bcrypt");

async function buatAdmin() {
  const nama = process.env.ADMIN_NAME || "Administrator";
  const email = process.env.ADMIN_EMAIL;
  const password = process.env.ADMIN_PASSWORD;

  if (!email || !password) {
    console.error("ADMIN_EMAIL dan ADMIN_PASSWORD harus diatur di backend/.env");
    process.exitCode = 1;
    return;
  }

  const { pool } = require("./config/db");

  try {
    const hashedPassword = await bcrypt.hash(password, 10);

    await pool.execute(
      `INSERT INTO users (nama, email, password, role)
       VALUES (?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
       nama = VALUES(nama),
       password = VALUES(password),
       role = VALUES(role)`,
      [nama, email, hashedPassword, "admin"]
    );

    console.log("Akun Admin berhasil dibuat!");
  } catch (error) {
    console.error("Gagal membuat Admin:", error.message);
    process.exitCode = 1;
  } finally {
    await pool.end();
  }
}

buatAdmin();
