/**
 * Upload routes — multipart image upload for products / rentals / avatars.
 *
 * - POST /api/uploads        → single image, field name "image"
 * - POST /api/uploads/batch  → up to 8 images, field name "images"
 *
 * Files land in /backend/uploads and are served via `/uploads/<name>`.
 * Only image mime types are accepted, max 5 MB each.
 */
import { Router, Request, Response } from 'express';
import multer from 'multer';
import path from 'path';
import fs from 'fs';
import { randomUUID } from 'crypto';
import { authenticate } from '../middleware/auth';
import { asyncHandler } from '../utils/asyncHandler';
import { ApiResponse } from '../utils/apiResponse';
import { ApiError } from '../utils/apiError';

const UPLOAD_DIR = path.resolve(process.cwd(), 'uploads');
if (!fs.existsSync(UPLOAD_DIR)) {
  fs.mkdirSync(UPLOAD_DIR, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, UPLOAD_DIR),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname).toLowerCase() || '.jpg';
    cb(null, `${randomUUID()}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (_req, file, cb) => {
    if (!file.mimetype.startsWith('image/')) {
      return cb(new ApiError(400, 'Only image files are allowed'));
    }
    cb(null, true);
  },
});

const router = Router();

function toUrl(req: Request, filename: string): string {
  // Build an absolute URL so the mobile client can load without extra joining.
  const proto = req.protocol;
  const host = req.get('host');
  return `${proto}://${host}/uploads/${filename}`;
}

router.post(
  '/',
  authenticate,
  upload.single('image'),
  asyncHandler(async (req: Request, res: Response) => {
    if (!req.file) throw new ApiError(400, 'Image file is required');
    ApiResponse.created(res, { url: toUrl(req, req.file.filename) });
  })
);

router.post(
  '/batch',
  authenticate,
  upload.array('images', 8),
  asyncHandler(async (req: Request, res: Response) => {
    const files = (req.files as Express.Multer.File[] | undefined) ?? [];
    if (files.length === 0) {
      throw new ApiError(400, 'At least one image is required');
    }
    const urls = files.map((f) => toUrl(req, f.filename));
    ApiResponse.created(res, { urls });
  })
);

export default router;
