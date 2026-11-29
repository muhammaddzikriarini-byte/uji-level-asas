
const multer = require("multer");
const path = require("path");

const fileFilter = (req, file, cb) => {
  const allowedExtensions = [".jpg", ".jpeg", ".png", ".webp"];
  const allowedMimeTypes = [
    "image/jpeg",
    "image/jpg",
    "image/pjpeg",
    "image/png",
    "image/webp",
    "application/octet-stream",
  ];

  const extension = path.extname(file.originalname).toLowerCase();

  const validExtension = allowedExtensions.includes(extension);
  const validMimeType = allowedMimeTypes.includes(file.mimetype);

  if (validExtension && validMimeType) {
    cb(null, true);
  } else {
    cb(new Error("File harus berupa JPG, PNG, atau WEBP"));
  }
};

const upload = multer({
  storage: multer.memoryStorage(),
  fileFilter,
  limits: {
    fileSize: 5 * 1024 * 1024,
  },
});

module.exports = upload;
