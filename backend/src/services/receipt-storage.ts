import crypto from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import {
  DeleteObjectCommand,
  GetObjectCommand,
  ListObjectsV2Command,
  PutObjectCommand,
  S3Client,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import type { AppEnv } from '../config/env.js';
import {
  signReceiptDownloadSignature,
  verifyReceiptDownloadSignature,
} from '../utils/crypto.js';

export const RECEIPT_KEY_SCHEME = 'receipt-key://';
const DEFAULT_SIGNED_URL_TTL_SECONDS = 7 * 24 * 60 * 60; // 7 days (S3 SigV4 max)

export interface PresignedUploadResult {
  uploadUrl: string;
  method: 'PUT';
  key: string;
  downloadUrl: string;
}

export class ReceiptStorageService {
  private readonly env: AppEnv;
  private readonly s3: S3Client | null;
  private readonly baseDir: string;

  constructor(env: AppEnv) {
    this.env = env;
    this.baseDir = path.resolve(env.LOCAL_UPLOAD_DIR);
    this.s3 =
      env.STORAGE_MODE === 's3' && env.S3_BUCKET
        ? new S3Client({
            region: env.S3_REGION,
            endpoint: env.S3_ENDPOINT || undefined,
            credentials: {
              accessKeyId: env.S3_ACCESS_KEY_ID,
              secretAccessKey: env.S3_SECRET_ACCESS_KEY,
            },
          })
        : null;
  }

  cleanSegment(segment: string): string {
    return segment.replace(/[^a-zA-Z0-9_-]/g, '_');
  }

  buildKey(
    userId: string,
    accountId: string,
    year: string,
    month: string,
    transactionUuid: string,
    ext: 'jpg' | 'png',
  ): string {
    const randomSuffix = crypto.randomBytes(8).toString('hex');
    return `${this.cleanSegment(userId)}/${this.cleanSegment(accountId)}/${this.cleanSegment(year)}/${this.cleanSegment(month)}/${this.cleanSegment(transactionUuid)}-${randomSuffix}.${ext}`;
  }

  /**
   * Parses a storage key out of a canonical `receipt-key://` reference, local signed URL,
   * S3 URL for the configured bucket, or Supabase Storage `receipts` URL.
   */
  extractKey(rawUrl: string): string | null {
    const trimmed = rawUrl.trim();
    if (!trimmed) return null;

    if (trimmed.startsWith(RECEIPT_KEY_SCHEME)) {
      const key = trimmed.slice(RECEIPT_KEY_SCHEME.length).replace(/^\/+/, '');
      return key || null;
    }

    try {
      const parsed = new URL(trimmed);
      if (parsed.pathname.endsWith('/v1/receipts/file')) {
        const key = parsed.searchParams.get('key');
        return key && key.trim() ? key.trim() : null;
      }

      const supabaseMatch = parsed.pathname.match(
        /\/storage\/v1\/object\/(?:public|sign|authenticated)\/receipts\/(.+)$/,
      );
      if (supabaseMatch?.[1]) {
        return decodeURIComponent(supabaseMatch[1]).replace(/^\/+/, '');
      }

      if (this.env.S3_BUCKET) {
        const bucketPrefix = `/${this.env.S3_BUCKET}/`;
        if (parsed.pathname.startsWith(bucketPrefix)) {
          return decodeURIComponent(parsed.pathname.slice(bucketPrefix.length)).replace(/^\/+/, '');
        }
        if (parsed.hostname.startsWith(`${this.env.S3_BUCKET}.`)) {
          return decodeURIComponent(parsed.pathname).replace(/^\/+/, '') || null;
        }
      }
    } catch {
      return null;
    }

    return null;
  }

  /**
   * Normalizes backend receipt URLs into host-agnostic `receipt-key://<key>` references
   * before persistence so URLs never expire or break when APP_BASE_URL changes.
   */
  normalizeForStorage(userId: string, rawUrl: unknown): string | null {
    if (typeof rawUrl !== 'string') return null;
    const trimmed = rawUrl.trim();
    if (!trimmed) return null;

    const key = this.extractKey(trimmed);
    const userPrefix = `${this.cleanSegment(userId)}/`;
    if (key && key.startsWith(userPrefix)) {
      return `${RECEIPT_KEY_SCHEME}${key}`;
    }
    return trimmed;
  }

  /**
   * Resolves a canonical `receipt-key://` or expired local/S3 receipt URL into a freshly signed URL.
   * When `expectedUserId` is provided, only keys under that user's prefix are re-signed.
   */
  async hydrateDownloadUrl(rawUrl: unknown, expectedUserId?: string): Promise<string | null> {
    if (typeof rawUrl !== 'string') return null;
    const trimmed = rawUrl.trim();
    if (!trimmed) return null;

    const key = this.extractKey(trimmed);
    if (!key) return trimmed;

    if (expectedUserId && !key.startsWith(`${this.cleanSegment(expectedUserId)}/`)) {
      return trimmed;
    }

    // Only re-sign Supabase URLs once imported as canonical receipt-key:// or local/S3 objects;
    // untouched legacy Supabase URLs stay verbatim if the file wasn't moved yet.
    const isSupabaseUrl = /\/storage\/v1\/object\/(?:public|sign|authenticated)\/receipts\//.test(trimmed);
    if (isSupabaseUrl) {
      return trimmed;
    }

    return this.createSignedDownloadUrl(key);
  }

  async createPresignedUpload(key: string, contentType: string): Promise<PresignedUploadResult> {
    if (this.s3) {
      const cmd = new PutObjectCommand({
        Bucket: this.env.S3_BUCKET,
        Key: key,
        ContentType: contentType,
      });
      const uploadUrl = await getSignedUrl(this.s3, cmd, { expiresIn: 300 });
      const downloadUrl = await this.createSignedDownloadUrl(key);
      return { uploadUrl, method: 'PUT', key, downloadUrl };
    }

    const baseUrl = this.env.APP_BASE_URL.replace(/\/$/, '');
    const uploadUrl = `${baseUrl}/v1/receipts/upload?key=${encodeURIComponent(key)}`;
    const downloadUrl = await this.createSignedDownloadUrl(key);
    return { uploadUrl, method: 'PUT', key, downloadUrl };
  }

  async createSignedDownloadUrl(
    key: string,
    expiresInSeconds: number = DEFAULT_SIGNED_URL_TTL_SECONDS,
  ): Promise<string> {
    if (this.s3) {
      const cmd = new GetObjectCommand({
        Bucket: this.env.S3_BUCKET,
        Key: key,
      });
      return getSignedUrl(this.s3, cmd, { expiresIn: expiresInSeconds });
    }

    const exp = Math.floor(Date.now() / 1000) + expiresInSeconds;
    const sig = signReceiptDownloadSignature(this.env.RECEIPT_SIGNING_SECRET, key, exp);
    const baseUrl = this.env.APP_BASE_URL.replace(/\/$/, '');
    return `${baseUrl}/v1/receipts/file?key=${encodeURIComponent(key)}&exp=${exp}&sig=${sig}`;
  }

  /** Stores receipt binary into either S3/R2 (when STORAGE_MODE=s3) or local disk. */
  async writeObject(key: string, data: Buffer, contentType?: string): Promise<void> {
    if (this.s3) {
      await this.s3.send(
        new PutObjectCommand({
          Bucket: this.env.S3_BUCKET,
          Key: key,
          Body: data,
          ContentType: contentType ?? (key.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg'),
        }),
      );
      return;
    }
    await this.writeLocalObject(key, data);
  }

  async writeLocalObject(key: string, data: Buffer): Promise<void> {
    const targetPath = this.resolveLocalSafePath(key);
    await fs.mkdir(path.dirname(targetPath), { recursive: true });
    await fs.writeFile(targetPath, data);
  }

  async readLocalObject(key: string, expUnix: number, sig: string): Promise<Buffer> {
    const now = Math.floor(Date.now() / 1000);
    if (now > expUnix) {
      throw new Error('Signed receipt URL expired.');
    }
    if (!verifyReceiptDownloadSignature(this.env.RECEIPT_SIGNING_SECRET, key, expUnix, sig)) {
      throw new Error('Invalid signed receipt signature.');
    }
    const targetPath = this.resolveLocalSafePath(key);
    return fs.readFile(targetPath);
  }

  async deleteObject(key: string): Promise<void> {
    if (this.s3) {
      await this.s3.send(
        new DeleteObjectCommand({
          Bucket: this.env.S3_BUCKET,
          Key: key,
        }),
      );
      return;
    }

    const targetPath = this.resolveLocalSafePath(key);
    await fs.rm(targetPath, { force: true });
  }

  async deleteAllForAccount(userId: string, accountId: string): Promise<void> {
    const prefix = `${this.cleanSegment(userId)}/${this.cleanSegment(accountId)}/`;
    if (this.s3) {
      const listed = await this.s3.send(
        new ListObjectsV2Command({
          Bucket: this.env.S3_BUCKET,
          Prefix: prefix,
        }),
      );
      for (const obj of listed.Contents ?? []) {
        if (obj.Key) {
          await this.deleteObject(obj.Key);
        }
      }
      return;
    }

    const accountDir = this.resolveLocalSafePath(prefix);
    await fs.rm(accountDir, { recursive: true, force: true });
  }

  async deleteAllForUser(userId: string): Promise<void> {
    const prefix = `${userId.replace(/[^a-zA-Z0-9_-]/g, '_')}/`;
    if (this.s3) {
      const listed = await this.s3.send(
        new ListObjectsV2Command({
          Bucket: this.env.S3_BUCKET,
          Prefix: prefix,
        }),
      );
      for (const obj of listed.Contents ?? []) {
        if (obj.Key) {
          await this.deleteObject(obj.Key);
        }
      }
      return;
    }

    const userDir = this.resolveLocalSafePath(prefix);
    await fs.rm(userDir, { recursive: true, force: true });
  }

  private resolveLocalSafePath(key: string): string {
    const resolved = path.resolve(this.baseDir, key);
    if (!resolved.startsWith(this.baseDir + path.sep) && resolved !== this.baseDir) {
      throw new Error('Invalid receipt storage key path.');
    }
    return resolved;
  }
}
