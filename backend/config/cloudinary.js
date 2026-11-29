const dotenv = require("dotenv");
const cloudinary = require("cloudinary").v2;
const path = require("path");

dotenv.config({
  path: path.join(__dirname, "..", ".env")
});

cloudinary.config({
  cloud_name: process.env.CLOUDINARY_CLOUD_NAME,
  api_key: process.env.CLOUDINARY_API_KEY,
  api_secret: process.env.CLOUDINARY_API_SECRET,
  secure: true,
});

async function uploadProductImage(file) {
  const missingConfig = [
    "CLOUDINARY_CLOUD_NAME",
    "CLOUDINARY_API_KEY",
    "CLOUDINARY_API_SECRET",
  ].filter((key) => !process.env[key]);

  if (missingConfig.length > 0) {
    const error = new Error(
      `Konfigurasi Cloudinary belum lengkap: ${missingConfig.join(", ")}`
    );
    error.code = "CLOUDINARY_CONFIG_MISSING";
    throw error;
  }

  if (!file || !file.buffer) {
    throw new Error("File gambar tidak ditemukan");
  }

  const extension = path.extname(file.originalname).toLowerCase();

  const mimeType = {
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".png": "image/png",
    ".webp": "image/webp",
  }[extension];

  if (!mimeType) {
    throw new Error("File harus berupa JPG, PNG, atau WEBP");
  }

  const image = `data:${mimeType};base64,${file.buffer.toString("base64")}`;

  try {
    const result = await cloudinary.uploader.upload(image, {
      folder: "atk-store/products",
      resource_type: "image",
    });

    return result.secure_url;
  } catch (cause) {
    console.error("Cloudinary upload error:", cause.message);

    const error = new Error("Gagal mengunggah gambar ke Cloudinary");
    error.code = "CLOUDINARY_UPLOAD_FAILED";
    throw error;
  }
}

module.exports = { uploadProductImage };
